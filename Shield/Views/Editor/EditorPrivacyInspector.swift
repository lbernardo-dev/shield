import SwiftUI
import UIKit

// MARK: - PrivacyInspectorTab

enum PrivacyInspectorTab: String, CaseIterable, Identifiable {
    case detections
    case ocr
    case mask

    var id: String { rawValue }
    var label: String {
        switch self {
        case .detections: LanguageManager.shared.editor("inspector_detections")
        case .ocr: LanguageManager.shared.editor("editor_inspector_tab_ocr")
        case .mask: LanguageManager.shared.editor("inspector_mask")
        }
    }
}

// MARK: - EditorPrivacyInspector

/// Unified page review sheet / side inspector: detected fields, full OCR & text analysis
/// (with Apple Private Cloud Compute enrichment), and fine mask editing.
struct EditorPrivacyInspector: View {
    @ObservedObject var vm: EditorViewModel
    let lang: AppLanguage
    let isPro: Bool
    let searchQuery: String
    @Binding var activeTab: PrivacyInspectorTab
    let onPersist: () -> Void
    var onTriggerPaywall: () -> Void
    @Environment(\.colorScheme) private var scheme
    @State private var revealedSearchMatchIDs: Set<String> = []

    // OCR & text analysis state (merged from OCRSheetView)
    @State private var copiedKey: String? = nil
    @State private var isRunningOCR = false
    @State private var ocrError: String? = nil
    @State private var showFullText = false
    @State private var pageObservations: [OCRService.TextObservation] = []
    @State private var sourceImagesAvailable = false
    @State private var privateCloudStatus: SmartFieldExtractor.PrivateCloudStatus = .featureDisabled
    @State private var showPrivateCloudConsent = false
    @State private var privateCloudMessageKey: String?
    @State private var analysisTask: Task<Void, Never>?
    @State private var analysisRequestID = UUID()
    @State private var pendingStyleChange: MaskStyle? = nil

    private var strings: LanguageManager { .shared }

    private var currentSearchOccurrences: [LocalSearchOccurrence] {
        vm.doc.localSearchOccurrences(for: searchQuery, pageIndex: vm.currentPage)
    }

    private var pageEvidence: OCRPageEvidence? {
        vm.doc.fields.ocrPageEvidence?.first { $0.pageIndex == vm.currentPage }
    }

    private var detectedItems: [AutoRedactions.DetectedItem] {
        pageEvidence.map(AutoRedactions.detectedItems(in:)) ?? []
    }

    /// Only an identity document is expected to carry these; elsewhere nothing is "missing".
    private var missingItems: [OCRSensitiveEntityKind] {
        guard vm.currentPage == 0,
              let type = vm.doc.fields.ocrDocumentType,
              type != OCRService.DetectedDocumentType.document.rawValue else { return [] }
        let found = Set(detectedItems.map(\.kind))
        return [.documentNumber, .fullName, .dateOfBirth, .expirationDate, .nationality, .address]
            .filter { !found.contains($0) }
    }

    private var effectiveObservations: [OCRService.TextObservation] {
        if !pageObservations.isEmpty { return pageObservations }
        return (pageEvidence?.observations ?? []).map {
            OCRService.TextObservation(text: $0.text, boundingRect: $0.boundingRect, confidence: $0.confidence)
        }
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
                    case .ocr: ocrSection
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
        .onAppear {
            refreshPrivateCloudStatus()
            sourceImagesAvailable = !loadSourceImages().isEmpty
        }
        .onDisappear {
            cancelCurrentAnalysis()
        }
        .onChange(of: searchQuery) { _, _ in revealedSearchMatchIDs.removeAll() }
        .onChange(of: vm.currentPage) { _, _ in
            revealedSearchMatchIDs.removeAll()
            pageObservations = []
            ocrError = nil
            privateCloudMessageKey = nil
        }
        .confirmationDialog(
            strings.editor("editor_ocr_pcc_consent_title"),
            isPresented: $showPrivateCloudConsent,
            titleVisibility: .visible
        ) {
            Button(strings.editor("editor_ocr_pcc_consent_action")) {
                runPrivateCloudEnrichment()
            }
            Button(strings.common("common_cancel"), role: .cancel) {}
        } message: {
            Text(strings.editor("editor_ocr_pcc_consent_body"))
        }
    }

