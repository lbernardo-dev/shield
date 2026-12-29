import CoreGraphics
import Testing
@testable import Shield

/// Each profile must cover what its text says, on every page, and leave what it says it keeps.
@Suite("Redaction presets")
@MainActor
struct RedactionPresetTests {
    struct Expectation: Sendable, CustomTestStringConvertible {
        let preset: RedactionPreset
        let kept: Set<OCRSensitiveEntityKind>
        let photo: Bool
        let signature: Bool
        /// Words its Spanish text must contain.
        let words: [String]
        var testDescription: String { preset.rawValue }
    }

    nonisolated static let expectations = [
        Expectation(preset: .rental, kept: [.fullName, .documentNumber, .dateOfBirth, .nationality, .expirationDate],
                    photo: true, signature: true,
                    words: ["foto", "firma", "soporte", "dirección", "contacto", "banco", "deja nombre y DNI"]),
        Expectation(preset: .employment, kept: [.fullName, .documentNumber, .nationality, .expirationDate, .phoneNumber, .email],
                    photo: false, signature: true,
                    words: ["firma", "soporte", "dirección", "nacimiento", "banco", "deja nombre y DNI"]),
        Expectation(preset: .hotel, kept: [.fullName, .documentNumber, .dateOfBirth, .nationality, .phoneNumber, .email],
                    photo: true, signature: true,
                    words: ["foto", "firma", "soporte", "dirección", "caducidad", "banco", "deja nombre y DNI"]),
        Expectation(preset: .banking,
                    kept: [.fullName, .documentNumber, .dateOfBirth, .nationality, .expirationDate, .phoneNumber, .email, .iban],
                    photo: false, signature: true,
                    words: ["firma", "soporte", "dirección", "tarjeta", "deja nombre, DNI e IBAN"]),
        Expectation(preset: .marketplace, kept: [.nationality, .expirationDate], photo: true, signature: true,
                    words: ["identidad", "contacto", "pago"]),
        Expectation(preset: .travel, kept: [.fullName, .nationality, .expirationDate], photo: false, signature: false,
                    words: ["nombre", "vigencia", "números", "nacimiento", "códigos"]),
        Expectation(preset: .school, kept: [.fullName, .nationality, .expirationDate], photo: false, signature: false,
                    words: ["dirección", "contacto", "nacimiento", "números"]),
        Expectation(preset: .insurance, kept: [.fullName, .nationality, .expirationDate], photo: false, signature: false,
                    words: ["revisa cada dato"])
    ]

    private static let face = CGRect(x: 0.75, y: 0.1, width: 0.12, height: 0.15)
    private static let signature = CGRect(x: 0.6, y: 0.8, width: 0.2, height: 0.02)

    /// One line per kind of data, plus a signature label on the pages that have one.
    private static func document(pages: [[OCRSensitiveEntityKind]], signedPage: Int, facePage: Int?) -> DocumentItem {
        var document = DocumentItem(
            kind: .photo, title: "Synthetic", imageFileName: "p0.jpg",
            pageFileNames: pages.indices.map { "p\($0).jpg" })
        document.fields.ocrPageEvidence = pages.enumerated().map { page, kinds in
            var lines = kinds.enumerated().map { index, kind in
                OCRTextEvidence(pageIndex: page, text: "value \(kind.rawValue)", boundingRect: line(index), confidence: 1)
            }
            let entities = zip(kinds, lines).map { kind, line in
                OCRSensitiveEntity(kind: kind, value: line.text, pageIndex: page, evidenceIDs: [line.id], confidence: 1)
            }
            if page == signedPage {
                lines.append(OCRTextEvidence(pageIndex: page, text: "Firma", boundingRect: signature, confidence: 1))
            }
            return OCRPageEvidence(pageIndex: page, observations: lines, entities: entities)
        }
        document.fields.ocrFaceSuggestions = facePage.map {
            [OCRFaceSuggestion(pageIndex: $0, boundingRect: face, confidence: 0.9)]
        } ?? []
        document.fields.ocrFaceSuggestionsRevision = OCRService.faceSuggestionRevision
        return document
    }

    private static func line(_ index: Int) -> CGRect {
        CGRect(x: 0.05, y: 0.05 + 0.07 * Double(index), width: 0.4, height: 0.02)
    }

    private static let idCard: [[OCRSensitiveEntityKind]] = [
        [.fullName, .nationality, .dateOfBirth, .expirationDate, .documentNumber, .supportNumber],
        [.address, .mrz]
    ]
    private static let contract: [[OCRSensitiveEntityKind]] = [
        [.fullName, .documentNumber, .dateOfBirth, .address, .email, .phoneNumber],
        [.iban, .paymentCard, .barcode]
    ]

    private func check(
        _ expected: Expectation, pages: [[OCRSensitiveEntityKind]], signedPage: Int, facePage: Int?
    ) {
        let editor = EditorViewModel(doc: Self.document(pages: pages, signedPage: signedPage, facePage: facePage))
        editor.applyPreset(expected.preset, lang: .es)
        for (page, kinds) in pages.enumerated() {
            for (index, kind) in kinds.enumerated() {
                #expect(editor.isCovered(Self.line(index), page: page) != expected.kept.contains(kind), "\(kind) on page \(page)")
            }
        }
        if let facePage {
            #expect(editor.isCovered(Self.face, page: facePage) == expected.photo)
        }
        #expect(editor.isCovered(Self.signature, page: signedPage) == expected.signature)
        #expect((editor.notice != nil) == (expected.photo && facePage == nil))

        #expect(editor.watermark != nil)
        editor.undo()
        #expect(!editor.canUndo)
        #expect(editor.watermark == nil)
        #expect(editor.allPageRedactions.values.allSatisfy { $0.isEmpty })
    }

    @Test("Covers what it promises on both sides of an ID card", arguments: expectations)
    func idCard(expected: Expectation) {
        check(expected, pages: Self.idCard, signedPage: 0, facePage: 0)
    }

    @Test("Covers what it promises on every page of a contract", arguments: expectations)
    func contract(expected: Expectation) {
        check(expected, pages: Self.contract, signedPage: 1, facePage: nil)
    }

    @Test("The text names what the profile covers", arguments: expectations)
    func text(expected: Expectation) {
        let text = LanguageManager.shared.t(expected.preset.subtitleKey, table: "Editor", language: .es)
        for word in expected.words { #expect(text.contains(word), "\(word) in \(text)") }
        #expect(text.contains("foto") == (expected.photo && expected.preset != .marketplace))
        #expect(text.contains("firma") == (expected.signature && expected.preset != .marketplace))
    }

    @Test("Masks made by hand stay on every page")
    func keepsManualMasks() {
        let manual = Redaction(rect: CGRect(x: 0.5, y: 0.5, width: 0.1, height: 0.1))
        var document = Self.document(pages: Self.idCard, signedPage: 0, facePage: 0)
        document.setRedactions([manual], for: 1)
        let editor = EditorViewModel(doc: document)
        editor.applyPreset(.hotel, lang: .es)
        #expect(editor.allPageRedactions[1]?.contains(manual) == true)
        editor.undo()
        #expect(editor.allPageRedactions[1] == [manual])
    }
}
