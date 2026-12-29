import CoreGraphics
import Foundation
import Testing
@testable import Shield

@Suite("Delivered copies and new copies", .serialized)
@MainActor
struct DeliveredCopiesTests {
    private static func temporaryURL() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("copies-\(UUID().uuidString).secure")
    }

    private static func copy(_ documentID: String = "a", recipient: String? = "Hotel Sol") -> DeliveredCopy {
        DeliveredCopy(
            documentID: documentID, title: "DNI", recipient: recipient, purpose: "Alojamiento", format: .pdf,
            pages: 2, maskCount: 5, visibleKindValues: ["fullName", "kindFromTheFuture"], fromVault: false)
    }

    @Test("Each copy is kept encrypted, found by recipient and deleted")
    func registerRoundTrip() throws {
        let url = Self.temporaryURL()
        defer { try? FileManager.default.removeItem(at: url) }
        let store = DeliveredCopyStore(url: url)
        #expect(store.add(Self.copy()))
        #expect(store.add(Self.copy("b", recipient: nil)))

        #expect(SecureFileStore.shared.isEncryptedFile(at: url))
        #expect(try Data(contentsOf: url).range(of: Data("Hotel Sol".utf8)) == nil)

        let reopened = DeliveredCopyStore(url: url)
        #expect(reopened.copies.map(\.documentID) == ["b", "a"])
        #expect(reopened.copies(of: "a").first?.visibleKinds == [.fullName])
        #expect(reopened.copies.filter { $0.matches("hotel sól") }.map(\.documentID) == ["a"])
        #expect(reopened.delete([reopened.copies[0].id]))
        #expect(DeliveredCopyStore(url: url).copies.map(\.documentID) == ["a"])
        #expect(reopened.deleteAll())
        #expect(DeliveredCopyStore(url: url).copies.isEmpty)
    }

    @Test("A damaged register is never written over")
    func damagedRegisterIsKept() throws {
        let url = Self.temporaryURL()
        defer { try? FileManager.default.removeItem(at: url) }
        let damaged = Data("SHLD1 damaged".utf8)
        try damaged.write(to: url)
        let store = DeliveredCopyStore(url: url)
        #expect(store.isUnreadable)
        #expect(!store.add(Self.copy()))
        #expect(try Data(contentsOf: url) == damaged)
        #expect(store.deleteAll())
        #expect(store.add(Self.copy()))
    }

    // MARK: - Counting and new copies

    private static let text = CGRect(x: 0.3, y: 0.4, width: 0.3, height: 0.05)

    private static func document(pages: Int = 2) -> DocumentItem {
        var document = DocumentItem(
            id: "copy", kind: .photo, title: "DNI", pageFileNames: (0..<pages).map { "copy-\($0).jpg" })
        document.fields.ocrPageEvidence = (0..<pages).map { page in
            let line = OCRTextEvidence(pageIndex: page, text: "Calle Prueba 1", boundingRect: text, confidence: 0.9)
            return OCRPageEvidence(pageIndex: page, observations: [line], entities: [
                OCRSensitiveEntity(
                    kind: .address, value: "Calle Prueba 1", pageIndex: page, evidenceIDs: [line.id], confidence: 0.9)
            ])
        }
        document.fields.ocrFaceSuggestions = []
        document.fields.ocrFaceSuggestionsRevision = OCRService.faceSuggestionRevision
        return document
    }

    @Test("A mask fitted to the text counts as covered, for the editor and for the export")
    func fittedMaskCounts() {
        var document = Self.document(pages: 1)
        document.setRedactions([Redaction(rect: Self.text, style: .block)], for: 0)
        let viewModel = EditorViewModel(doc: document)
        let item = viewModel.detectedItems[0]
        #expect(viewModel.isProtected(item.textRects))
        #expect(ExportSensitiveElementCounter.remaining(in: document, redactionsByPage: [0: viewModel.redactions]) == 0)
        viewModel.unprotect(item.rects, text: item.textRects)
        #expect(viewModel.redactions.isEmpty)

        // Half of the text still readable: both say so, and one tap covers it.
        let half = Redaction(rect: Self.text.offsetBy(dx: 0.02, dy: 0), style: .block)
        document.setRedactions([half], for: 0)
        let partial = EditorViewModel(doc: document)
        #expect(!partial.isProtected(item.textRects))
        #expect(ExportSensitiveElementCounter.remaining(in: document, redactionsByPage: [0: [half]]) == 1)
        partial.protect(item.rects)
        #expect(partial.isProtected(item.textRects))
    }

    @Test("A new copy keeps manual masks, redoes the rest and waits for every page to be reviewed")
    func newCopy() async {
        var document = Self.document()
        let manual = Redaction(rect: CGRect(x: 0.1, y: 0.8, width: 0.2, height: 0.1), style: .block)
        let old = Redaction(rect: CGRect(x: 0.6, y: 0.1, width: 0.2, height: 0.1), style: .block, isSuggested: true)
        document.setRedactions([manual, old], for: 1)
        let viewModel = EditorViewModel(doc: document)

        await viewModel.prepareNewCopy(
            NewCopyRequest(documentID: "copy", recipient: "Ana Ruiz", preset: .rental), lang: .es)

        let second = viewModel.allPageRedactions[1] ?? []
        #expect(second.contains(manual))
        #expect(!second.contains(old))
        #expect(viewModel.detectedItems.allSatisfy { viewModel.isProtected($0.textRects) })
        #expect(viewModel.watermark?.recipient == "Ana Ruiz")
        #expect(viewModel.watermark?.text.contains("Ana Ruiz") == true)
        #expect(viewModel.batchReviewPendingPageIndices == [0, 1])
        viewModel.markCurrentBatchPageReviewed()
        #expect(viewModel.batchReviewPendingPageIndices == [1])

        viewModel.undo()
        #expect(viewModel.allPageRedactions[1] == [manual, old])
        #expect(!viewModel.canUndo)
    }
}