    // MARK: - Tabs

    private var tabSelector: some View {
        HStack(spacing: ShieldTheme.s1) {
            ForEach(PrivacyInspectorTab.allCases) { tab in
                let isSelected = activeTab == tab
                Button { activeTab = tab } label: {
                    Text(tab.label)
                        .shieldFont(12, weight: isSelected ? .bold : .medium)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .foregroundStyle(isSelected ? ShieldTheme.onHighlight : ShieldTheme.primary(scheme))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 6)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(isSelected ? ShieldTheme.highlight : .clear)
                        .contentShape(.rect)
                }
                .buttonStyle(ScaleButtonStyle())
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .accessibilityIdentifier("editor.inspector.tab.\(tab.id)")
            }
        }
        .printedCard()
        .sensoryFeedback(.selection, trigger: activeTab) { _, _ in ShieldHaptics.isEnabled }
    }

    // MARK: - Pieces

    private func heading(_ title: String, count: Int? = nil) -> some View {
        HStack {
            Text(title)
                .shieldHeading(17)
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
            .printedCard()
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
        let pending = found.filter { !vm.isProtected($0.textRects) }

        if found.isEmpty {
            VStack(spacing: ShieldTheme.s3) {
                Image(systemName: "text.viewfinder")
                    .shieldFont(30, weight: .medium)
                    .foregroundStyle(ShieldTheme.accentColor(scheme))
                    .accessibilityHidden(true)
                Text(strings.editor("inspector_no_fields_automatically_detected_on_this"))
                    .shieldHeading(17)
                    .foregroundStyle(ShieldTheme.primary(scheme))
                Text(strings.editor("editor_ocr_empty_inspector_explanation"))
                    .shieldFont(14)
                    .foregroundStyle(ShieldTheme.secondary(scheme))
                DockAction(strings.editor("editor_ocr_empty_inspector_action"), icon: "text.viewfinder") {
                    activeTab = .ocr
                }
                .accessibilityIdentifier("editor.inspector.openOCR")
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
            .padding(.vertical, ShieldTheme.s6)
        } else {
            let pendingIDs = Set(pending.map(\.id))
            let listedPending = found.filter { $0.id != "faces" && pendingIDs.contains($0.id) }
            let listedCovered = found.filter { $0.id != "faces" && !pendingIDs.contains($0.id) }

            VStack(alignment: .leading, spacing: ShieldTheme.s3) {
                heading(
                    pending.isEmpty
                        ? strings.editor("editor_detect_all_covered")
                        : strings.editor("editor_detect_pending", found.count - pending.count, found.count)
                )
                if vm.detectedItems.isEmpty {
                    ShieldButton(
                        label: strings.editor("editor_ocr_empty_inspector_action"),
                        icon: "text.viewfinder",
                        style: .secondary
                    ) {
                        activeTab = .ocr
                    }
                    .accessibilityIdentifier("editor.inspector.openOCR")
                }

                if !listedPending.isEmpty {
                    Text(strings.editor("editor_inspector_pending_group"))
                        .shieldFont(12, weight: .bold)
                        .foregroundStyle(ShieldTheme.warning)
                        .textCase(.uppercase)
                        .padding(.leading, ShieldTheme.s1)
                        .accessibilityAddTraits(.isHeader)
                    card {
                        ForEach(listedPending) { item in
                            row(item.title, detail: item.text, icon: item.icon, isCovered: false) {
                                vm.protect(item.rects)
                            }
                            .accessibilityIdentifier("editor.inspector.finding.\(item.id)")
                            if item.id != listedPending.last?.id { rowDivider }
                        }
                    }
                }

                if !listedCovered.isEmpty {
                    Text(strings.editor("editor_inspector_covered_group"))
                        .shieldFont(12, weight: .bold)
                        .foregroundStyle(ShieldTheme.success)
                        .textCase(.uppercase)
                        .padding(.leading, ShieldTheme.s1)
                        .accessibilityAddTraits(.isHeader)
                    card {
                        ForEach(listedCovered) { item in
                            row(item.title, detail: item.text, icon: item.icon, isCovered: true) {
                                vm.unprotect(item.rects, text: item.textRects)
                            }
                            .accessibilityIdentifier("editor.inspector.finding.\(item.id)")
                            if item.id != listedCovered.last?.id { rowDivider }
                        }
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

    // MARK: - Unified OCR & Text Tab (merged from OCRSheetView)

    private var ocrSection: some View {
        let items = detectedItems
        let masked = items.filter { vm.isProtected($0.textRects) }.count
        let allMasked = !items.isEmpty && masked >= items.count

        return VStack(alignment: .leading, spacing: ShieldTheme.s4) {
            // Header & status pills
            VStack(alignment: .leading, spacing: ShieldTheme.s2) {
                HStack(spacing: ShieldTheme.s2) {
                    Label(strings.common("common_on_device"), systemImage: "lock.fill")
                        .shieldFont(12, weight: .semibold)
                        .foregroundStyle(ShieldTheme.success)
                    Spacer(minLength: 0)
                    if isRunningOCR {
                        HStack(spacing: 6) {
                            ProgressView().scaleEffect(0.8).tint(ShieldTheme.accentColor(scheme))
                            Text(strings.editor("editor_ocr_analyzing"))
                                .shieldFont(12)
                                .foregroundStyle(ShieldTheme.secondary(scheme))
                        }
                        Button(strings.common("common_cancel")) { cancelCurrentAnalysis() }
                            .shieldFont(13, weight: .semibold)
                            .foregroundStyle(ShieldTheme.accentColor(scheme))
                            .frame(minHeight: 44)
                    } else if sourceImagesAvailable {
                        Button { runOCR() } label: {
                            Label(strings.editor("editor_ocr_reread"), systemImage: "arrow.clockwise")
                                .shieldFont(13, weight: .semibold)
                                .foregroundStyle(ShieldTheme.accentColor(scheme))
                                .frame(minHeight: 44)
                        }
                        .accessibilityIdentifier("editor.ocr.reread")
                    }
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: ShieldTheme.s2) {
                        if let t = vm.doc.fields.ocrDocumentType, !t.isEmpty, t != "(null)" {
                            ocrStatusPill(icon: "doc.text.viewfinder", text: detectedTypeLabel(t), color: ShieldTheme.accentColor(scheme))
                        }
                        if let c = vm.doc.fields.ocrDetectedCountry, !c.isEmpty, c != "(null)" {
                            ocrStatusPill(icon: "globe", text: c, color: ShieldTheme.secondary(scheme))
                        }
                        if let mrzValid = vm.doc.fields.ocrMRZValid {
                            ocrStatusPill(
                                icon: mrzValid ? "checkmark.seal.fill" : "exclamationmark.triangle.fill",
                                text: mrzValid ? "MRZ ✓" : "MRZ ✗",
                                color: mrzValid ? ShieldTheme.success : ShieldTheme.warning
                            )
                        }
                        if let level = vm.doc.fields.ocrRiskLevel, level != "low" {
                            ocrStatusPill(icon: "exclamationmark.triangle.fill", text: "OCR \(level.uppercased())", color: ShieldTheme.warning)
                        }
                        if let err = ocrError {
                            ocrStatusPill(icon: "xmark.circle.fill", text: err, color: ShieldTheme.danger)
                        }
                    }
                }
            }

            // Summary card
            card {
                VStack(alignment: .leading, spacing: ShieldTheme.s3) {
                    HStack(alignment: .top, spacing: ShieldTheme.s3) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(strings.editor("editor_ocr_masked_summary", masked, items.count))
                                .shieldFont(15, weight: .bold)
                                .foregroundStyle(allMasked ? ShieldTheme.success : ShieldTheme.primary(scheme))
                            Text(allMasked
                                 ? strings.editor("editor_ocr_all_fields_masked")
                                 : strings.editor("editor_ocr_fields_visible_count", items.count - masked))
                                .shieldFont(13)
                                .foregroundStyle(ShieldTheme.secondary(scheme))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    if !items.isEmpty {
                        ShieldButton(
                            label: strings.editor(allMasked ? "editor_ocr_unmask_all" : "editor_ocr_mask_all"),
                            icon: allMasked ? "eye" : "eye.slash",
                            style: allMasked ? .secondary : .primary
                        ) {
                            if allMasked {
                                vm.unprotect(items.flatMap(\.rects), text: items.flatMap(\.textRects))
                            } else {
                                vm.protect(items.flatMap(\.rects))
                            }
                        }
                    }
                    Text(strings.editor("editor_ocr_local_ai_privacy_note"))
                        .shieldFont(12)
                        .foregroundStyle(ShieldTheme.secondary(scheme))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(ShieldTheme.s4)
            }

            // Apple Private Cloud Compute enrichment (when applicable)
            privateCloudSection

            // Detected OCR fields (with copy + mask/unmask)
            VStack(alignment: .leading, spacing: ShieldTheme.s2) {
                heading(strings.editor("editor_ocr_detected_fields_title"), count: items.count)
                if items.isEmpty && !isRunningOCR {
                    card {
                        VStack(spacing: ShieldTheme.s2) {
                            Image(systemName: "magnifyingglass")
                                .shieldFont(26)
                                .foregroundStyle(ShieldTheme.tertiary(scheme))
                            Text(strings.editor("editor_ocr_no_fields_detected"))
                                .shieldFont(14)
                                .foregroundStyle(ShieldTheme.secondary(scheme))
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(ShieldTheme.s4)
                    }
                } else {
                    card {
                        ForEach(items) { item in
                            ocrFieldRow(item)
                            if item.id != items.last?.id { rowDivider }
                        }
                    }
                }
            }

            // Missing ID fields (page 0 of identity documents only)
            if !missingItems.isEmpty {
                VStack(alignment: .leading, spacing: ShieldTheme.s2) {
                    heading(strings.editor("editor_ocr_missing_fields_title"), count: missingItems.count)
                    card {
                        ForEach(missingItems, id: \.self) { kind in
                            HStack(spacing: ShieldTheme.s3) {
                                Image(systemName: "minus.circle")
                                    .shieldFont(14)
                                    .foregroundStyle(ShieldTheme.tertiary(scheme))
                                Text(kind.title(lang: lang))
                                    .shieldFont(14, weight: .medium)
                                    .foregroundStyle(ShieldTheme.secondary(scheme))
                                Spacer(minLength: 0)
                            }
                            .padding(.horizontal, ShieldTheme.s4)
                            .frame(minHeight: 44)
                            if kind != missingItems.last { rowDivider }
                        }
                    }
                }
            }

            // MRZ block
            if let mrz = vm.doc.fields.mrz, !mrz.isEmpty {
                VStack(alignment: .leading, spacing: ShieldTheme.s2) {
                    heading("MRZ")
                    Text(mrz)
                        .shieldFont(12, weight: .medium, design: .monospaced)
                        .foregroundStyle(ShieldTheme.secondary(scheme))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(ShieldTheme.s3)
                        .shieldSettingsCard()
                }
            }

            // Full text for current page (collapsible)
            if let pageText = currentOCRPageText, !pageText.isEmpty {
                VStack(alignment: .leading, spacing: ShieldTheme.s2) {
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) { showFullText.toggle() }
                    } label: {
                        HStack {
                            Label(strings.editor("editor_ocr_full_doc"), systemImage: "doc.text")
                                .shieldFont(14, weight: .semibold)
                                .foregroundStyle(ShieldTheme.primary(scheme))
                            Spacer(minLength: 0)
                            Image(systemName: showFullText ? "chevron.up" : "chevron.down")
                                .shieldFont(12, weight: .semibold)
                                .foregroundStyle(ShieldTheme.secondary(scheme))
                        }
                        .padding(.horizontal, ShieldTheme.s4)
                        .frame(minHeight: 48)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .shieldSettingsCard()

                    if showFullText {
                        VStack(alignment: .trailing, spacing: ShieldTheme.s2) {
                            Text(pageText)
                                .shieldFont(12, design: .monospaced)
                                .foregroundStyle(ShieldTheme.secondary(scheme))
                                .textSelection(.enabled)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Button {
                                UIPasteboard.general.string = pageText
                                copiedKey = "full-text"
                                Task { @MainActor in
                                    try? await Task.sleep(for: .milliseconds(1200))
                                    if copiedKey == "full-text" { copiedKey = nil }
                                }
                            } label: {
                                Label(
                                    copiedKey == "full-text"
                                        ? strings.editor("editor_ocr_copied")
                                        : strings.editor("editor_ocr_copy_all"),
                                    systemImage: copiedKey == "full-text" ? "checkmark" : "doc.on.doc"
                                )
                                .shieldFont(13, weight: .semibold)
                                .foregroundStyle(copiedKey == "full-text" ? ShieldTheme.success : ShieldTheme.accentColor(scheme))
                                .frame(minHeight: 44)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(ShieldTheme.s3)
                        .shieldSettingsCard()
                    }
                }
            }
        }
    }

    private var currentOCRPageText: String? {
        if let pages = vm.doc.fields.ocrPageTexts, pages.indices.contains(vm.currentPage) {
            let trimmed = pages[vm.currentPage].trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty { return trimmed }
        }
        let fallback = vm.doc.fields.ocrFullText?.trimmingCharacters(in: .whitespacesAndNewlines)
        return (fallback?.isEmpty == false) ? fallback : nil
    }

    private func ocrStatusPill(icon: String, text: String, color: Color) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon).shieldFont(11, weight: .semibold)
            Text(text).shieldFont(12, weight: .semibold)
        }
        .foregroundStyle(color)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(color.opacity(0.14), in: .rect(cornerRadius: ShieldTheme.rXS))
        .accessibilityElement(children: .combine)
    }

    private func ocrFieldRow(_ item: AutoRedactions.DetectedItem) -> some View {
        let isMasked = vm.isProtected(item.textRects)
        let label = item.kind.title(lang: lang)
        let confidenceColor: Color = item.confidence >= 0.85 ? ShieldTheme.success
            : item.confidence >= 0.65 ? ShieldTheme.warning
            : ShieldTheme.danger

        return HStack(spacing: ShieldTheme.s2) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(label)
                        .shieldFont(12, weight: .semibold)
                        .foregroundStyle(ShieldTheme.secondary(scheme))
                    if item.confidence > 0 {
                        Text("\(Int((item.confidence * 100).rounded()))%")
                            .shieldFont(11, weight: .bold)
                            .foregroundStyle(confidenceColor)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 1)
                            .background(confidenceColor.opacity(0.15), in: .rect(cornerRadius: ShieldTheme.rXS))
                    }
                }
                Text(item.value)
                    .shieldFont(14, weight: .semibold, design: .monospaced)
                    .foregroundStyle(isMasked ? ShieldTheme.tertiary(scheme) : ShieldTheme.primary(scheme))
                    .strikethrough(isMasked, color: ShieldTheme.tertiary(scheme))
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.vertical, 2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(label)
            .accessibilityValue(item.confidence > 0 ? "\(item.value), \(Int((item.confidence * 100).rounded()))%" : item.value)

            if !isMasked {
                Button {
                    UIPasteboard.general.string = item.value
                    copiedKey = item.id
                    let copiedID = item.id
                    Task { @MainActor in
                        try? await Task.sleep(for: .milliseconds(1200))
                        if copiedKey == copiedID { copiedKey = nil }
                    }
                } label: {
                    Image(systemName: copiedKey == item.id ? "checkmark" : "doc.on.doc")
                        .shieldFont(14, weight: .medium)
                        .foregroundStyle(copiedKey == item.id ? ShieldTheme.success : ShieldTheme.secondary(scheme))
                        .frame(width: 44, height: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(
                    copiedKey == item.id
                        ? strings.editor("editor_ocr_copied")
                        : strings.editor("editor_ocr_copy_item", label)
                )
            }

            Button {
                isMasked ? vm.unprotect(item.rects, text: item.textRects) : vm.protect(item.rects)
            } label: {
                Image(systemName: isMasked ? "checkmark.circle.fill" : "circle")
                    .shieldFont(22)
                    .foregroundStyle(isMasked ? ShieldTheme.success : ShieldTheme.tertiary(scheme))
                    .frame(width: 44, height: 44)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(strings.editor(isMasked ? "editor_ocr_unmask_action" : "editor_ocr_mask_action")) \(label)")
        }
        .padding(.leading, ShieldTheme.s4)
        .padding(.trailing, ShieldTheme.s1)
        .padding(.vertical, ShieldTheme.s2)
    }

    @ViewBuilder
    private var privateCloudSection: some View {
        if !missingItems.isEmpty {
            switch privateCloudStatus {
            case .featureDisabled, .unavailable:
                EmptyView()
            case .available:
                privateCloudActionCard
            case .approachingLimit:
                VStack(alignment: .leading, spacing: ShieldTheme.s2) {
                    Text(strings.editor("editor_ocr_pcc_approaching_limit"))
                        .shieldFont(12)
                        .foregroundStyle(ShieldTheme.warning)
                    privateCloudActionCard
                    quotaOptionsButton
                }
            case .quotaReached:
                VStack(alignment: .leading, spacing: ShieldTheme.s2) {
                    Text(strings.editor("editor_ocr_pcc_quota_reached"))
                        .shieldFont(12)
                        .foregroundStyle(ShieldTheme.warning)
                    quotaOptionsButton
                }
            }
        }
    }

    private var privateCloudActionCard: some View {
        card {
            VStack(alignment: .leading, spacing: ShieldTheme.s2) {
                ShieldButton(
                    label: strings.editor("editor_ocr_pcc_action"),
                    icon: "cloud.fill",
                    style: .secondary
                ) {
                    showPrivateCloudConsent = true
                }
                .disabled(isRunningOCR)
                Text(strings.editor("editor_ocr_pcc_action_detail"))
                    .shieldFont(12)
                    .foregroundStyle(ShieldTheme.secondary(scheme))
                    .fixedSize(horizontal: false, vertical: true)
                if let privateCloudMessageKey {
                    Text(strings.editor(privateCloudMessageKey))
                        .shieldFont(12, weight: .medium)
                        .foregroundStyle(ShieldTheme.secondary(scheme))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(ShieldTheme.s4)
        }
    }

    @ViewBuilder
    private var quotaOptionsButton: some View {
        if SmartFieldExtractor.hasPrivateCloudQuotaOptions() {
            Button(strings.editor("editor_ocr_pcc_quota_options")) {
                SmartFieldExtractor.showPrivateCloudQuotaOptions()
            }
            .shieldFont(13, weight: .semibold)
            .foregroundStyle(ShieldTheme.accentColor(scheme))
            .frame(minHeight: 44)
        }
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
                styles(current: vm.maskStyle) { style in
                    if vm.hasMasksWithDifferentStyle(than: style) {
                        pendingStyleChange = style
                    } else {
                        vm.maskStyle = style
                    }
                }
            }
            .confirmationDialog(
                pendingStyleChange.map {
                    strings.editor("editor_style_apply_title", $0.label(lang: lang))
                } ?? "",
                isPresented: Binding(
                    get: { pendingStyleChange != nil },
                    set: { if !$0 { pendingStyleChange = nil } }
                ),
                titleVisibility: .visible
            ) {
                if let style = pendingStyleChange {
                    let hasCurrent = vm.hasMasksWithDifferentStyle(than: style, onCurrentPageOnly: true)
                    let hasOthers = vm.hasOtherPageMasksWithDifferentStyle(than: style)
                    if hasOthers {
                        if hasCurrent {
                            Button(strings.editor("editor_style_apply_current_page")) {
                                vm.applyStyleToExistingRedactions(style, allPages: false)
                                pendingStyleChange = nil
                            }
                        }
                        Button(strings.editor("editor_style_apply_all_pages")) {
                            vm.applyStyleToExistingRedactions(style, allPages: true)
                            pendingStyleChange = nil
                        }
                    } else {
                        Button(strings.editor("editor_style_apply_existing")) {
                            vm.applyStyleToExistingRedactions(style, allPages: false)
                            pendingStyleChange = nil
                        }
                    }
                    Button(strings.editor("editor_style_apply_new_only")) {
                        vm.maskStyle = style
                        pendingStyleChange = nil
                    }
                    Button(strings.common("common_cancel"), role: .cancel) {
                        pendingStyleChange = nil
                    }
                }
            } message: {
                Text(strings.editor("editor_style_apply_message"))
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
            DockIconAction(strings.editor("inspector_move_left"), icon: "arrow.left") { vm.nudgeActiveRedaction(dx: -0.01) }
            DockIconAction(strings.editor("inspector_move_right"), icon: "arrow.right") { vm.nudgeActiveRedaction(dx: 0.01) }
            DockIconAction(strings.editor("inspector_move_up"), icon: "arrow.up") { vm.nudgeActiveRedaction(dy: -0.01) }
            DockIconAction(strings.editor("inspector_move_down"), icon: "arrow.down") { vm.nudgeActiveRedaction(dy: 0.01) }
        }
    }

    private var sizeButtons: some View {
        HStack(spacing: ShieldTheme.s2) {
            DockIconAction(strings.editor("inspector_smaller"), icon: "minus") { vm.nudgeActiveRedaction(size: -0.02) }
            DockIconAction(strings.editor("inspector_larger"), icon: "plus") { vm.nudgeActiveRedaction(size: 0.02) }
        }
    }

    // MARK: - OCR helpers (scoped to vm.currentPage — fixes P0-06)

    private func refreshPrivateCloudStatus() {
        privateCloudStatus = SmartFieldExtractor.privateCloudStatus()
    }

    private func cancelCurrentAnalysis() {
        analysisRequestID = UUID()
        analysisTask?.cancel()
        analysisTask = nil
        isRunningOCR = false
    }

    private func runOCR() {
        guard !isRunningOCR else { return }
        let images = loadSourceImages()
        guard !images.isEmpty else {
            ocrError = strings.editor("editor_ocr_error_no_image")
            return
        }
        let targetPage = vm.currentPage
        isRunningOCR = true
        ocrError = nil
        privateCloudMessageKey = nil
        analysisTask?.cancel()
        let requestID = UUID()
        analysisRequestID = requestID

        analysisTask = Task {
            let pageObs = await OCRService.recognizeObservationsByPageAdaptive(in: images)
            let allObs = pageObs.flatMap { $0 }
            let lines = allObs.map(\.text)
            var perPageFields = pageObs.map { OCRService.extractFields(from: $0.map(\.text)) }
            var fields = OCRService.extractFields(from: lines)
            fields.ocrPageEvidence = OCRService.buildPageEvidence(
                observations: pageObs,
                extractedFields: perPageFields
            )
            let detectedType = OCRService.detectDocumentType(from: lines)
            fields.ocrDocumentType = detectedType.rawValue
            let pageTexts = pageObs.map { $0.map(\.text).joined(separator: "\n") }
            fields.ocrPageTexts = pageTexts
            fields.ocrFullText = pageTexts.joined(separator: "\n\n")
            fields.ocrDetectedCountry = detectCountry(from: fields, lines: lines)
            fields.ocrBoundingTexts = pageObs.first?.map(\.text)
            fields.ocrBoundingRects = pageObs.first?.map(\.boundingRect)
            let visibleObservations = pageObs.indices.contains(targetPage) ? pageObs[targetPage] : []

            if SmartFieldExtractor.hasMissingFields(in: fields), SmartFieldExtractor.isAvailable() {
                let enrichment = await SmartFieldExtractor.enrich(
                    fields: fields,
                    observationsByPage: [visibleObservations]
                )
                fields = enrichment.fields
                if !enrichment.suggestions.isEmpty, perPageFields.indices.contains(targetPage) {
                    perPageFields[targetPage] = SmartFieldExtractor.applying(
                        enrichment.suggestions,
                        to: perPageFields[targetPage],
                        observations: visibleObservations
                    )
                    fields.ocrPageEvidence = OCRService.buildPageEvidence(
                        observations: pageObs,
                        extractedFields: perPageFields
                    )
                }
            }

            guard !Task.isCancelled else { return }

            let risk = OCRService.assessRisk(
                fields: fields,
                detectedType: detectedType,
                threshold: OCRService.minimumConfidenceThreshold()
            )
            fields.ocrRiskLevel = risk.level.rawValue
            fields.ocrLowConfidenceFields = risk.lowFields

            await MainActor.run {
                guard self.analysisRequestID == requestID else { return }
                pageObservations = visibleObservations
                isRunningOCR = false
                vm.updateOCRFields(fields)
                onPersist()
            }
        }
    }

    private func runPrivateCloudEnrichment() {
        guard !isRunningOCR,
              (privateCloudStatus == .available || privateCloudStatus == .approachingLimit) else { return }
        let observations = effectiveObservations
        guard !observations.isEmpty else { return }
        let targetPage = vm.currentPage
        let sourceFields = vm.doc.fields
        isRunningOCR = true
        privateCloudMessageKey = nil
        analysisTask?.cancel()
        let requestID = UUID()
        analysisRequestID = requestID

        analysisTask = Task {
            let result = await SmartFieldExtractor.enrich(
                fields: sourceFields,
                observationsByPage: [observations],
                requestedEngine: .privateCloud,
                privateCloudConsentGiven: true
            )
            guard !Task.isCancelled else { return }
            await MainActor.run {
                guard self.analysisRequestID == requestID else { return }
                var updatedFields = result.fields
                if !result.suggestions.isEmpty {
                    let pageFields = SmartFieldExtractor.applying(
                        result.suggestions,
                        to: OCRService.extractFields(from: observations.map(\.text)),
                        observations: observations
                    )
                    let newEvidence = OCRService.buildPageEvidence(
                        observations: Array(repeating: [], count: targetPage) + [observations],
                        extractedFields: Array(repeating: .empty, count: targetPage) + [pageFields]
                    ).suffix(1)
                    var allPageEvidence = updatedFields.ocrPageEvidence ?? []
                    if let firstEvidence = newEvidence.first,
                       let existingIndex = allPageEvidence.firstIndex(where: { $0.pageIndex == firstEvidence.pageIndex }) {
                        allPageEvidence[existingIndex] = firstEvidence
                    } else {
                        allPageEvidence.append(contentsOf: newEvidence)
                    }
                    updatedFields.ocrPageEvidence = allPageEvidence.sorted { $0.pageIndex < $1.pageIndex }
                    vm.updateOCRFields(updatedFields)
                    onPersist()
                }
                switch result.status {
                case .completed:
                    privateCloudMessageKey = result.engine == .privateCloud
                        ? "editor_ocr_pcc_result"
                        : "editor_ocr_pcc_fallback_local"
                case .noVerifiedCandidates:
                    privateCloudMessageKey = "editor_ocr_pcc_no_candidates"
                case .unavailable:
                    privateCloudMessageKey = "editor_ocr_pcc_unavailable"
                case .quotaLimited:
                    privateCloudMessageKey = "editor_ocr_pcc_quota_reached"
                case .failed:
                    privateCloudMessageKey = "editor_ocr_pcc_failed"
                case .cancelled:
                    privateCloudMessageKey = nil
                }
                isRunningOCR = false
                refreshPrivateCloudStatus()
            }
        }
    }

    private func loadSourceImages() -> [UIImage] {
        let rawImages: [UIImage]
        if let pages = vm.doc.pageFileNames, !pages.isEmpty {
            rawImages = pages.compactMap { AppState.loadImage(fileName: $0, isVaulted: vm.doc.isVaulted) }
        } else if let fileName = vm.doc.imageFileName,
                  let image = AppState.loadImage(fileName: fileName, isVaulted: vm.doc.isVaulted) {
            rawImages = [image]
        } else {
            rawImages = []
        }
        guard let adjustment = vm.doc.imageAdjustment else { return rawImages }
        return rawImages.map { ExportEngine.applyImageAdjustment($0, store: adjustment) ?? $0 }
    }

    private func detectCountry(from fields: DocumentFields, lines: [String]) -> String? {
        let nat = fields.nationality.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if nat.count == 3 { return nat }
        let combined = lines.joined(separator: " ").uppercased()
        if combined.contains("ESPAÑA") || combined.contains("DNI") || combined.contains("REINO DE ESP") { return "ESP" }
        let docNum = fields.documentNumber.uppercased()
        if docNum.hasPrefix("X") || docNum.hasPrefix("Y") || docNum.hasPrefix("Z") { return "ESP" }
        if docNum.count == 9, docNum.last?.isLetter == true { return "ESP" }
        return nil
    }

    private func detectedTypeLabel(_ raw: String) -> String {
        switch raw.lowercased() {
        case "dni": return strings.editor("editor_ocr_dni")
        case "passport": return strings.editor("editor_ocr_passport")
        case "drivinglicense": return strings.editor("editor_ocr_driving_license")
        case "residencepermit": return strings.editor("editor_ocr_residence_permit")
        case "healthcard": return strings.editor("editor_ocr_health_card")
        default: return strings.editor("editor_ocr_doc")
        }
    }
}
