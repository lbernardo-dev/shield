import SwiftUI

// MARK: - OCRSheetView

struct OCRSheetView: View {
    let doc: DocumentItem
    let lang: AppLanguage
    let currentPage: Int
    @Binding var currentRedactions: [Redaction]
    @Environment(\.colorScheme) var scheme
    var onMaskField: ([CGRect]) -> Void
    var onUnmaskField: ([CGRect]) -> Void
    var onFieldsUpdated: ((DocumentFields) -> Void)?
    @Binding var isPresented: Bool

    @State private var copiedKey: String? = nil
    @State private var isRunningOCR: Bool = false
    @State private var ocrError: String? = nil
    @State private var ocrFields: DocumentFields? = nil
    @State private var showFullText = false
    @State private var showRawOCR = false
    @State private var pageObservations: [OCRService.TextObservation] = []
    @State private var sourceImagesAvailable = false
    @State private var privateCloudStatus: SmartFieldExtractor.PrivateCloudStatus = .featureDisabled
    @State private var showPrivateCloudConsent = false
    @State private var privateCloudMessageKey: String?
    @State private var analysisTask: Task<Void, Never>?
    @State private var analysisRequestID = UUID()

    private var resolvedFields: DocumentFields {
        ocrFields ?? doc.fields
    }

    private typealias Item = AutoRedactions.DetectedItem

    private var pageEvidence: OCRPageEvidence? {
        resolvedFields.ocrPageEvidence?.first { $0.pageIndex == currentPage }
    }

    private var detectedItems: [Item] {
        pageEvidence.map(AutoRedactions.detectedItems(in:)) ?? []
    }

    /// Only an identity document is expected to carry these; elsewhere nothing is "missing".
    private var missingItems: [OCRSensitiveEntityKind] {
        guard currentPage == 0,
              let type = resolvedFields.ocrDocumentType,
              type != OCRService.DetectedDocumentType.document.rawValue else { return [] }
        let found = Set(detectedItems.map(\.kind))
        return [.documentNumber, .fullName, .dateOfBirth, .expirationDate, .nationality, .address]
            .filter { !found.contains($0) }
    }

    private func isMasked(_ item: Item) -> Bool {
        item.rects.allSatisfy { AutoRedactions.isCovered($0, by: currentRedactions) }
    }

    private var maskedCount: Int { detectedItems.filter(isMasked).count }
    private var detectedCount: Int { detectedItems.count }
    private var hasSourceImage: Bool {
        sourceImagesAvailable
    }
    private var effectiveObservations: [OCRService.TextObservation] {
        if !pageObservations.isEmpty { return pageObservations }
        return (pageEvidence?.observations ?? []).map {
            OCRService.TextObservation(text: $0.text, boundingRect: $0.boundingRect, confidence: $0.confidence)
        }
    }

    private var allFieldsMaskedText: String {
        LanguageManager.shared.editor("editor_ocr_all_fields_masked")
    }

    private func visibleFieldsText(_ count: Int) -> String {
        LanguageManager.shared.editor("editor_ocr_fields_visible_count", count)
    }

    private var maskAllText: String {
        LanguageManager.shared.editor("editor_ocr_mask_all")
    }

    private var unmaskAllText: String {
        LanguageManager.shared.editor("editor_ocr_unmask_all")
    }

    private var detectedFieldsTitle: String {
        LanguageManager.shared.editor("editor_ocr_detected_fields_title")
    }

    private var missingFieldsTitle: String {
        LanguageManager.shared.editor("editor_ocr_missing_fields_title")
    }

    private var noFieldsDetectedText: String {
        LanguageManager.shared.editor("editor_ocr_no_fields_detected")
    }

    private var maskToggleText: String {
        LanguageManager.shared.editor("editor_ocr_mask_action")
    }

    private var unmaskToggleText: String {
        LanguageManager.shared.editor("editor_ocr_unmask_action")
    }

