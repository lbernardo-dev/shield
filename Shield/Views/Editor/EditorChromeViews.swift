import SwiftUI

// MARK: - EditorPanel

/// The editor's tools. Every one is always on screen; the chosen one shows its name.
enum EditorPanel: String, CaseIterable, Identifiable {
    case detect
    case cover
    case purpose
    case watermark
    case adjust
    case pages

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .detect: "sparkles"
        case .cover: "rectangle.fill.on.rectangle.angled.fill"
        case .purpose: "shield.lefthalf.filled"
        case .watermark: "drop.halffull"
        case .adjust: "slider.horizontal.3"
        case .pages: "square.stack"
        }
    }

    var requiresPro: Bool { self == .watermark || self == .adjust }

    var title: String { LanguageManager.shared.editor("editor_panel_\(rawValue)") }
}

// MARK: - EditorDock

/// One place for everything that acts on the document: the tools, and what the chosen one offers.
struct EditorDock: View {
    @ObservedObject var vm: EditorViewModel
    @Binding var panel: EditorPanel
    let lang: AppLanguage
    let isPro: Bool
    /// Nil when the list is already beside the document.
    let onOpenList: (() -> Void)?
    let onOpenProfiles: () -> Void
    let onOpenWatermark: () -> Void
    let onOpenSearch: () -> Void
    let onOpenScanReview: () -> Void
    let onLocked: (PremiumFeature) -> Void

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var strings: LanguageManager { .shared }
    private var panels: [EditorPanel] {
        EditorPanel.allCases.filter { $0 != .pages || vm.pageCount > 1 }
    }

    var body: some View {
        VStack(spacing: 0) {
            tabs
            content
                .dockPanel()
                .id(vm.activeRedactionID == nil ? panel : .cover)
                .transition(.opacity)
                .dockTray()
        }
        .animation(reduceMotion ? nil : ShieldMotion.state, value: panel)
        .animation(reduceMotion ? nil : ShieldMotion.state, value: vm.activeRedactionID)
    }

    // MARK: Tools

    private var tabs: some View {
        DockTabs(
            items: panels, selected: panel,
            title: \.title, icon: \.icon, badge: badge,
            identifier: { "editor.panel.\($0.rawValue)" }, onSelect: select
        )
    }

    private func badge(_ item: EditorPanel) -> Bool {
        switch item {
        case .detect: pendingCount > 0
        case .pages: !vm.batchReviewPendingPageIndices.isEmpty
        default: false
        }
    }

    private func select(_ item: EditorPanel) {
        vm.activeRedactionID = nil
        if vm.tool != .pan { vm.tool = .rect }
        panel = item
    }

    @ViewBuilder
    private var content: some View {
        if vm.activeRedactionID != nil {
            coverPanel
        } else {
            switch panel {
            case .detect: detectPanel
            case .cover: coverPanel
            case .purpose: purposePanel
            case .watermark: watermarkPanel
            case .adjust: adjustPanel
            case .pages: pagesPanel
            }
        }
    }

    // MARK: Detect

    private var findings: [EditorFinding] { vm.findings(lang: lang) }

    private var pendingCount: Int { findings.filter { !vm.isProtected($0.textRects) }.count }

    private var detectPanel: some View {
        let found = findings
        let pending = found.filter { !vm.isProtected($0.textRects) }
        return VStack(spacing: ShieldTheme.s2) {
            if vm.isAnalyzingOCRSuggestions && found.isEmpty {
                DockHeader(strings.editor("editor_sensitive_analyzing")) { ProgressView() }
            } else if found.isEmpty {
                DockHeader(
                    strings.editor("editor_detect_none"), detail: strings.editor("editor_detect_none_detail")
                ) {
                    DockAction(strings.editor("editor_panel_cover"), icon: "plus.rectangle") { panel = .cover }
                }
                if let onOpenList {
                    DockChips {
                        ToolChip(title: strings.editor("editor_open_list"), icon: "text.viewfinder", action: onOpenList)
                            .accessibilityIdentifier("editor.inspector.open")
                    }
                }
            } else {
                DockHeader(
                    pending.isEmpty
                        ? strings.editor("editor_detect_all_covered")
                        : strings.editor("editor_detect_pending", found.count - pending.count, found.count),
                    detail: strings.editor(pending.isEmpty ? "editor_detect_review" : "editor_detect_hint")
                ) {
                    HStack(spacing: ShieldTheme.s2) {
                        if let onOpenList {
                            DockIconAction(strings.editor("editor_open_list"), icon: "list.bullet", action: onOpenList)
                                .accessibilityIdentifier("editor.inspector.open")
                        }
                        if !pending.isEmpty {
                            // Avoid duplicating "Cover all" when the side inspector is already visible (iPad/Duo).
                            if onOpenList != nil {
                                DockAction(strings.editor("editor_cover_all"), icon: "checkmark.shield.fill") {
                                    vm.protect(pending.flatMap(\.rects))
                                    AppState.trackEvent("smart_chip_protect_all_applied", properties: [
                                        "categories_count": String(pending.count)
                                    ])
                                }
                                .accessibilityIdentifier("editor.detect.coverAll")
                            }
                        } else if vm.batchReviewPendingPageIndices.isEmpty, let next = nextUnseenPage {
                            DockAction(strings.editor("editor_next_page"), icon: "arrow.right") { vm.goToPage(next) }
                        }
                    }
                }
                DockChips {
                    ForEach(found) { item in
                        let done = vm.isProtected(item.textRects)
                        ToolChip(title: item.title, icon: item.icon, state: done ? .done : .normal) {
                            done ? vm.unprotect(item.rects, text: item.textRects) : vm.protect(item.rects)
                        }
                        .accessibilityValue(strings.editor(done ? "editor_finding_covered" : "editor_finding_visible"))
                        .accessibilityIdentifier("editor.finding.\(item.id)")
                    }
                }
            }
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: vm.redactions.count) { _, _ in ShieldHaptics.isEnabled }
    }

