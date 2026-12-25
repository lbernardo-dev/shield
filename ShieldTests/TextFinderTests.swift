import CoreGraphics
import Foundation
import Testing
import UIKit
@testable import Shield

@MainActor
struct TextFinderTests {
    private func line(_ text: String, page: Int = 0) -> SearchableLine {
        SearchableLine(page: page, words: text.split(separator: " ").enumerated().map { index, word in
            SearchableWord(text: String(word), rect: CGRect(x: Double(index) * 0.1, y: 0.4, width: 0.08, height: 0.02))
        })
    }

    @Test("Accents, capitals, spaces and hyphens do not hide a match")
    func toleratesWriting() {
        #expect(TextFinder.matches(for: "garcia", in: [line("Doña María GARCÍA, mayor")]).map(\.found) == ["GARCÍA,"])
        #expect(TextFinder.matches(for: "12345678Z", in: [line("DNI 12 345 678-Z firma")]).first?.found == "12 345 678-Z")
        #expect(TextFinder.matches(for: "María García", in: [line("a María García López")]).first?.isWholeWord == true)
    }

    @Test("A match inside a longer word is offered, never chosen, and chance matches are dropped")
    func partialMatches() {
        let inside = TextFinder.matches(for: "ana", in: [line("El análisis")])
        #expect(inside.map(\.isWholeWord) == [false])
        #expect(TextFinder.matches(for: "ana", in: [line("casa nada")]).isEmpty)
        #expect(TextFinder.matches(for: "12345678Z", in: [line("DNI12345678Z")]).map(\.found) == ["DNI12345678Z"])
        #expect(TextFinder.matches(for: "a", in: [line("a b a")]).isEmpty)
    }

    @Test("Every occurrence is found and its box covers all of its words")
    func everyOccurrence() throws {
        let found = TextFinder.matches(for: "ana ruiz", in: [line("Ana Ruiz y Ana Ruiz"), line("ANA RUIZ", page: 3)])
        #expect(found.map(\.page) == [0, 0, 3])
        #expect(Set(found.map(\.id)).count == 3)
        #expect(try #require(found.first).rect.contains(CGRect(x: 0, y: 0.4, width: 0.18, height: 0.02)))
    }

    @Test("Covering on several pages is one step to undo and redo, from any page")
    func coversAllPagesInOneStep() {
        let editor = EditorViewModel(doc: DocumentItem(
            kind: .photo, title: "Search", imageFileName: "a.jpg", pageFileNames: ["a.jpg", "b.jpg", "c.jpg"]))
        let manual = Redaction(rect: CGRect(x: 0.6, y: 0.6, width: 0.1, height: 0.1), style: .block)
        editor.addRedaction(manual)
        let matches = TextFinder.matches(for: "ana", in: [line("Ana"), line("Ana", page: 2)])
        editor.cover(matches)
        #expect(matches.allSatisfy { editor.isCovered($0.rect, page: $0.page) })
        editor.goToPage(1)
        editor.undo()
        #expect(editor.currentPage == 0)
        #expect(editor.redactions.map(\.id) == [manual.id])
        #expect(editor.documentSnapshot.redactions(for: 2).isEmpty)
        editor.redo()
        #expect(matches.allSatisfy { editor.isCovered($0.rect, page: $0.page) })
    }

    @Test("The mark says who, what for and when, and nothing until there is something to say")
    func recipientPhrase() {
        let full = WatermarkConfigView.phrase(recipient: " Ana Ruiz ", purpose: "Alquiler", date: "25/12/2026")
        #expect(full?.hasSuffix("Ana Ruiz · Alquiler · 25/12/2026") == true)
        #expect(WatermarkConfigView.phrase(recipient: "", purpose: "Alquiler", date: nil)?.hasSuffix("Alquiler") == true)
        #expect(WatermarkConfigView.phrase(recipient: " ", purpose: "", date: "25/12/2026") == nil)
    }

    @Test("Words are read from a page with their own boxes")
    func readsWords() async throws {
        let size = CGSize(width: 1200, height: 400)
        let format = UIGraphicsImageRendererFormat(); format.scale = 1
        let image = UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor.white.setFill(); context.fill(CGRect(origin: .zero, size: size))
            ("Firmado por GARCIA en Madrid" as NSString).draw(
                at: CGPoint(x: 60, y: 160), withAttributes: [.font: UIFont.systemFont(ofSize: 60)])
        }
        let words = try #require(await OCRService.readWords(in: image))
        let match = try #require(TextFinder.matches(for: "garcía", in: words.map { SearchableLine(page: 0, words: $0) }).first)
        // Only that word: not the start of the line and not its end.
        #expect(match.rect.minX > 0.25 && match.rect.maxX < 0.68 && match.rect.width > 0.12)
    }

    @Test("The mark keeps every line apart and inside the page, however long the text is")
    func watermarkIsLegible() {
        for text in ["COPIA", "Solo para Inmobiliaria Ejemplo de la Costa · Contrato de alquiler · 25/12/2026"] {
            for size in [CGSize(width: 1000, height: 630), CGSize(width: 595, height: 842)] {
                let layout = WatermarkLayout(text: text, size: size, isRepeating: true)
                #expect(layout.textSize.width <= size.width * 0.86)
                #expect(layout.centers.count > 3)
                for (index, center) in layout.centers.enumerated() {
                    for other in layout.centers.dropFirst(index + 1) {
                        #expect(abs(center.x - other.x) >= layout.textSize.width || abs(center.y - other.y) >= layout.textSize.height)
                    }
                }
            }
        }
    }
}
