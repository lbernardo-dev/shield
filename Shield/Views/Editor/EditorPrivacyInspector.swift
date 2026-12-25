import SwiftUI

// MARK: - PrivacyInspectorTab

enum PrivacyInspectorTab: String, CaseIterable, Identifiable {
    case detections
    case mask

    var id: String { rawValue }
    var label: String { LanguageManager.shared.editor("inspector_\(rawValue)") }
}

// MARK: - EditorPrivacyInspector

/// The page as a list: what was found with its text, and every mask with its fine controls.
/// The watermark and the export have their own place in the tools and in the bar.
struct EditorPrivacyInspector: View {
    @ObservedObject var vm: EditorViewModel
    let lang: AppLanguage
    let isPro: Bool
    let searchQuery: String
    @Binding var activeTab: PrivacyInspectorTab
    let onOpenOCR: () -> Void
    let onPersist: () -> Void
    var onTriggerPaywall: () -> Void
    @Environment(\.colorScheme) private var scheme
    @State private var revealedSearchMatchIDs: Set<String> = []

    private var strings: LanguageManager { .shared }

    private var currentSearchOccurrences: [LocalSearchOccurrence] {
        vm.doc.localSearchOccurrences(for: searchQuery, pageIndex: vm.currentPage)
    }

    var body: some View {
        VStack(spacing: 0) {
            tabSelector
                .padding(.horizontal, ShieldTheme.s4)
                .padding(.vertical, ShieldTheme.s3)

            ScrollView {
                VStack(alignment: .leading, spacing: ShieldTheme.s5) {
                    switch activeTab {
                    case .detections: detectionsSection
                    case .mask: maskSection
                    }
                }
                .padding(.horizontal, ShieldTheme.s4)
                .padding(.bottom, ShieldTheme.s5)
                .frame(maxWidth: .infinity, alignment: .topLeading)
            }
            .accessibilityIdentifier("editor.inspector.scroll")
        }
        .background(ShieldTheme.pageBackground(scheme))
        .onChange(of: searchQuery) { _, _ in revealedSearchMatchIDs.removeAll() }
        .onChange(of: vm.currentPage) { _, _ in revealedSearchMatchIDs.removeAll() }
    }

    // MARK: - Tabs

    private var tabSelector: some View {
        HStack(spacing: ShieldTheme.s1) {
            ForEach(PrivacyInspectorTab.allCases) { tab in
                let isSelected = activeTab == tab
                Button { activeTab = tab } label: {
                    Text(tab.label)
                        .shieldFont(14, weight: isSelected ? .bold : .medium)
                        .foregroundStyle(isSelected ? ShieldTheme.accentColor(scheme) : ShieldTheme.secondary(scheme))
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(isSelected ? ShieldTheme.accentDim(scheme) : .clear, in: Capsule())
                        .contentShape(.capsule)
                }
                .buttonStyle(ScaleButtonStyle())
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .accessibilityIdentifier("editor.inspector.tab.\(tab.id)")
            }
        }
        .background(ShieldTheme.rowBackground(scheme), in: Capsule())
        .sensoryFeedback(.selection, trigger: activeTab)
    }

    // MARK: - Pieces