    private var nextUnseenPage: Int? {
        (vm.currentPage + 1..<max(vm.currentPage + 1, vm.pageCount))
            .first { !vm.doc.viewedPageIndices.contains($0) }
    }

    // MARK: Cover

    private var coverPanel: some View {
        VStack(spacing: ShieldTheme.s2) {
            if let id = vm.activeRedactionID {
                DockHeader(strings.editor("inspector_selected_mask")) {
                    HStack(spacing: ShieldTheme.s2) {
                        if let onOpenList {
                            DockIconAction(strings.editor("editor_fine_tune"), icon: "dpad", action: onOpenList)
                        }
                        DockIconAction(strings.editor("inspector_delete"), icon: "trash", tint: ShieldTheme.danger) {
                            vm.removeRedaction(id: id)
                        }
                        .accessibilityIdentifier("editor.deleteMask")
                        DockIconAction(strings.editor("editor_done"), icon: "checkmark") { vm.activeRedactionID = nil }
                    }
                }
            } else {
                DockHeader(strings.editor("editor_cover_title"), detail: strings.editor("editor_cover_hint")) {
                    HStack(spacing: ShieldTheme.s2) {
                        DockIconAction(
                            strings.editor("editor_search_title"), icon: "text.magnifyingglass", action: onOpenSearch)
                            .accessibilityIdentifier("editor.search.open")
                        if vm.pageCount > 1, !vm.redactions.isEmpty {
                            DockIconAction(strings.editor("editor_repeat_all_pages"), icon: "square.on.square") {
                                vm.propagateCurrentPageToAllPages()
                                vm.notice = strings.editor("editor_repeat_all_pages_done")
                            }
                        }
                        DockIconAction(strings.editor("editor_add_accessible_mask"), icon: "plus") {
                            vm.addAccessibleMask()
                        }
                        .accessibilityHint(strings.editor("editor_add_accessible_mask_hint"))
                        .accessibilityIdentifier("editor.addMask")
                    }
                }
            }
            MaskStylePicker(
                selected: Binding(
                    get: { vm.redactions.first { $0.id == vm.activeRedactionID }?.style ?? vm.maskStyle },
                    set: { vm.maskStyle = $0 }
                ),
                lang: lang,
                isUnlocked: { PremiumManager.shared.canUseStyle($0) },
                onLockedSelect: { _ in onLocked(.advancedStyles) }
            ) { style in
                if let id = vm.activeRedactionID { vm.changeStyle(of: id, to: style) }
            }
        }
    }

    // MARK: Purpose

    private var purposePanel: some View {
        VStack(spacing: ShieldTheme.s2) {
            DockHeader(strings.editor("editor_purpose_title"), detail: strings.editor("editor_purpose_hint")) {
                DockIconAction(
                    strings.editor("editor_protection_profiles_title"), icon: "person.crop.rectangle.stack",
                    action: onOpenProfiles
                )
                .accessibilityIdentifier("editor.profiles.open")
            }
            DockChips {
                ForEach(RedactionMode.allCases) { mode in
                    let locked = mode.requiresPro && !isPro
                    ToolChip(
                        title: mode.label(lang: lang), icon: mode.icon,
                        state: locked ? .locked : vm.activeMode == mode ? .selected : .normal
                    ) {
                        guard !locked, vm.applyMode(mode) else { return onLocked(.professionalModes) }
                    }
                    .accessibilityIdentifier("editor.mode.\(mode.rawValue)")
                }
            }
        }
    }

    // MARK: Watermark

