import CoreGraphics
import Foundation
import Testing
import UIKit
@testable import Shield

/// What detection must find, and what it must never touch, on invented documents.
@Suite("Detection coverage", .serialized)
struct DetectionCoverageTests {
    private static func contract() async -> DocumentItem {
        let pages = [SyntheticDocuments.contractFirstPageLines, SyntheticDocuments.contractSecondPageLines]
            .map { SyntheticDocuments.page($0).image }
        let observations = await OCRService.recognizeObservationsByPage(in: pages)
        let fields = observations.map { OCRService.extractFields(from: $0.map(\.text)) }
        var document = DocumentItem(
            id: "contract", kind: .photo, title: "Contrato", imageFileName: "p0.jpg", pageFileNames: ["p0.jpg", "p1.jpg"]
        )
        document.fields = fields[0]
        document.fields.ocrPageEvidence = OCRService.buildPageEvidence(observations: observations, extractedFields: fields)
        return document
    }

    @Test("Both parties of a contract are detected on every page")
    func contractIsFullyDetected() async throws {
        let document = await Self.contract()
        let evidence = try #require(document.fields.ocrPageEvidence)
        func values(_ page: Int, _ kind: OCRSensitiveEntityKind) -> [String] {
            evidence[page].entities.filter { $0.kind == kind }.map(\.value)
        }

        #expect(Set(values(0, .documentNumber)) == ["12345678Z", "87654321X"])
        #expect(Set(values(0, .dateOfBirth)) == ["14/02/1980", "30/11/1991"])
        #expect(values(0, .fullName).count == 2)
        #expect(values(0, .address).count == 1)
        #expect(values(0, .email) == ["marcos.vidal@example.com"])
        #expect(values(0, .phoneNumber).count == 1)
        #expect(values(1, .iban) == ["ES9121000418450200051332"])
        #expect(values(1, .paymentCard) == ["4111111111111111"])
        #expect(values(1, .phoneNumber).isEmpty)
        #expect(document.fields.fullName != "CONTRATO DE ALQUILER")
    }

    @Test("A labelled date is covered even when its separators are misread", arguments: [
        "Fecha de nacimiento: 03/0711991", "Fecha de nacimiento: 03 07 91", "Date of birth: 03|07|1991"
    ])
    func misreadDate(line: String) {
        let observations = [[
            OCRService.TextObservation(text: line, boundingRect: CGRect(x: 0.1, y: 0.1, width: 0.5, height: 0.02), confidence: 0.9)
        ]]
        let evidence = OCRService.buildPageEvidence(observations: observations, extractedFields: [.empty])
        #expect(evidence[0].entities.contains { $0.kind == .dateOfBirth })
    }

    @Test("An IBAN is one thing, a guarantor has a name and a contract has no machine-readable zone")
    func contractIsNotAnIdentityDocument() {
        let lines = [
            "CONTRATO DE ALQUILER", "Avalista: Lucía Torres Vega", "DNI: 11111111H",
            "Dirección: Avenida Prueba 7, 08001 Barcelona", "IBAN: ES79 2100 0813 6101 2345 6789",
            "IBAN: ES91 2100 0418 4502 0005 1332 Titular María García"
        ]
        let observations = [lines.enumerated().map { index, line in
            OCRService.TextObservation(
                text: line, boundingRect: CGRect(x: 0.1, y: 0.1 + 0.05 * Double(index), width: 0.6, height: 0.02), confidence: 0.9)
        }]
        let fields = OCRService.extractFields(from: lines)
        #expect(fields.mrz == nil)
        #expect(OCRService.detectDocumentType(from: lines) == .document)
        let entities = OCRService.buildPageEvidence(observations: observations, extractedFields: [fields])[0].entities
        #expect(!entities.contains { $0.kind == .paymentCard })
        #expect(entities.contains { $0.kind == .fullName && $0.value == "Lucía Torres Vega" })
    }

