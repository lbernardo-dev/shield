import SwiftUI

// MARK: - ExportSheetView

struct ExportSheetView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var pm = PremiumManager.shared
    @Environment(\.colorScheme) var scheme

    let doc: DocumentItem
    let redactions: [Redaction]
    let pageRedactions: [Int: [Redaction]]
    let watermark: Watermark?
    let lang: AppLanguage
    let currentPage: Int
    let currentImageFileName: String?
    var preferredOutputFormat: ProtectionProfileOutputFormat? = nil
    @Binding var isPresented: Bool
    var onDone: () -> Void
    /// Receives the page to open, or nil to continue the pending review.
    var onReview: (Int?) -> Void
    /// Optional 1-tap action to cover all remaining detected fields across exported pages.
    var onProtectRemaining: (([Int: [CGRect]]) -> Void)? = nil

    enum ExportFormat: Hashable { case pdf, image }
    enum ExportQuality: String, CaseIterable { case high, medium, low }

    @State private var format: ExportFormat = .pdf
    @State private var quality: ExportQuality = .high
    @State private var isExporting: Bool = false
    @State private var isExported: Bool = false
    @State private var exportedURL: URL? = nil
    @State private var exportedImage: UIImage? = nil
    @State private var verificationReport: ExportVerificationReport? = nil
    @State private var showShareSheet: Bool = false
    @State private var showPaywall: Bool = false
    @State private var shareItem: Any? = nil
    @State private var hasLoadedDefaults = false
    @State private var exportErrorMessage: String? = nil
    @State private var acknowledgeHighRiskExport = false
    @State private var acknowledgedVisibility: ExportVisibilityAudit? = nil
    @State private var showVerificationDetails = false
    @State private var showProFeaturesPrompt = false
    @State private var exportWithoutProFeatures = false
    @State private var paywallTrigger: PaywallTrigger = .featureLocked
    /// Only for the register of delivered copies; the mark on the copy is edited in the editor.
    @State private var recipient = ""

    private var hasProWatermark: Bool {
        guard !pm.accessState.isReadOnly else { return false }
        return !pm.isPro && watermark != nil
    }

    private var hasProStyles: Bool {
        guard !pm.accessState.isReadOnly else { return false }
        guard !pm.isPro else { return false }
        let marks = format == .pdf ? pageRedactions.values.flatMap { $0 } : redactions
        return marks.contains(where: { $0.style.isPremium })
    }

    private var hasProFeatures: Bool {
        hasProWatermark || hasProStyles
    }

    var body: some View {
        Group {
            if isExported {
                exportedState
            } else {
                exportForm
            }
        }
        .onAppear {
#if DEBUG
            if ASOScreenshotMode.isEnabled {
                let scene = ASOScreenshotMode.scene
                if scene == "07-exif-gps" || scene == "07" {
                    format = .image
                    showVerificationDetails = true
                } else if scene == "06-export-verification" || scene == "06" || scene == "export" {
                    format = .pdf
                    showVerificationDetails = true
                } else if scene == "exported" {
                    acknowledgedVisibility = visibilityAudit
                    doExport()
                }
            }
#endif
        }
        .onDisappear {
            pm.finishExport()
            cleanupTemporaryExport()
        }
    }

    // MARK: - Export form

    private var exportForm: some View {
        let audit = visibilityAudit
        let mergedPageRedactions = pageRedactions.merging([currentPage: redactions]) { $1 }
        return VStack(spacing: 0) {
            ExportSheetHeader(
                scheme: scheme,
                title: LanguageManager.shared.editor("editor_export_title"),
                onClose: { isPresented = false }
            )

            ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    ExportPreviewCard(
                        scheme: scheme,
                        doc: doc,
                        pages: format == .pdf ? Array(0..<max(doc.pageCount, 1)) : [currentPage],
                        pageRedactions: mergedPageRedactions,
                        watermark: watermark
                    )

                    if !doc.batchReviewPendingPageIndices.isEmpty {
                        batchReviewRequiredPanel
                    }

                    if audit.needsConfirmation, doc.batchReviewPendingPageIndices.isEmpty {
                        ExportVisibilityCard(
                            scheme: scheme,
                            audit: audit,
                            language: lang,
                            isAcknowledged: acknowledgedVisibility == audit,
                            onToggle: {
                                acknowledgedVisibility = acknowledgedVisibility == audit ? nil : audit
                                exportErrorMessage = nil
                            },
                            onReviewPage: { onReview($0) },
                            onProtectRemaining: (!audit.visibleRectsByPage.isEmpty && onProtectRemaining != nil) ? {
                                onProtectRemaining?(audit.visibleRectsByPage)
                                acknowledgedVisibility = nil
                                exportErrorMessage = nil
                            } : nil
                        )
                        .id("export.visibility")
                    }

                    if let exportErrorMessage {
                        Text(exportErrorMessage)
                            .shieldFont(14, weight: .semibold)
                            .foregroundStyle(ShieldTheme.danger)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .accessibilityIdentifier("export.error")
                            .id("export.error")
                    }

                    recipientField

                    VStack(spacing: 0) {
                        ExportOptionRow(
                            scheme: scheme,
                            title: LanguageManager.shared.editor("editor_export_format"),
                            options: [ExportFormat.pdf, .image].map {
                                ($0, exportFormatLabels[$0] ?? "", "export.format.\($0 == .pdf ? "pdf" : "image")")
                            },
                            selected: format,
                            onSelect: { format = $0 }
                        )
                        Divider().overlay(ShieldTheme.line(scheme)).padding(.leading, ShieldTheme.s4)
                        ExportOptionRow(
                            scheme: scheme,
                            title: LanguageManager.shared.editor("editor_export_quality"),
                            options: ExportQuality.allCases.map {
                                ($0, exportQualityLabels[$0] ?? "", "export.quality.\($0.rawValue)")
                            },
                            selected: quality,
                            onSelect: { quality = $0 }
                        )
                    }
                    .padding(.vertical, ShieldTheme.s1)
                    .exportCard(scheme)

                    verificationPreflightPanel
                        .id("export.verification")

                    if shouldWarnForHighRiskExport {
                        ExportRiskAcknowledgementCard(
                            scheme: scheme,
                            warningText: LanguageManager.shared.editor("editor_ocr_risk_warning"),
                            acknowledgeText: LanguageManager.shared.editor("editor_ocr_risk_acknowledge"),
                            isAcknowledged: acknowledgeHighRiskExport,
                            onToggle: { acknowledgeHighRiskExport.toggle() }
                        )
                    }

                }
                .frame(maxWidth: 640)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, ShieldTheme.s4)
                .padding(.bottom, ShieldTheme.s4)
            }
            .accessibilityIdentifier("export.form.scroll")
            .onChange(of: exportErrorMessage) { _, message in
                guard message != nil else { return }
                withAnimation { proxy.scrollTo("export.error", anchor: .center) }
            }
            .onAppear {
#if DEBUG
                let verificationScenes = ["06-export-verification", "06", "07-exif-gps"]
                guard ASOScreenshotMode.isEnabled,
                      verificationScenes.contains(ASOScreenshotMode.scene) else { return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                    proxy.scrollTo("export.verification", anchor: .top)
                }
#endif
            }
            }

            ExportSheetFooterButton(
                isExporting: isExporting,
                buttonTitle: doc.batchReviewPendingPageIndices.isEmpty
                    ? exportActionTitle
                    : LanguageManager.shared.editor("editor_batch_review_open_pending"),
                isFinal: doc.batchReviewPendingPageIndices.isEmpty,
                onTap: { doc.batchReviewPendingPageIndices.isEmpty ? doExport() : onReview(nil) }
            )
        }
        .sheet(isPresented: $showShareSheet) {
            if let item = shareItem {
                ShareSheetView(items: [item])
            }
        }
        .onChange(of: format) { _, _ in exportWithoutProFeatures = false }
        .sheet(isPresented: $showPaywall, onDismiss: { exportWithoutProFeatures = false }) {
            PaywallView(isPresented: $showPaywall, trigger: paywallTrigger)
                .environmentObject(appState)
        }
        .confirmationDialog(
            LanguageManager.shared.editor("editor_pro_export_title"),
            isPresented: $showProFeaturesPrompt,
            titleVisibility: .visible
        ) {
            Button(LanguageManager.shared.editor("editor_pro_export_unlock")) {
                paywallTrigger = hasProWatermark ? .featureLocked : .styleLocked
                showPaywall = true
            }
            Button(LanguageManager.shared.editor("editor_pro_export_standard")) {
                exportWithoutProFeatures = true
                doExport()
            }
            .accessibilityIdentifier("export.pro.standard")
            Button(LanguageManager.shared.common("common_cancel"), role: .cancel) {}
        } message: {
            Text(LanguageManager.shared.editor("editor_pro_export_message"))
        }
        .onAppear {
            applyExportDefaultsIfNeeded()
        }
    }

    // MARK: - Exported state

    private var exportedState: some View {
        ExportCompletionView(
            scheme: scheme,
            summaryText: exportSummaryText,
            verificationReport: verificationReport,
            onDone: onDone,
            onExportAnother: {
                cleanupTemporaryExport()
                isExported = false
                exportWithoutProFeatures = false
            },
            onReview: { onReview(verificationReport?.unviewedPages.first) },
            onShare: {
                shareItem = exportedURL ?? exportedImage
                showShareSheet = true
            }
        )
        .sheet(isPresented: $showShareSheet) {
            if let item = shareItem {
                ShareSheetView(items: [item])
            }
        }
    }

    // MARK: - Verifiable preflight

    private var verificationPreflightPanel: some View {
        ExportVerificationPreflightPanel(
            scheme: scheme,
            totalRedactionCount: totalRedactionCount,
            visualObfuscationCount: visualObfuscationCount,
            isPDF: format == .pdf,
            language: lang,
            isExpanded: $showVerificationDetails
        )
    }

    private var recipientField: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(LanguageManager.shared.editor("editor_mark_who"))
                .shieldFont(15)
                .foregroundStyle(ShieldTheme.primary(scheme))
            TextField(LanguageManager.shared.editor("editor_mark_recipient_field"), text: $recipient)
                .shieldFont(16)
                .textContentType(.organizationName)
                .submitLabel(.done)
                .frame(minHeight: 44)
                .accessibilityLabel(LanguageManager.shared.editor("editor_mark_who"))
                .accessibilityIdentifier("export.recipient")
            Text(LanguageManager.shared.vault("copies_export_note"))
                .shieldFont(13)
                .foregroundStyle(ShieldTheme.secondary(scheme))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(ShieldTheme.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .exportCard(scheme)
    }

    private func registerDelivery(redactionsByPage: [Int: [Redaction]], watermark: Watermark?) {
        let pages = format == .pdf ? Array(0..<max(doc.pageCount, 1)) : [currentPage]
        let who = recipient.trimmingCharacters(in: .whitespacesAndNewlines)
        let visible = Set(ExportSensitiveElementCounter.visible(
            in: doc, redactionsByPage: redactionsByPage, pages: Set(pages)).map(\.kind))
        let copy = DeliveredCopy(
            documentID: doc.id, title: doc.title,
            recipient: who.isEmpty ? nil : who,
            purpose: watermark?.purpose.flatMap { $0.isEmpty ? nil : $0 },
            format: format == .pdf ? .pdf : .image, pages: pages.count,
            maskCount: pages.reduce(0) { $0 + (redactionsByPage[$1]?.count ?? 0) },
            visibleKindValues: OCRSensitiveEntityKind.allCases.filter(visible.contains).map(\.rawValue),
            fromVault: doc.isVaulted)
        if !DeliveredCopyStore.shared.add(copy) {
            appState.notice = LanguageManager.shared.vault("copies_not_saved")
        }
    }

    private var batchReviewRequiredPanel: some View {
        VStack(alignment: .leading, spacing: ShieldTheme.s3) {
            Label(
                LanguageManager.shared.editor("editor_batch_review_title"),
                systemImage: "eye.fill"
            )
            .shieldFont(16, weight: .semibold)
            .foregroundStyle(ShieldTheme.warning)

            Text(LanguageManager.shared.editor(
                "editor_batch_review_export_message",
                doc.batchReviewPendingPageIndices.count
            ))
            .shieldFont(15)
            .foregroundStyle(ShieldTheme.secondary(scheme))
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(ShieldTheme.s4)
        .exportCard(scheme, border: ShieldTheme.warning)
        .accessibilityIdentifier("export.batchReview.required")
    }

    private var totalRedactionCount: Int {
        format == .pdf
            ? pageRedactions.values.reduce(0) { $0 + $1.count }
            : redactions.count
    }

    private var visualObfuscationCount: Int {
        let marks = format == .pdf ? pageRedactions.values.flatMap { $0 } : redactions
        return marks.count(where: { $0.style.isVisualObfuscation })
    }

    // MARK: - Helpers

    private var exportFormatLabels: [ExportFormat: String] {
        [
            .pdf: LanguageManager.shared.editor("editor_export_pdf"),
            .image: LanguageManager.shared.editor("editor_export_image")
        ]
    }

    private var exportQualityLabels: [ExportQuality: String] {
        [
            .high: LanguageManager.shared.model("model_quality_high"),
            .medium: LanguageManager.shared.model("model_quality_medium"),
            .low: LanguageManager.shared.model("model_quality_low")
        ]
    }

    private var exportActionTitle: String {
        format == .pdf
            ? LanguageManager.shared.model("model_export_pdf")
            : LanguageManager.shared.model("model_export_image")
    }

    private var redactionsCountLabel: String {
        let n = format == .pdf
            ? pageRedactions.values.reduce(0) { $0 + $1.count }
            : redactions.count
        return LanguageManager.shared.t("editor_export_count_label", table: "Editor", args: n)
    }

    private var watermarkApplied: Bool {
        watermark != nil
    }

    private var exportSummaryText: String {
        let verificationNote: String
        if verificationReport?.isVerified == true {
            verificationNote = verificationReport?.format == .image
                ? LanguageManager.shared.editor("editor_export_verified_image_note")
                : LanguageManager.shared.editor("editor_export_verified_pdf_note")
        } else {
            verificationNote = LanguageManager.shared.editor("editor_export_flattened_image_note")
        }
        let watermarkNote = watermarkApplied
            ? " · \(LanguageManager.shared.editor("editor_wm_applied_note"))"
            : ""
        return "\(verificationNote) · \(redactionsCountLabel)\(watermarkNote)"
    }

    private var shouldWarnForHighRiskExport: Bool {
        guard doc.fields.ocrRiskLevel == "high" else { return false }
        return UserDefaults.standard.object(forKey: "shield.ocr.warnLowConfidence") == nil
            ? true
            : UserDefaults.standard.bool(forKey: "shield.ocr.warnLowConfidence")
    }

    // MARK: - Real export

    private func doExport() {
        cleanupTemporaryExport()
        exportErrorMessage = nil
        guard doc.batchReviewPendingPageIndices.isEmpty else {
            exportErrorMessage = LanguageManager.shared.editor("editor_batch_review_export_message", doc.batchReviewPendingPageIndices.count)
            AppState.trackEvent("export_blocked_review_pending")
            return
        }
        if shouldWarnForHighRiskExport && !acknowledgeHighRiskExport {
            exportErrorMessage = LanguageManager.shared.editor("editor_export_risk_acknowledge_error")
            AppState.trackEvent("export_blocked_risk", properties: ["risk": "high"])
            return
        }

        guard !visibilityAudit.needsConfirmation || acknowledgedVisibility == visibilityAudit else {
            exportErrorMessage = LanguageManager.shared.editor("editor_export_visible_required")
            AppState.trackEvent("export_blocked_visibility")
            return
        }

        if hasProFeatures && !exportWithoutProFeatures {
            paywallTrigger = hasProWatermark ? .featureLocked : .styleLocked
            showProFeaturesPrompt = true
            return
        }

        let effectiveWatermark = exportWithoutProFeatures ? nil : watermark
        let effectiveRedactions = exportWithoutProFeatures ? sanitizeRedactionsToStandard(redactions) : redactions
        let effectivePageRedactions = exportWithoutProFeatures
            ? pageRedactions.mapValues { sanitizeRedactionsToStandard($0) }
            : pageRedactions

        let formatName = format == .pdf ? "pdf" : "image"
        let pageCount = String(max(doc.pageCount, 1))
        let totalMarks = format == .pdf
            ? effectivePageRedactions.values.reduce(0) { $0 + $1.count }
            : effectiveRedactions.count
        let redactionCount = String(totalMarks)
        AppState.trackEvent("export_attempted", properties: [
            "format": formatName,
            "pages": pageCount,
            "redactions": redactionCount
        ])
        withAnimation { isExporting = true }

        Task {
            let scale: CGFloat = quality == .high ? 3 : (quality == .medium ? 2 : 1)

            if format == .pdf {
                do {
                    let artifact = try await ExportEngine.exportAsPDF(
                        doc: doc,
                        pageRedactions: effectivePageRedactions,
                        watermark: effectiveWatermark,
                        scale: scale,
                        remainingDetectedSensitiveElements: visibilityAudit.visibleFields,
                        unviewedPages: visibilityAudit.unviewedPages
                    )
                    await MainActor.run {
                        isExporting = false
                        verificationReport = artifact.report
                        exportedURL = artifact.url
                        isExported = true
                        if totalMarks > 0 || effectiveWatermark != nil {
                            pm.recordProtectedExportCompleted(documentID: doc.id)
                        }
                        registerDelivery(redactionsByPage: effectivePageRedactions, watermark: effectiveWatermark)
                        AppState.trackEvent("export_success", properties: ["format": "pdf", "pages": pageCount])
                        trackSuccessfulExport(isPremium: pm.isPro)
                    }
                } catch {
                    await MainActor.run {
                        isExporting = false
                        exportWithoutProFeatures = false
                        exportErrorMessage = LanguageManager.shared.editor("editor_export_secure_export_failed")
                        AppState.trackEvent("export_failed", properties: ["format": "pdf"])
                        ReviewFeedbackCoordinator.shared.track(.operationFailed(feature: .secureExport))
                    }
                }
            } else {
                do {
                    let artifact = try await ExportEngine.exportAsImage(
                        doc: doc,
                        imageFileName: currentImageFileName,
                        redactions: effectiveRedactions,
                        watermark: effectiveWatermark,
                        scale: scale,
                        remainingDetectedSensitiveElements: visibilityAudit.visibleFields,
                        unviewedPages: visibilityAudit.unviewedPages
                    )
                    await MainActor.run {
                        isExporting = false
                        verificationReport = artifact.report
                        exportedURL = artifact.url
                        exportedImage = UIImage(contentsOfFile: artifact.url.path)
                        isExported = true
                        if totalMarks > 0 || effectiveWatermark != nil {
                            pm.recordProtectedExportCompleted(documentID: doc.id)
                        }
                        registerDelivery(
                            redactionsByPage: [currentPage: effectiveRedactions], watermark: effectiveWatermark)
                        AppState.trackEvent("export_success", properties: ["format": "image", "pages": pageCount])
                        trackSuccessfulExport(isPremium: pm.isPro)
                    }
                } catch {
                    await MainActor.run {
                        isExporting = false
                        exportWithoutProFeatures = false
                        exportErrorMessage = LanguageManager.shared.editor("editor_export_error_image_retry")
                        AppState.trackEvent("export_failed", properties: ["format": "image"])
                        ReviewFeedbackCoordinator.shared.track(.operationFailed(feature: .secureExport))
                    }
                }
            }
        }
    }

    private func sanitizeRedactionsToStandard(_ list: [Redaction]) -> [Redaction] {
        list.map { r in
            var copy = r
            if copy.style.isPremium {
                copy.style = .block
            }
            return copy
        }
    }

    private func trackSuccessfulExport(isPremium: Bool) {
        ReviewFeedbackCoordinator.shared.track(.meaningfulResultDelivered(feature: .secureExport))
        let usesPremiumStyle = isPremium
            && (redactions.contains(where: { $0.style.isPremium })
                || pageRedactions.values.flatMap { $0 }.contains(where: { $0.style.isPremium }))
        if usesPremiumStyle {
            ReviewFeedbackCoordinator.shared.track(.premiumResultDelivered(feature: .premiumMaskStyle))
        }
        ReviewFeedbackCoordinator.shared.markNaturalPause()
    }

    private func applyExportDefaultsIfNeeded() {
        guard !hasLoadedDefaults else { return }
        hasLoadedDefaults = true
        recipient = watermark?.recipient ?? ""

        let defaults = UserDefaults.standard
        let savedFormat = defaults.integer(forKey: "shield.exportFormat")
        let savedQuality = defaults.integer(forKey: "shield.exportQuality")

        switch preferredOutputFormat {
        case .pdf: format = .pdf
        case .image: format = .image
        case nil: format = savedFormat == 1 ? .image : .pdf
        }
        switch savedQuality {
        case 1: quality = .medium
        case 2: quality = .low
        default: quality = .high
        }
    }

    private func cleanupTemporaryExport() {
        if let exportedURL {
            try? FileManager.default.removeItem(at: exportedURL)
            self.exportedURL = nil
        }
    }

    private var visibilityAudit: ExportVisibilityAudit {
        format == .pdf
            ? ExportVisibilityAudit(
                document: doc,
                redactionsByPage: pageRedactions,
                pages: Array(0..<max(doc.pageCount, 1))
            )
            : ExportVisibilityAudit(
                document: doc,
                redactionsByPage: [currentPage: redactions],
                pages: [currentPage]
            )
    }
}