    private func maskedSummaryText(masked: Int, total: Int) -> String {
        LanguageManager.shared.editor("editor_ocr_masked_summary", masked, total)
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider().background(ShieldTheme.line(scheme))
            statusRow
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    summaryBanner
                    localAIPrivacyNote
                    privateCloudSection
                    detectedFieldsSection
                    if !missingItems.isEmpty {
                        missingFieldsSection
                    }
                    extraSections
                }
                .padding(.bottom, 36)
            }
            footer
        }
        .background(ShieldTheme.background(scheme))
        .onAppear {
            refreshPrivateCloudStatus()
            let sourceImages = loadSourceImages()
            sourceImagesAvailable = !sourceImages.isEmpty
            if !sourceImages.isEmpty {
                runOCR()
            }
        }
        .onDisappear {
            analysisRequestID = UUID()
            analysisTask?.cancel()
            analysisTask = nil
            isRunningOCR = false
        }
        .confirmationDialog(
            LanguageManager.shared.editor("editor_ocr_pcc_consent_title"),
            isPresented: $showPrivateCloudConsent,
            titleVisibility: .visible
        ) {
            Button(LanguageManager.shared.editor("editor_ocr_pcc_consent_action")) {
                runPrivateCloudEnrichment()
            }
            Button(LanguageManager.shared.common("common_cancel"), role: .cancel) {}
        } message: {
            Text(LanguageManager.shared.editor("editor_ocr_pcc_consent_body"))
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(LanguageManager.shared.model("model_detected_fields"))
                    .shieldFont(17, weight: .bold)
                    .foregroundColor(ShieldTheme.primary(scheme))
                HStack(spacing: 4) {
                    Image(systemName: "lock.fill")
                        .shieldFont(10, weight: .semibold)
                        .foregroundColor(ShieldTheme.success)
                    Text(LanguageManager.shared.common("common_on_device"))
                        .shieldFont(11, weight: .semibold)
                        .foregroundColor(ShieldTheme.success)
                }
            }
            .accessibilityElement(children: .combine)
            Spacer()
            if hasSourceImage && !isRunningOCR {
                Button { runOCR() } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.clockwise")
                            .shieldFont(11, weight: .semibold)
                        Text(LanguageManager.shared.editor("editor_ocr_reread"))
                            .shieldFont(12, weight: .semibold)
                    }
                    .foregroundColor(ShieldTheme.accentColor(scheme))
                    .padding(.horizontal, 10)
                    .frame(height: 28)
                    .background(ShieldTheme.accentDim(scheme))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(ShieldTheme.accentStroke(scheme), lineWidth: 0.8)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }
            if isRunningOCR {
                HStack(spacing: 6) {
                    ProgressView().scaleEffect(0.75).tint(ShieldTheme.accentColor(scheme))
                    Text(LanguageManager.shared.editor("editor_ocr_analyzing"))
                        .shieldFont(12)
                        .foregroundColor(ShieldTheme.secondary(scheme))
                }
                Button(LanguageManager.shared.common("common_cancel")) {
                    cancelCurrentAnalysis()
                }
                .frame(minHeight: 44)
            }
            Button { isPresented = false } label: {
                Image(systemName: "xmark")
                    .shieldFont(13, weight: .medium)
                    .foregroundColor(ShieldTheme.tertiary(scheme))
                    .frame(width: 28, height: 28)
                    .background(ShieldTheme.rowBackground(scheme))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Rectangle())
            .accessibilityLabel(LanguageManager.shared.common("common_close"))
            .accessibilityIdentifier("editor.ocr.close")
        }
        .padding(.horizontal, ShieldTheme.s5)
        .padding(.top, 18)
        .padding(.bottom, 12)
    }

    private var footer: some View {
        VStack(spacing: 0) {
            Divider().background(ShieldTheme.line(scheme))
            HStack {
                Button {
                    isPresented = false
                } label: {
                    Text(LanguageManager.shared.common("common_done"))
                        .shieldFont(14, weight: .bold)
                        .frame(maxWidth: .infinity)
                        .frame(height: 42)
                        .background(ShieldTheme.accent(scheme))
                        .foregroundColor(ShieldTheme.accentText)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(ScaleButtonStyle())
            }
            .padding(.horizontal, ShieldTheme.s5)
            .padding(.vertical, 12)
            .background(ShieldTheme.background(scheme))
        }
    }

    // MARK: - Status row (doc type / country / MRZ / risk)

    @ViewBuilder
    private var statusRow: some View {
        if !isRunningOCR {
            VStack(spacing: 0) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        if let t = resolvedFields.ocrDocumentType, !t.isEmpty, t != "(null)" {
                            statusPill(icon: "doc.text.viewfinder",
                                       text: detectedTypeLabel(t),
                                       color: ShieldTheme.accent)
                        }
                        if let c = resolvedFields.ocrDetectedCountry, !c.isEmpty, c != "(null)" {
                            statusPill(icon: "globe", text: c, color: ShieldTheme.secondary(scheme))
                        }
                        if let mrzValid = resolvedFields.ocrMRZValid {
                            statusPill(
                                icon: mrzValid ? "checkmark.seal.fill" : "exclamationmark.triangle.fill",
                                text: mrzValid ? "MRZ ✓" : "MRZ ✗",
                                color: mrzValid ? ShieldTheme.success : ShieldTheme.warning
                            )
                        }
                        if let level = resolvedFields.ocrRiskLevel, level != "low" {
                            statusPill(icon: "exclamationmark.triangle.fill",
                                       text: "OCR \(level.uppercased())",
                                       color: ShieldTheme.warning)
                        }
                        if let err = ocrError {
                            statusPill(icon: "xmark.circle.fill", text: err, color: ShieldTheme.danger)
                        }
                    }
                    .padding(.horizontal, ShieldTheme.s5)
                    .padding(.vertical, 8)
                }
                Divider().background(ShieldTheme.line(scheme))
            }
        }
    }

    private func statusPill(icon: String, text: String, color: Color) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon).shieldFont(10, weight: .semibold)
            Text(text).shieldFont(11, weight: .semibold)
        }
        .foregroundColor(color)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(color.opacity(0.12))
        .clipShape(Capsule())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(text)
    }

    // MARK: - Summary banner

    private var summaryBanner: some View {
        let total = detectedCount
        let masked = maskedCount
        let allMasked = total > 0 && masked >= total
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(maskedSummaryText(masked: masked, total: total))
                    .shieldFont(13, weight: .bold)
                    .foregroundColor(allMasked ? ShieldTheme.success : ShieldTheme.primary(scheme))
                Text(allMasked
                     ? allFieldsMaskedText
                     : visibleFieldsText(total - masked))
                    .shieldFont(11)
                    .foregroundColor(ShieldTheme.secondary(scheme))
            }
            Spacer()
            if total > 0 {
                Button {
                    if allMasked {
                        unmaskAll()
                    } else {
                        maskAll()
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: allMasked ? "eye" : "eye.slash")
                            .shieldFont(11, weight: .bold)
                        Text(allMasked ? unmaskAllText : maskAllText)
                            .shieldFont(12, weight: .bold)
                    }
                    .foregroundColor(allMasked ? ShieldTheme.secondary(scheme) : ShieldTheme.accentInk)
                    .padding(.horizontal, 12)
                    .frame(height: 32)
                    .background(allMasked ? ShieldTheme.rowBackground(scheme) : ShieldTheme.accentDim(scheme))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(allMasked ? ShieldTheme.line(scheme) : ShieldTheme.accentStroke(scheme), lineWidth: 0.8)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
        }
        .padding(.horizontal, ShieldTheme.s5)
        .padding(.vertical, 12)
        .background(ShieldTheme.cardBackground(scheme))
    }

    private var localAIPrivacyNote: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "lock.fill")
                .shieldFont(11, weight: .semibold)
                .foregroundColor(ShieldTheme.success)
                .padding(.top, 2)
            Text(LanguageManager.shared.editor("editor_ocr_local_ai_privacy_note"))
                .shieldFont(11)
                .foregroundColor(ShieldTheme.secondary(scheme))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, ShieldTheme.s5)
        .padding(.vertical, 9)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var privateCloudSection: some View {
        if missingItems.isEmpty {
            EmptyView()
        } else {
            switch privateCloudStatus {
            case .featureDisabled, .unavailable:
                EmptyView()
            case .available:
                privateCloudAction
            case .approachingLimit:
                VStack(alignment: .leading, spacing: 6) {
                    Text(LanguageManager.shared.editor("editor_ocr_pcc_approaching_limit"))
                        .shieldFont(11)
                        .foregroundColor(ShieldTheme.warning)
                    privateCloudAction
                    quotaOptionsButton
                }
                .padding(.horizontal, ShieldTheme.s5)
            case .quotaReached:
                VStack(alignment: .leading, spacing: 6) {
                    Text(LanguageManager.shared.editor("editor_ocr_pcc_quota_reached"))
                        .shieldFont(11)
                        .foregroundColor(ShieldTheme.warning)
                    quotaOptionsButton
                }
                .padding(.horizontal, ShieldTheme.s5)
            }
        }
    }

    private var privateCloudAction: some View {
        VStack(alignment: .leading, spacing: 6) {
            Button {
                showPrivateCloudConsent = true
            } label: {
                Label(
                    LanguageManager.shared.editor("editor_ocr_pcc_action"),
                    systemImage: "cloud.fill"
                )
                .shieldFont(12, weight: .semibold)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
            }
            .disabled(isRunningOCR)
            .accessibilityHint(LanguageManager.shared.editor("editor_ocr_pcc_consent_body"))
            Text(LanguageManager.shared.editor("editor_ocr_pcc_action_detail"))
                .shieldFont(10)
                .foregroundColor(ShieldTheme.secondary(scheme))
                .fixedSize(horizontal: false, vertical: true)
            if let privateCloudMessageKey {
                Text(LanguageManager.shared.editor(privateCloudMessageKey))
                    .shieldFont(10, weight: .medium)
                    .foregroundColor(ShieldTheme.secondary(scheme))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, ShieldTheme.s5)
    }

    @ViewBuilder
    private var quotaOptionsButton: some View {
        if SmartFieldExtractor.hasPrivateCloudQuotaOptions() {
            Button(LanguageManager.shared.editor("editor_ocr_pcc_quota_options")) {
                SmartFieldExtractor.showPrivateCloudQuotaOptions()
            }
            .font(.system(size: 11, weight: .semibold))
            .frame(minHeight: 44)
        }
    }

    private func refreshPrivateCloudStatus() {
        privateCloudStatus = SmartFieldExtractor.privateCloudStatus()
    }

    // MARK: - Detected fields section

    private var detectedFieldsSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            sectionHeader(
                title: detectedFieldsTitle,
                count: detectedCount,
                color: ShieldTheme.success
            )
            if detectedItems.isEmpty && !isRunningOCR {
                VStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .shieldFont(28)
                        .foregroundColor(ShieldTheme.tertiary(scheme))
                    Text(noFieldsDetectedText)
                        .shieldFont(13)
                        .foregroundColor(ShieldTheme.secondary(scheme))
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
                .padding(.horizontal, ShieldTheme.s5)
            } else {
                VStack(spacing: 6) {
                    ForEach(detectedItems) { item in
                        fieldRow(item: item)
                    }
                }
                .padding(.horizontal, ShieldTheme.s5)
                .padding(.bottom, 8)
            }
        }
    }

    // MARK: - Missing fields section

    private var missingFieldsSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            sectionHeader(title: missingFieldsTitle, count: missingItems.count, color: ShieldTheme.tertiary(scheme))
            VStack(spacing: 4) {
                ForEach(missingItems, id: \.self) { kind in
                    HStack(spacing: 10) {
                        Image(systemName: "minus.circle")
                            .shieldFont(12)
                            .foregroundColor(ShieldTheme.tertiary(scheme))
                        Text(kind.title(lang: lang))
                            .shieldFont(12, weight: .medium)
                            .foregroundColor(ShieldTheme.tertiary(scheme))
                        Spacer()
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(ShieldTheme.cardBackground(scheme))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }
            .padding(.horizontal, ShieldTheme.s5)
            .padding(.bottom, 8)
        }
    }

    // MARK: - Extra sections (MRZ / raw text)

    private var extraSections: some View {
        VStack(spacing: 0) {
            // MRZ block
            if let mrz = resolvedFields.mrz {
                VStack(alignment: .leading, spacing: 6) {
                    sectionHeader(title: "MRZ", count: nil, color: ShieldTheme.accent(scheme))
                    Text(mrz)
                        .shieldFont(10, weight: .medium, design: .monospaced)
                        .foregroundColor(ShieldTheme.secondary(scheme))
                        .lineLimit(nil)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(10)
                        .background(ShieldTheme.rowBackground(scheme))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .padding(.horizontal, ShieldTheme.s5)
                }
                .padding(.bottom, 8)
            }

            // Full text (collapsible)
            if let fullText = resolvedFields.ocrFullText,
               !fullText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) { showFullText.toggle() }
                    } label: {
                        HStack {
                            Image(systemName: "doc.text")
                                .shieldFont(11)
                                .foregroundColor(ShieldTheme.tertiary(scheme))
                            Text(LanguageManager.shared.editor("editor_ocr_full_doc"))
                                .shieldFont(12, weight: .semibold)
                                .foregroundColor(ShieldTheme.tertiary(scheme))
                            Spacer()
                            Image(systemName: showFullText ? "chevron.up" : "chevron.down")
                                .shieldFont(11)
                                .foregroundColor(ShieldTheme.tertiary(scheme))
                        }
                        .padding(.horizontal, ShieldTheme.s5)
                        .padding(.vertical, 10)
                    }
                    if showFullText {
                        Text(fullText)
                            .shieldFont(10, design: .monospaced)
                            .foregroundColor(ShieldTheme.secondary(scheme))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(10)
                            .background(ShieldTheme.rowBackground(scheme))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .padding(.horizontal, ShieldTheme.s5)
                            .padding(.bottom, 8)
                    }
                }
            }
        }
    }

    // MARK: - Field row

    @ViewBuilder
    private func fieldRow(item: Item) -> some View {
        let isMasked = isMasked(item)
        let label = item.kind.title(lang: lang)
        let confidence = item.confidence
        let confidenceColor: Color = confidence >= 0.85 ? ShieldTheme.success
                                   : confidence >= 0.65 ? ShieldTheme.warning
                                   : ShieldTheme.danger

        HStack(spacing: 10) {
            // Masked indicator strip
            RoundedRectangle(cornerRadius: 2)
                .fill(isMasked ? ShieldTheme.success : ShieldTheme.line(scheme))
                .frame(width: 3)
                .padding(.vertical, 4)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(label.uppercased())
                        .shieldFont(10, weight: .semibold)
                        .foregroundColor(ShieldTheme.tertiary(scheme))
                        .tracking(0.4)
                    if confidence > 0 {
                        Capsule()
                            .fill(confidenceColor.opacity(0.18))
                            .frame(height: 14)
                            .overlay(
                                Text("\(Int((confidence * 100).rounded()))%")
                                    .shieldFont(9, weight: .bold)
                                    .foregroundColor(confidenceColor)
                            )
                            .frame(width: 34)
                    }
                }
                Text(item.value)
                    .shieldFont(13, weight: .semibold, design: .monospaced)
                    .foregroundColor(isMasked ? ShieldTheme.tertiary(scheme) : ShieldTheme.primary(scheme))
                    .lineLimit(2)
                    .strikethrough(isMasked, color: ShieldTheme.tertiary(scheme))
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(label)
            .accessibilityValue(
                confidence > 0
                    ? "\(item.value), \(Int((confidence * 100).rounded()))%"
                    : item.value
            )

            Spacer(minLength: 4)

            // Copy button
            if !isMasked {
                Button {
                    UIPasteboard.general.string = item.value
                    copiedKey = item.id
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { copiedKey = nil }
                } label: {
                    Image(systemName: copiedKey == item.id ? "checkmark" : "doc.on.doc")
                        .shieldFont(12, weight: .medium)
                        .foregroundColor(copiedKey == item.id ? ShieldTheme.success : ShieldTheme.tertiary(scheme))
                        .frame(width: 30, height: 30)
                        .background(ShieldTheme.cardBackground(scheme))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
                .accessibilityLabel(
                    copiedKey == item.id
                        ? LanguageManager.shared.editor("editor_ocr_copied")
                        : LanguageManager.shared.editor("editor_ocr_copy_item", label)
                )
            }

            // Mask / Unmask button
            Button {
                toggleMask(item: item)
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: isMasked ? "eye" : "eye.slash")
                        .shieldFont(11, weight: .bold)
                    Text(isMasked ? unmaskToggleText : maskToggleText)
                        .shieldFont(12, weight: .bold)
                }
                .foregroundColor(isMasked ? ShieldTheme.success : ShieldTheme.accentColor(scheme))
                .padding(.horizontal, 10)
                .frame(height: 30)
                .background(isMasked ? ShieldTheme.success.opacity(0.15) : ShieldTheme.accentDim(scheme))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(isMasked ? ShieldTheme.success.opacity(0.25) : ShieldTheme.accentStroke(scheme), lineWidth: 0.8)
                )
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
            .accessibilityLabel("\(isMasked ? unmaskToggleText : maskToggleText) \(label)")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(isMasked ? ShieldTheme.success.opacity(0.06) : ShieldTheme.rowBackground(scheme))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isMasked ? ShieldTheme.success.opacity(0.3) : ShieldTheme.line(scheme), lineWidth: 0.8)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .animation(.easeInOut(duration: 0.2), value: isMasked)
    }

    private func sectionHeader(title: String, count: Int?, color: Color) -> some View {
        HStack(spacing: 6) {
            Text(title.uppercased())
                .shieldFont(10, weight: .bold)
                .foregroundColor(ShieldTheme.tertiary(scheme))
                .tracking(0.6)
            if let count {
                Text("\(count)")
                    .shieldFont(10, weight: .bold)
                    .foregroundColor(color)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1)
                    .background(color.opacity(0.15))
                    .clipShape(Capsule())
            }
            Spacer()
        }
        .padding(.horizontal, ShieldTheme.s5)
        .padding(.top, 14)
        .padding(.bottom, 8)
        .accessibilityElement(children: .combine)
    }

    // MARK: - Mask / Unmask logic

    private func toggleMask(item: Item) {
        isMasked(item) ? onUnmaskField(item.rects) : onMaskField(item.rects)
    }

    private func maskAll() { onMaskField(detectedItems.flatMap(\.rects)) }

    private func unmaskAll() { onUnmaskField(detectedItems.flatMap(\.rects)) }

    // MARK: - OCR logic

    private func runOCR() {
        guard !isRunningOCR else { return }
        let images = loadSourceImages()
        guard !images.isEmpty else {
            ocrError = LanguageManager.shared.editor("editor_ocr_error_no_image")
            return
        }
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
            var perPageFields = pageObs.map { observations in
                OCRService.extractFields(from: observations.map(\.text))
            }
            var fields = OCRService.extractFields(from: lines)
            fields.ocrPageEvidence = OCRService.buildPageEvidence(
                observations: pageObs,
                extractedFields: perPageFields
            )
            let detectedType = OCRService.detectDocumentType(from: lines)
            fields.ocrDocumentType = detectedType.rawValue
            let pageTexts = pageObs.map { $0.map(\.text).joined(separator: "\n") }
            fields.ocrPageTexts = pageTexts
            let fullText = pageTexts.joined(separator: "\n\n")
            fields.ocrFullText = fullText
            fields.ocrDetectedCountry = detectCountry(from: fields, lines: lines)
            fields.ocrBoundingTexts = pageObs.first?.map(\.text)
            fields.ocrBoundingRects = pageObs.first?.map(\.boundingRect)
            let visibleObservations = pageObs.indices.contains(currentPage) ? pageObs[currentPage] : []

            // Only let local generation complete fields when the returned phrase
            // is present in the OCR source of the page being edited.
            if SmartFieldExtractor.hasMissingFields(in: fields), SmartFieldExtractor.isAvailable() {
                let enrichment = await SmartFieldExtractor.enrich(
                    fields: fields,
                    observationsByPage: [visibleObservations]
                )
                fields = enrichment.fields
                if !enrichment.suggestions.isEmpty, perPageFields.indices.contains(currentPage) {
                    perPageFields[currentPage] = SmartFieldExtractor.applying(
                        enrichment.suggestions,
                        to: perPageFields[currentPage],
                        observations: visibleObservations
                    )
                    fields.ocrPageEvidence = OCRService.buildPageEvidence(
                        observations: pageObs,
                        extractedFields: perPageFields
                    )
                }
            }

            guard !Task.isCancelled else { return }

            let risk = OCRService.assessRisk(fields: fields, detectedType: detectedType,
                                             threshold: OCRService.minimumConfidenceThreshold())
            fields.ocrRiskLevel = risk.level.rawValue
            fields.ocrLowConfidenceFields = risk.lowFields

            await MainActor.run {
                guard self.analysisRequestID == requestID else { return }
                ocrFields = fields
                pageObservations = visibleObservations
                isRunningOCR = false
                onFieldsUpdated?(fields)
            }
        }
    }

    private func cancelCurrentAnalysis() {
        analysisRequestID = UUID()
        analysisTask?.cancel()
        analysisTask = nil
        isRunningOCR = false
    }

    private func runPrivateCloudEnrichment() {
        guard !isRunningOCR,
              (privateCloudStatus == .available || privateCloudStatus == .approachingLimit) else { return }
        let observations = effectiveObservations
        guard !observations.isEmpty else { return }
        let sourceFields = resolvedFields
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
                    let pageEvidence = OCRService.buildPageEvidence(
                        observations: Array(repeating: [], count: currentPage) + [observations],
                        extractedFields: Array(repeating: .empty, count: currentPage) + [pageFields]
                    ).suffix(1)
                    var allPageEvidence = updatedFields.ocrPageEvidence ?? []
                    if let firstPageEvidence = pageEvidence.first,
                       let existingIndex = allPageEvidence.firstIndex(where: { $0.pageIndex == firstPageEvidence.pageIndex }) {
                        allPageEvidence[existingIndex] = firstPageEvidence
                    } else {
                        allPageEvidence.append(contentsOf: pageEvidence)
                    }
                    updatedFields.ocrPageEvidence = allPageEvidence.sorted { $0.pageIndex < $1.pageIndex }
                    ocrFields = updatedFields
                    onFieldsUpdated?(updatedFields)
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
        if let pages = doc.pageFileNames, !pages.isEmpty {
            rawImages = pages.compactMap { AppState.loadImage(fileName: $0, isVaulted: doc.isVaulted) }
        } else if let fileName = doc.imageFileName,
                  let image = AppState.loadImage(fileName: fileName, isVaulted: doc.isVaulted) {
            rawImages = [image]
        } else {
            rawImages = []
        }
        guard let adjustment = doc.imageAdjustment else { return rawImages }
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
        case "dni": return LanguageManager.shared.editor("editor_ocr_dni")
        case "passport": return LanguageManager.shared.editor("editor_ocr_passport")
        case "drivinglicense": return LanguageManager.shared.editor("editor_ocr_driving_license")
        case "residencepermit": return LanguageManager.shared.editor("editor_ocr_residence_permit")
        case "healthcard": return LanguageManager.shared.editor("editor_ocr_health_card")
        default: return LanguageManager.shared.editor("editor_ocr_doc")
        }
    }
}