    @Test("Automatic masks cover each value and leave the rest of the page alone")
    func masksStayOnTheirLines() async throws {
        let document = await Self.contract()
        let page = SyntheticDocuments.page(SyntheticDocuments.contractFirstPageLines)
        let masks = AutoRedactions.detectedRects(in: document, page: 0).map { Redaction(rect: $0) }
        for (text, rect) in page.rects {
            let isPrivate = !text.contains("CONTRATO") && !text.contains("reunidos")
            let glyphs = rect.insetBy(dx: rect.width * 0.02, dy: rect.height * 0.22)
            #expect(AutoRedactions.isCovered(glyphs, by: masks) == isPrivate, "\(text)")
        }
        #expect(masks.allSatisfy { $0.rect.height < 0.05 })
    }

    @MainActor
    @Test("Detection keeps the masks made by hand, on the page being edited")
    func detectionKeepsManualMasks() async throws {
        let viewModel = EditorViewModel(doc: await Self.contract())
        let manual = Redaction(rect: CGRect(x: 0.1, y: 0.8, width: 0.3, height: 0.1))
        viewModel.addRedaction(manual)
        viewModel.applyAutoDetect()
        let afterFirst = viewModel.redactions.count
        #expect(afterFirst > 5)
        viewModel.applyAutoDetect()
        #expect(viewModel.redactions.count == afterFirst)
        #expect(viewModel.redactions.contains(manual))
        #expect(viewModel.suggestedRedactionCount == 0)

        viewModel.goToPage(1)
        #expect(viewModel.suggestedRedactionCount == 2)
        viewModel.applyAutoDetect()
        #expect(viewModel.redactions.count == 2)
        #expect(viewModel.doc.viewedPageIndices == [0, 1])

        let audit = ExportVisibilityAudit(
            document: viewModel.documentSnapshot,
            redactionsByPage: viewModel.allPageRedactions,
            pages: [0, 1]
        )
        #expect(!audit.needsConfirmation)
    }

    @Test("A QR code is found where it is printed, also in a sideways photo")
    func barcodesAreLocated() async throws {
        let image = SyntheticDocuments.qrCode(payload: "https://example.com/ticket/1")
        let observations = await OCRService.recognizeObservationsByPage(in: [image])
        let evidence = OCRService.buildPageEvidence(observations: observations, extractedFields: [.empty])
        let item = try #require(AutoRedactions.detectedItems(in: evidence[0]).first { $0.kind == .barcode })
        #expect(item.value == "https://example.com/ticket/1")
        #expect(item.rects[0].insetBy(dx: -0.03, dy: -0.03).contains(CGRect(x: 0.54, y: 0.14, width: 0.32, height: 0.32)))

        let sideways = UIImage(cgImage: try #require(image.cgImage), scale: 1, orientation: .right)
        #expect(BarcodeDetector.detectBarcodes(in: sideways).first.map { $0.normalizedRect.midY > 0.5 } == true)
    }

    @Test("A letter that does not match is never invented")
    func wrongLetterIsNotRepaired() {
        #expect(OCRErrorCorrector.correctSpanishID("12345678A") == nil)
        let fields = OCRService.extractFields(from: ["DNI 12345678A"])
        #expect(fields.documentNumber != "12345678Z")
    }

    @Test("Preview geometry keeps masks on the page for any aspect ratio")
    func previewGeometry() {
        let box = CGSize(width: 220, height: 138)
        let portrait = PageLayout.pageSize(for: CGSize(width: 1_240, height: 1_754), in: box)
        #expect(abs(portrait.height - 138) < 0.01 && portrait.width < 100)
        let filled = PageLayout.pageSize(for: CGSize(width: 1_240, height: 1_754), in: box, filling: true)
        #expect(abs(filled.width - 220) < 0.01 && filled.height > 300)
    }

    @Test("Export asks before leaving a page unseen or a value visible")
    func exportAudit() async {
        var document = await Self.contract()
        document.viewedPageIndices = [0]
        let masks = AutoRedactions.detectedRects(in: document, page: 0).map { Redaction(rect: $0) }
        let audit = ExportVisibilityAudit(document: document, redactionsByPage: [0: masks], pages: [0, 1])
        #expect(audit.unviewedPages == [1])
        #expect(audit.visibleFields == 2)
        #expect(audit.needsConfirmation)

        // A mask half a line away from the text does not count as covering it.
        let shifted = masks.map { Redaction(rect: $0.rect.offsetBy(dx: 0, dy: 0.012)) }
        #expect(ExportSensitiveElementCounter.remaining(in: document, redactionsByPage: [0: shifted]) > 5)
    }
}
