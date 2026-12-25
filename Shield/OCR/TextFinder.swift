import CoreGraphics
import Foundation

nonisolated struct SearchableWord: Sendable, Equatable {
    let text: String
    let rect: CGRect
}

nonisolated struct SearchableLine: Sendable, Equatable {
    var page: Int
    let words: [SearchableWord]
}

nonisolated struct TextMatch: Identifiable, Equatable, Sendable {
    let id: String
    let page: Int
    let rect: CGRect
    let before: String
    let found: String
    let after: String
    /// False when the text was found inside a longer word.
    let isWholeWord: Bool
}

/// Looks for text the way a person reads it: accents, capitals, spaces and hyphens do not matter.
/// A match always takes whole words, so no loose letters are left beside a mask.
nonisolated enum TextFinder {
    static func matches(for query: String, in lines: [SearchableLine]) -> [TextMatch] {
        let wanted = letters(query)
        guard wanted.count >= 2 else { return [] }
        let isNumeric = wanted.contains(where: \.isNumber)

        return lines.enumerated().flatMap { lineIndex, line -> [TextMatch] in
            var characters: [Character] = []
            var owners: [Int] = []
            for (index, word) in line.words.enumerated() {
                let folded = letters(word.text)
                characters += folded
                owners += Array(repeating: index, count: folded.count)
            }
            var found: [TextMatch] = []
            var start = 0
            while start + wanted.count <= characters.count {
                let end = start + wanted.count
                guard Array(characters[start..<end]) == wanted else { start += 1; continue }
                let first = owners[start], last = owners[end - 1]
                let isWhole = (start == 0 || owners[start - 1] != first)
                    && (end == characters.count || owners[end] != last)
                // "Ana" across "casa nada" is chance; a number split in groups is not.
                if !isWhole, first != last, !isNumeric { start += 1; continue }
                let box = line.words[first...last].map(\.rect).reduce(CGRect.null) { $0.union($1) }
                found.append(TextMatch(
                    id: "\(line.page)-\(lineIndex)-\(first)", page: line.page,
                    rect: box.insetBy(dx: -max(0.002, box.height * 0.1), dy: -max(0.002, box.height * 0.15))
                        .intersection(CGRect(x: 0, y: 0, width: 1, height: 1)),
                    before: line.words[..<first].map { $0.text + " " }.joined(),
                    found: line.words[first...last].map(\.text).joined(separator: " "),
                    after: line.words[(last + 1)...].map { " " + $0.text }.joined(),
                    isWholeWord: isWhole
                ))
                // The words are covered whole, so the search goes on after them.
                start = owners.lastIndex(of: last)! + 1
            }
            return found
        }
    }

    private static func letters(_ value: String) -> [Character] {
        value.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
            .filter { $0.isLetter || $0.isNumber }
    }
}