    private func heading(_ title: String, count: Int? = nil) -> some View {
        HStack {
            Text(title)
                .shieldFont(17, weight: .bold)
                .foregroundStyle(ShieldTheme.primary(scheme))
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: ShieldTheme.s2)
            if let count {
                Text(count, format: .number)
                    .shieldFont(14, weight: .semibold)
                    .foregroundStyle(ShieldTheme.secondary(scheme))
            }
        }
    }

    private func card<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(spacing: 0) { content() }
            .background(ShieldTheme.cardBackground(scheme), in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(ShieldTheme.line(scheme)))
    }

    /// The whole row covers or uncovers the data.
    private func row(
        _ title: String, detail: String?, icon: String, isCovered: Bool, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: ShieldTheme.s3) {
                Image(systemName: icon)
                    .shieldFont(16, weight: .semibold)
                    .foregroundStyle(ShieldTheme.accentColor(scheme))
                    .frame(minWidth: 28)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .shieldFont(15, weight: .semibold)
                        .foregroundStyle(ShieldTheme.primary(scheme))
                    if let detail {
                        Text(detail)
                            .shieldFont(13)
                            .foregroundStyle(ShieldTheme.secondary(scheme))
                            .lineLimit(2)
                    }
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: isCovered ? "checkmark.circle.fill" : "circle")
                    .shieldFont(22)
                    .foregroundStyle(isCovered ? ShieldTheme.success : ShieldTheme.tertiary(scheme))
                    .contentTransition(.symbolEffect(.replace))
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, ShieldTheme.s4)
            .padding(.vertical, ShieldTheme.s2)
            .frame(minHeight: 56)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityValue(strings.editor(isCovered ? "editor_finding_covered" : "editor_finding_visible"))
    }

    private var rowDivider: some View {
        Divider().overlay(ShieldTheme.line(scheme)).padding(.leading, 60)
    }

    // MARK: - Detections

    @ViewBuilder
    private var detectionsSection: some View {
        if !currentSearchOccurrences.isEmpty { localSearchSection }

        let found = vm.findings(lang: lang)
        let pending = found.filter { !vm.isProtected($0.rects) }

        if found.isEmpty {
            VStack(spacing: ShieldTheme.s3) {
                Image(systemName: "text.viewfinder")
                    .shieldFont(30, weight: .medium)
                    .foregroundStyle(ShieldTheme.accentColor(scheme))
                    .accessibilityHidden(true)
                Text(strings.editor("inspector_no_fields_automatically_detected_on_this"))
                    .shieldFont(17, weight: .bold)
                    .foregroundStyle(ShieldTheme.primary(scheme))
                Text(strings.editor("editor_ocr_empty_inspector_explanation"))
                    .shieldFont(14)
                    .foregroundStyle(ShieldTheme.secondary(scheme))
                DockAction(strings.editor("editor_ocr_empty_inspector_action"), icon: "text.viewfinder", action: onOpenOCR)
                    .accessibilityIdentifier("editor.inspector.openOCR")
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
            .padding(.vertical, ShieldTheme.s6)
        } else {
            VStack(alignment: .leading, spacing: ShieldTheme.s3) {
                heading(
                    pending.isEmpty
                        ? strings.editor("editor_detect_all_covered")
                        : strings.editor("editor_detect_pending", found.count - pending.count, found.count)
                )
                if vm.detectedItems.isEmpty {
                    // These are the usual places for this kind of document, not what the page says.
                    ShieldButton(
                        label: strings.editor("editor_ocr_empty_inspector_action"), icon: "text.viewfinder",
                        style: .secondary, action: onOpenOCR
                    )
                    .accessibilityIdentifier("editor.inspector.openOCR")
                }
                card {
                    let listed = found.filter { $0.id != "faces" }
                    ForEach(listed) { item in
                        let isCovered = vm.isProtected(item.rects)
                        row(item.title, detail: item.text, icon: item.icon, isCovered: isCovered) {
                            isCovered ? vm.unprotect(item.rects) : vm.protect(item.rects)
                        }
                        .accessibilityIdentifier("editor.inspector.finding.\(item.id)")
                        if item.id != listed.last?.id { rowDivider }
                    }
                }
                if !pending.isEmpty {
                    ShieldButton(label: strings.editor("editor_cover_all"), icon: "checkmark.shield.fill") {
                        vm.protect(pending.flatMap(\.rects))
                    }
                    .accessibilityIdentifier("editor.inspector.protectAll")
                }
                if !vm.redactions.isEmpty {
                    ShieldButton(label: strings.editor("inspector_clear"), icon: "eraser", style: .ghost) {
                        vm.removeAllRedactionsOnPage()
                    }
                    .accessibilityIdentifier("editor.inspector.clear")
                }
            }
        }

        if !vm.currentPageFaceSuggestions.isEmpty { facesSection }
    }

    private var facesSection: some View {
        VStack(alignment: .leading, spacing: ShieldTheme.s3) {
            heading(strings.editor("editor_face_suggestions_section"))
            Text(strings.editor("editor_face_suggestions_guidance"))
                .shieldFont(13)
                .foregroundStyle(ShieldTheme.secondary(scheme))
            card {
                let faces = Array(vm.currentPageFaceSuggestions.enumerated())
                ForEach(faces, id: \.element.id) { index, face in
                    let isCovered = vm.isFaceSuggestionProtected(face)
                    HStack(spacing: 0) {
                        row(
                            strings.editor("editor_face_suggestions_item", index + 1),
                            detail: nil, icon: "face.smiling", isCovered: isCovered
                        ) {
                            vm.acceptFaceSuggestion(face)
                            onPersist()
                        }
                        .disabled(isCovered)
                        .accessibilityIdentifier("editor.inspector.faceSuggestion.\(index)")
                        Button {
                            vm.dismissFaceSuggestion(face)
                            onPersist()
                        } label: {
                            Image(systemName: "xmark")
                                .shieldFont(14, weight: .semibold)
                                .foregroundStyle(ShieldTheme.secondary(scheme))
                                .frame(width: 44, height: 44)
                                .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .padding(.trailing, ShieldTheme.s2)
                        .accessibilityLabel(strings.editor("editor_face_suggestions_dismiss"))
                        .accessibilityIdentifier("editor.inspector.dismissFaceSuggestion.\(index)")
                    }
                    if index != faces.count - 1 { rowDivider }
                }
            }
        }
    }

    private var localSearchSection: some View {
        VStack(alignment: .leading, spacing: ShieldTheme.s3) {
            heading(strings.editor("editor_local_search_matches_heading"), count: currentSearchOccurrences.count)
            card {
                ForEach(Array(currentSearchOccurrences.enumerated()), id: \.element.id) { index, occurrence in
                    let isRevealed = revealedSearchMatchIDs.contains(occurrence.id)
                    HStack(spacing: ShieldTheme.s3) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(strings.editor("editor_local_search_match_page", index + 1, occurrence.pageIndex + 1))
                                .shieldFont(13)
                                .foregroundStyle(ShieldTheme.secondary(scheme))
                            Text(isRevealed ? occurrence.protectedText : "••••••••")
                                .shieldFont(15, weight: .semibold)
                                .foregroundStyle(ShieldTheme.primary(scheme))
                                .lineLimit(2)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Button(strings.editor(
                            isRevealed ? "editor_local_search_hide" : "editor_local_search_reveal"
                        )) {
                            revealedSearchMatchIDs.formSymmetricDifference([occurrence.id])
                        }
                        .shieldFont(14, weight: .semibold)
                        .foregroundStyle(ShieldTheme.accentColor(scheme))
                        .frame(minWidth: 44, minHeight: 44)
                        .accessibilityIdentifier("editor.searchMatch.reveal.\(index)")
                    }
                    .padding(.horizontal, ShieldTheme.s4)
                    .padding(.vertical, ShieldTheme.s2)
                }
            }
        }
        .accessibilityIdentifier("editor.localSearch.matches")
    }

    // MARK: - Masks

    @ViewBuilder
    private var maskSection: some View {
        if let mask = vm.redactions.first(where: { $0.id == vm.activeRedactionID }) {
            VStack(alignment: .leading, spacing: ShieldTheme.s3) {
                heading(strings.editor("inspector_selected_mask"))
                styles(current: mask.style) { vm.changeStyle(of: mask.id, to: $0) }
            }
            VStack(alignment: .leading, spacing: ShieldTheme.s3) {
                heading(strings.editor("inspector_fine_position_adjustment"))
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: ShieldTheme.s4) { moveButtons; Spacer(minLength: 0); sizeButtons }
                    VStack(alignment: .leading, spacing: ShieldTheme.s2) { moveButtons; sizeButtons }
                }
            }
            VStack(spacing: ShieldTheme.s2) {
                ShieldButton(label: strings.editor("inspector_delete"), icon: "trash", style: .danger) {
                    vm.removeRedaction(id: mask.id)
                }
                ShieldButton(label: strings.editor("editor_done"), style: .ghost) { vm.activeRedactionID = nil }
            }
        } else {
            VStack(alignment: .leading, spacing: ShieldTheme.s3) {
                heading(strings.editor("inspector_masks_on_this_page"), count: vm.redactions.count)
                if vm.redactions.isEmpty {
                    Text(strings.editor("inspector_draw_a_rectangle_over_the_document"))
                        .shieldFont(14)
                        .foregroundStyle(ShieldTheme.secondary(scheme))
                } else {
                    card {
                        ForEach(Array(vm.redactions.enumerated()), id: \.element.id) { index, mask in
                            Button { vm.activeRedactionID = mask.id } label: {
                                HStack(spacing: ShieldTheme.s3) {
                                    Text("\(index + 1)")
                                        .shieldFont(14, weight: .bold)
                                        .foregroundStyle(ShieldTheme.accentColor(scheme))
                                        .frame(minWidth: 28)
                                    Text(mask.style.localizedLabel)
                                        .shieldFont(15, weight: .semibold)
                                        .foregroundStyle(ShieldTheme.primary(scheme))
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                    Image(systemName: "chevron.right")
                                        .shieldFont(13, weight: .semibold)
                                        .foregroundStyle(ShieldTheme.tertiary(scheme))
                                        .accessibilityHidden(true)
                                }
                                .padding(.horizontal, ShieldTheme.s4)
                                .frame(minHeight: 52)
                                .contentShape(.rect)
                            }
                            .buttonStyle(.plain)
                            if index != vm.redactions.count - 1 { rowDivider }
                        }
                    }
                }
            }
            VStack(alignment: .leading, spacing: ShieldTheme.s3) {
                heading(strings.editor("inspector_default_mask_style"))
                styles(current: vm.maskStyle) { vm.maskStyle = $0 }
            }
        }
    }

    private func styles(current: MaskStyle, onSelect: @escaping (MaskStyle) -> Void) -> some View {
        MaskStylePicker(
            selected: Binding(get: { current }, set: { _ in }),
            lang: lang,
            isUnlocked: { PremiumManager.shared.canUseStyle($0) },
            onLockedSelect: { _ in onTriggerPaywall() },
            onSelect: onSelect
        )
        .padding(.horizontal, -ShieldTheme.s4)
    }

    private var moveButtons: some View {
        HStack(spacing: ShieldTheme.s2) {
            DockIconAction(strings.editor("inspector_move_left"), icon: "arrow.left") { nudge(dx: -0.01) }
            DockIconAction(strings.editor("inspector_move_right"), icon: "arrow.right") { nudge(dx: 0.01) }
            DockIconAction(strings.editor("inspector_move_up"), icon: "arrow.up") { nudge(dy: -0.01) }
            DockIconAction(strings.editor("inspector_move_down"), icon: "arrow.down") { nudge(dy: 0.01) }
        }
    }

    private var sizeButtons: some View {
        HStack(spacing: ShieldTheme.s2) {
            DockIconAction(strings.editor("inspector_smaller"), icon: "minus") { nudge(size: -0.02) }
            DockIconAction(strings.editor("inspector_larger"), icon: "plus") { nudge(size: 0.02) }
        }
    }

    private func nudge(dx: CGFloat = 0, dy: CGFloat = 0, size: CGFloat = 0) {
        guard let id = vm.activeRedactionID,
              let redaction = vm.redactions.first(where: { $0.id == id }) else { return }
        var rect = redaction.rect
        rect.origin.x = max(0, min(1 - rect.width, rect.origin.x + dx))
        rect.origin.y = max(0, min(1 - rect.height, rect.origin.y + dy))
        rect.size.width = max(0.02, min(1 - rect.origin.x, rect.width + size))
        rect.size.height = max(0.02, min(1 - rect.origin.y, rect.height + size))
        vm.resizeRedaction(id: id, newRect: rect)
    }
}
