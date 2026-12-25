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
                        ShieldStateView(
                            kind: .loading, title: strings.editor("editor_search_reading"),
                            message: strings.editor("editor_page_indicator", min(pagesRead + 1, vm.pageCount), vm.pageCount)
                        )
                        .frame(maxWidth: .infinity)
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
            .safeAreaInset(edge: .bottom) {
                if !matches.isEmpty {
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
                    .opacity(chosen.isEmpty ? 0.5 : 1)
                    .accessibilityIdentifier("editor.search.cover")
                    .padding(ShieldTheme.s4)
                    .bottomBarFade(scheme)
                }
            }
        }
        .task {
            isSearching = true
            let reading = await vm.readTextForSearch { pagesRead = $0 }
            guard !Task.isCancelled else { return }
            lines = reading.lines
            unreadPages = reading.unreadPages
            isReading = false
        }
    }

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
        .background(ShieldTheme.cardBackground(scheme), in: .rect(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(ShieldTheme.line(scheme), lineWidth: 1))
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
                .background(ShieldTheme.cardBackground(scheme), in: .rect(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(ShieldTheme.line(scheme), lineWidth: 1))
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
