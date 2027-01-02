import SwiftUI

/// Finds a word on every page and covers the places the person leaves chosen, in one undoable step.
struct SearchAndCoverView: View {
    @ObservedObject var vm: EditorViewModel
    @Binding var isPresented: Bool

    @State private var query = ""
    @State private var lines: [SearchableLine] = []
    @State private var unreadPages = 0
    @State private var isReading = true
    @State private var pagesRead = 0
    /// Only what differs from the default choice, so it survives small changes to the text.
    @State private var flipped: Set<String> = []
    @FocusState private var isSearching: Bool
    @Environment(\.colorScheme) private var scheme

    private var strings: LanguageManager { .shared }

    var body: some View {
        let matches = TextFinder.matches(for: query, in: lines)
        let open = matches.filter { !vm.isCovered($0.rect, page: $0.page) }
        let chosen = open.filter(isChosen)
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: ShieldTheme.s4) {
                    searchField
                    if unreadPages > 0 && !isReading {
                        Label(strings.editor("editor_search_unread", unreadPages), systemImage: "exclamationmark.triangle.fill")
                            .shieldFont(14)
                            .foregroundStyle(ShieldTheme.warning)
                            .accessibilityIdentifier("editor.search.unread")
                    }
                    if isReading {
                        VStack(spacing: ShieldTheme.s3) {
                            CharacterSpot(mood: .working, size: 96) {
                                ProgressView()
                                    .controlSize(.large)
                                    .tint(ShieldTheme.accentColor(scheme))
                            }
                            Text(strings.editor("editor_search_reading"))
                                .shieldHeading(18)
                                .foregroundStyle(ShieldTheme.primary(scheme))
                            Text(strings.editor("editor_page_indicator", min(pagesRead + 1, max(vm.pageCount, 1)), max(vm.pageCount, 1)))
                                .shieldFont(14)
                                .monospacedDigit()
                                .foregroundStyle(ShieldTheme.secondary(scheme))
                            if vm.pageCount > 1 {
                                ProgressView(value: Double(pagesRead), total: Double(max(vm.pageCount, 1)))
                                    .tint(ShieldTheme.accentColor(scheme))
                                    .frame(maxWidth: 220)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, ShieldTheme.s6)
                    } else if query.trimmingCharacters(in: .whitespaces).isEmpty {
                        Text(strings.editor("editor_search_hint"))
                            .shieldFont(15)
                            .foregroundStyle(ShieldTheme.secondary(scheme))
                    } else if matches.isEmpty {
                        ShieldStateView(
                            kind: .empty, title: strings.editor("editor_search_none"),
                            message: strings.editor("editor_search_none_detail")
                        )
                        .frame(maxWidth: .infinity)
                    } else {
                        if open.count > 1 {
                            HStack {
                                Spacer(minLength: 0)
                                Button {
                                    if chosen.count == open.count {
                                        for match in open where match.isWholeWord {
                                            flipped.insert(match.id)
                                        }
                                        for match in open where !match.isWholeWord {
                                            flipped.remove(match.id)
                                        }
                                    } else {
                                        for match in open where match.isWholeWord {
                                            flipped.remove(match.id)
                                        }
                                        for match in open where !match.isWholeWord {
                                            flipped.insert(match.id)
                                        }
                                    }
                                } label: {
                                    Text(strings.editor(
                                        chosen.count == open.count
                                            ? "editor_search_deselect_all"
                                            : "editor_search_select_all"
                                    ))
                                    .shieldFont(14, weight: .semibold)
                                    .foregroundStyle(ShieldTheme.accentColor(scheme))
                                    .frame(minHeight: 44)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        results(matches)
                    }
                }
                .padding(ShieldTheme.s4)
            }
            .background(ShieldTheme.pageBackground(scheme))
            .navigationTitle(strings.editor("editor_search_title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(strings.common("common_cancel")) { isPresented = false }
                        .accessibilityIdentifier("editor.search.close")
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if !matches.isEmpty {
                    ShieldStickyFooter {
                        ShieldButton(
                            label: open.isEmpty
                                ? strings.editor("editor_search_all_covered")
                                : strings.editor("editor_search_cover", chosen.count),
                            icon: "checkmark.shield.fill"
                        ) {
                            vm.cover(chosen)
                            vm.notice = strings.editor("editor_search_done", chosen.count)
                            isPresented = false
                        }
                        .disabled(chosen.isEmpty)
                        .accessibilityIdentifier("editor.search.cover")
                        .frame(maxWidth: 560)
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .task {
#if DEBUG
            if StoreSampleDocuments.isEnabled {
                query = LanguageManager.shared.current == .en ? "Rivers" : "Soler"
            } else if ASOScreenshotMode.isEnabled,
               ["07-find-and-cover", "07", "search"].contains(ASOScreenshotMode.scene) {
                let isEN = LanguageManager.shared.current == .en
                query = isEN ? "Miller" : "García"
                lines = Self.asoSampleLines(isEnglish: isEN)
                unreadPages = 0
                isReading = false
                return
            }
#endif
#if DEBUG
            isSearching = !StoreSampleDocuments.isEnabled
#else
            isSearching = true
#endif
            let reading = await vm.readTextForSearch { pagesRead = $0 }
            guard !Task.isCancelled else { return }
            lines = reading.lines
            unreadPages = reading.unreadPages
            isReading = false
        }
    }

#if DEBUG
    private static func asoSampleLines(isEnglish: Bool) -> [SearchableLine] {
        func makeWord(_ text: String, x: CGFloat, y: CGFloat, w: CGFloat = 0.20) -> SearchableWord {
            SearchableWord(text: text, rect: CGRect(x: x, y: y, width: w, height: 0.04))
        }
        if isEnglish {
            return [
                SearchableLine(page: 0, words: [
                    makeWord("Tenant:", x: 0.08, y: 0.22, w: 0.14),
                    makeWord("Jordan", x: 0.24, y: 0.22, w: 0.13),
                    makeWord("Miller", x: 0.39, y: 0.22, w: 0.12),
                    makeWord("confirms", x: 0.53, y: 0.22, w: 0.16),
                ]),
                SearchableLine(page: 0, words: [
                    makeWord("Contact:", x: 0.08, y: 0.38, w: 0.16),
                    makeWord("j.miller@example.com", x: 0.26, y: 0.38, w: 0.34),
                ]),
                SearchableLine(page: 1, words: [
                    makeWord("Signed", x: 0.08, y: 0.62, w: 0.14),
                    makeWord("by", x: 0.24, y: 0.62, w: 0.06),
                    makeWord("Miller", x: 0.32, y: 0.62, w: 0.12),
                    makeWord("on", x: 0.46, y: 0.62, w: 0.06),
                    makeWord("12/12/2026", x: 0.54, y: 0.62, w: 0.20),
                ]),
            ]
        } else {
            return [
                SearchableLine(page: 0, words: [
                    makeWord("Arrendataria:", x: 0.08, y: 0.22, w: 0.22),
                    makeWord("María", x: 0.32, y: 0.22, w: 0.12),
                    makeWord("García", x: 0.46, y: 0.22, w: 0.13),
                    makeWord("López", x: 0.61, y: 0.22, w: 0.12),
                ]),
                SearchableLine(page: 0, words: [
                    makeWord("Correo:", x: 0.08, y: 0.38, w: 0.14),
                    makeWord("m.garcia@ejemplo.es", x: 0.24, y: 0.38, w: 0.34),
                ]),
                SearchableLine(page: 1, words: [
                    makeWord("Firmado", x: 0.08, y: 0.62, w: 0.16),
                    makeWord("por", x: 0.26, y: 0.62, w: 0.08),
                    makeWord("García", x: 0.36, y: 0.62, w: 0.13),
                    makeWord("el", x: 0.51, y: 0.62, w: 0.05),
                    makeWord("12/12/2026", x: 0.58, y: 0.62, w: 0.20),
                ]),
            ]
        }
    }
#endif

    private var searchField: some View {
        HStack(spacing: ShieldTheme.s2) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(ShieldTheme.secondary(scheme))
                .accessibilityHidden(true)
            TextField(strings.editor("editor_search_placeholder"), text: $query)
                .shieldFont(17)
                .foregroundStyle(ShieldTheme.primary(scheme))
                .autocorrectionDisabled()
                .submitLabel(.search)
                .focused($isSearching)
                .accessibilityIdentifier("editor.search.field")
        }
        .padding(.horizontal, ShieldTheme.s4)
        .frame(minHeight: 52)
        .contentShape(.rect)
        .onTapGesture { isSearching = true }
        .printedCard()
    }

    @ViewBuilder
    private func results(_ matches: [TextMatch]) -> some View {
        let byPage = Dictionary(grouping: matches, by: \.page)
        ForEach(byPage.keys.sorted(), id: \.self) { page in
            VStack(alignment: .leading, spacing: ShieldTheme.s2) {
                Text(strings.editor("editor_page_indicator", page + 1, vm.pageCount))
                    .shieldFont(15, weight: .semibold)
                    .foregroundStyle(ShieldTheme.secondary(scheme))
                    .accessibilityAddTraits(.isHeader)
                VStack(spacing: 0) {
                    ForEach(byPage[page] ?? []) { match in
                        row(match)
                        if match.id != byPage[page]?.last?.id {
                            ShieldDivider().padding(.leading, ShieldTheme.s4)
                        }
                    }
                }
                .printedCard()
            }
        }
    }

    private func row(_ match: TextMatch) -> some View {
        let covered = vm.isCovered(match.rect, page: match.page)
        let selected = covered || isChosen(match)
        return Button {
            if flipped.remove(match.id) == nil { flipped.insert(match.id) }
        } label: {
            HStack(spacing: ShieldTheme.s3) {
                (Text(match.before) + Text(match.found).bold().foregroundStyle(ShieldTheme.accentColor(scheme))
                    + Text(match.after))
                    .shieldFont(16)
                    .foregroundStyle(ShieldTheme.primary(scheme))
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: covered ? "checkmark.shield.fill" : selected ? "checkmark.circle.fill" : "circle")
                    .shieldFont(22)
                    .foregroundStyle(selected ? ShieldTheme.accentColor(scheme) : ShieldTheme.tertiary(scheme))
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, ShieldTheme.s4)
            .padding(.vertical, ShieldTheme.s3)
            .frame(minHeight: 56)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(covered)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityValue(covered ? strings.editor("editor_finding_covered") : "")
        .accessibilityIdentifier("editor.search.match")
    }

    /// Whole words start chosen. A match inside a longer word waits for the person to decide.
    private func isChosen(_ match: TextMatch) -> Bool { match.isWholeWord != flipped.contains(match.id) }
}