    private var watermarkPanel: some View {
        let presets = ["rental", "job", "hotel", "verification", "no_original", "confidential"]
        let today = Date().formatted(Date.FormatStyle(date: .numeric).locale(Locale(identifier: lang.rawValue)))
        return VStack(spacing: ShieldTheme.s2) {
            DockHeader(
                strings.editor(vm.watermark == nil ? "editor_mark_off" : "editor_mark_on"),
                detail: vm.watermark?.text ?? strings.editor("editor_mark_hint")
            ) {
                HStack(spacing: ShieldTheme.s2) {
                    if vm.watermark != nil {
                        DockIconAction(strings.editor("editor_watermark_remove"), icon: "trash", tint: ShieldTheme.danger) {
                            vm.setWatermark(nil)
                        }
                    }
                    DockIconAction(strings.editor("editor_mark_customize"), icon: "pencil") {
                        isPro ? onOpenWatermark() : onLocked(.customWatermarks)
                    }
                    .accessibilityIdentifier("editor.watermark.customize")
                }
            }
            DockChips {
                ToolChip(
                    title: strings.editor("editor_mark_recipient"), icon: "person.badge.shield.checkmark",
                    state: isPro ? .normal : .locked
                ) {
                    isPro ? onOpenWatermark() : onLocked(.customWatermarks)
                }
                .accessibilityIdentifier("editor.watermark.recipient")
                ForEach(presets, id: \.self) { name in
                    let text = strings.editor("editor_watermark_preset_\(name)", today)
                    ToolChip(
                        title: text, icon: "drop.halffull",
                        state: !isPro ? .locked : vm.watermark?.text == text ? .selected : .normal
                    ) {
                        guard isPro else { return onLocked(.customWatermarks) }
                        var mark = vm.watermark ?? Watermark(text: text)
                        mark.text = text
                        vm.setWatermark(mark)
                    }
                }
            }
        }
    }

    // MARK: Adjust

    @ViewBuilder
    private var adjustPanel: some View {
        if isPro {
            ImageAdjustToolbar(vm: vm, onOpenScanReview: onOpenScanReview)
        } else {
            DockHeader(strings.editor("editor_adjust_title"), detail: strings.editor("editor_adjust_hint")) {
                DockAction(AccessConfiguration.productName, icon: "lock.fill") { onLocked(.advancedAdjustments) }
            }
        }
    }

    // MARK: Pages

    private var pagesPanel: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: ShieldTheme.s3) {
                    ForEach(0..<vm.pageCount, id: \.self) { index in
                        EditorPageThumbnail(vm: vm, index: index).id(index)
                    }
                }
                .padding(.horizontal, ShieldTheme.s4)
            }
            .frame(height: 96)
            .onAppear { proxy.scrollTo(vm.currentPage, anchor: .center) }
            .onChange(of: vm.currentPage) { _, page in
                withAnimation(reduceMotion ? nil : ShieldMotion.state) { proxy.scrollTo(page, anchor: .center) }
            }
        }
    }
}

// MARK: - EditorFinding

/// Something sensitive on the page, offered the same way by the tools and by the list.
struct EditorFinding: Identifiable {
    let id: String
    let title: String
    var text: String?
    let icon: String
    let rects: [CGRect]
    /// The printed text inside each of `rects`; the same zones when there is no text.
    let textRects: [CGRect]

    init(id: String, title: String, text: String? = nil, icon: String, rects: [CGRect], textRects: [CGRect]? = nil) {
        self.id = id
        self.title = title
        self.text = text
        self.icon = icon
        self.rects = rects
        self.textRects = textRects ?? rects
    }
}

extension EditorViewModel {
    func findings(lang: AppLanguage) -> [EditorFinding] {
        let strings = LanguageManager.shared
        var result = OCRSensitiveEntityKind.allCases.compactMap { kind -> EditorFinding? in
            let items = detectedItems.filter { $0.kind == kind }
            guard !items.isEmpty else { return nil }
            return EditorFinding(
                id: kind.rawValue, title: kind.title(lang: lang),
                text: items.map(\.value).joined(separator: ", "), icon: kind.icon,
                rects: items.flatMap(\.rects), textRects: items.flatMap(\.textRects)
            )
        }
        if result.isEmpty {
            // Nothing read yet: offer the places this kind of document always uses.
            result = fieldBoxes.map { box in
                let label = box.localizedLabel
                // Labels copied from the document are printed in capitals.
                let title = label.count > 4 && label == label.uppercased()
                    ? label.prefix(1) + label.dropFirst().lowercased() : label
                return EditorFinding(id: box.id, title: title, icon: "textformat", rects: [box.rect])
            }
        }
        let faces = currentPageFaceSuggestions.map {
            OCRService.protectiveFaceMaskRect(around: $0.boundingRect, rollDegrees: $0.rollDegrees)
        }
        if !faces.isEmpty {
            result.append(EditorFinding(
                id: "faces", title: strings.editor("editor_finding_faces"), icon: "face.smiling", rects: faces))
        }
        let signatures = signatureRects
        if !signatures.isEmpty {
            result.append(EditorFinding(
                id: "signature", title: strings.editor("editor_finding_signature"),
                icon: "signature", rects: signatures))
        }
        return result
    }
}
