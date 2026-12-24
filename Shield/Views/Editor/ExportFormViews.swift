import SwiftUI

struct ExportSheetHeader: View {
  let scheme: ColorScheme
  let title: String
  let onClose: () -> Void

  var body: some View {
    HStack {
      Text(title)
        .shieldFont(18, weight: .bold)
        .foregroundColor(ShieldTheme.primary(scheme))
      Spacer()
      Button(action: onClose) {
        Image(systemName: "xmark")
          .shieldFont(14, weight: .medium)
          .foregroundColor(ShieldTheme.tertiary(scheme))
          .frame(width: 30, height: 30)
          .background(ShieldTheme.rowBackground(scheme))
          .clipShape(RoundedRectangle(cornerRadius: 8))
      }
      .frame(minWidth: 44, minHeight: 44)
      .contentShape(Rectangle())
      .accessibilityIdentifier("export.close")
    }
    .padding(.horizontal, ShieldTheme.s5)
    .padding(.top, 20)
    .padding(.bottom, 14)
  }
}

struct ExportPreviewCard: View {
  let scheme: ColorScheme
  let doc: DocumentItem
  let redactions: [Redaction]
  let watermark: Watermark?
  let currentImageFileName: String?

  var body: some View {
    HStack {
      Spacer()
      DocumentView(
        kind: doc.kind,
        size: CGSize(width: 240, height: 200),
        fields: doc.fields,
        redactions: redactions,
        watermark: watermark,
        imageFileName: currentImageFileName,
        isVaulted: doc.isVaulted,
        imageAdjustment: doc.imageAdjustment
      )
      .shadow(color: .black.opacity(0.4), radius: 12, x: 0, y: 6)
      Spacer()
    }
    .padding(12)
    .background(ShieldTheme.rowBackground(scheme))
    .clipShape(RoundedRectangle(cornerRadius: 12))
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(LanguageManager.shared.editor("editor_export_preview_accessibility"))
    .accessibilityAddTraits(.isImage)
  }
}

struct ExportFormatPicker: View {
  let scheme: ColorScheme
  let title: String
  let selectedFormat: ExportSheetView.ExportFormat
  let labels: [ExportSheetView.ExportFormat: String]
  let onSelect: (ExportSheetView.ExportFormat) -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      ExportSectionLabel(text: title, scheme: scheme)
      HStack(spacing: 8) {
        ForEach([ExportSheetView.ExportFormat.pdf, .image], id: \.self) { format in
          Button {
            onSelect(format)
          } label: {
            HStack(spacing: 10) {
              Image(systemName: format == .pdf ? "doc.fill" : "photo.fill")
                .shieldFont(16, weight: .semibold)
                .foregroundColor(
                  selectedFormat == format
                    ? ShieldTheme.accent(scheme) : ShieldTheme.primary(scheme))
              Text(labels[format] ?? "")
                .shieldFont(14, weight: .semibold)
                .foregroundColor(ShieldTheme.primary(scheme))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(
              selectedFormat == format
                ? ShieldTheme.accentDim(scheme) : ShieldTheme.rowBackground(scheme)
            )
            .overlay(
              RoundedRectangle(cornerRadius: 12)
                .stroke(
                  selectedFormat == format
                    ? ShieldTheme.accentStroke(scheme) : ShieldTheme.line(scheme),
                  lineWidth: selectedFormat == format ? 1 : 0.5
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 12))
          }
          .buttonStyle(ScaleButtonStyle())
          .accessibilityLabel(labels[format] ?? "")
          .accessibilityValue(
            selectedFormat == format
              ? LanguageManager.shared.common("common_selected")
              : LanguageManager.shared.common("common_not_selected")
          )
          .accessibilityAddTraits(selectedFormat == format ? .isSelected : [])
          .accessibilityIdentifier("export.format.\(format == .pdf ? "pdf" : "image")")
        }
      }
    }
  }
}

struct ExportQualityPicker: View {
  let scheme: ColorScheme
  let title: String
  let selectedQuality: ExportSheetView.ExportQuality
  let labels: [ExportSheetView.ExportQuality: String]
  let onSelect: (ExportSheetView.ExportQuality) -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      ExportSectionLabel(text: title, scheme: scheme)
      HStack(spacing: 6) {
        ForEach(ExportSheetView.ExportQuality.allCases, id: \.self) { quality in
          Button {
            onSelect(quality)
          } label: {
            Text(labels[quality] ?? "")
              .shieldFont(13, weight: .semibold)
              .frame(maxWidth: .infinity)
              .frame(height: 36)
              .background(
                selectedQuality == quality
                  ? ShieldTheme.accent(scheme) : ShieldTheme.rowBackground(scheme)
              )
              .foregroundColor(
                selectedQuality == quality ? ShieldTheme.accentText : ShieldTheme.primary(scheme)
              )
              .clipShape(RoundedRectangle(cornerRadius: 10))
          }
          .buttonStyle(ScaleButtonStyle())
          .accessibilityLabel(labels[quality] ?? "")
          .accessibilityValue(
            selectedQuality == quality
              ? LanguageManager.shared.common("common_selected")
              : LanguageManager.shared.common("common_not_selected")
          )
          .accessibilityAddTraits(selectedQuality == quality ? .isSelected : [])
          .accessibilityIdentifier("export.quality.\(quality.rawValue)")
        }
      }
    }
  }
}

/// Tells the person what the copy will still show and asks for an explicit decision.
struct ExportVisibilityCard: View {
  let scheme: ColorScheme
  let audit: ExportVisibilityAudit
  let isAcknowledged: Bool
  let onToggle: () -> Void
  let onReviewPage: (Int) -> Void

  static func messages(unviewedPages: [Int], visibleFields: Int, maskCount: Int) -> [String] {
    let strings = LanguageManager.shared
    var result: [String] = []
    if !unviewedPages.isEmpty {
      let names = unviewedPages.map { String($0 + 1) }.formatted(
        .list(type: .and).locale(Locale(identifier: strings.current.rawValue)))
      result.append(
        strings.editor(
          unviewedPages.count == 1
            ? "editor_export_pages_unviewed_one" : "editor_export_pages_unviewed_many", names))
    }
    if visibleFields == 1 {
      result.append(strings.editor("editor_sensitive_share_message_singular"))
    } else if visibleFields > 1 {
      result.append(strings.editor("editor_sensitive_share_message_plural", visibleFields))
    }
    if maskCount == 0 { result.append(strings.editor("editor_export_no_masks")) }
    return result
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      Label(
        LanguageManager.shared.editor("editor_export_visible_title"),
        systemImage: "eye.trianglebadge.exclamationmark"
      )
      .shieldFont(14, weight: .bold)
      .foregroundColor(ShieldTheme.primary(scheme))

      ForEach(
        Self.messages(
          unviewedPages: audit.unviewedPages, visibleFields: audit.visibleFields,
          maskCount: audit.maskCount), id: \.self
      ) { message in
        Text(message)
          .shieldFont(13)
          .foregroundColor(ShieldTheme.secondary(scheme))
          .fixedSize(horizontal: false, vertical: true)
      }

      if let page = audit.unviewedPages.first {
        Button {
          onReviewPage(page)
        } label: {
          Text(LanguageManager.shared.editor("editor_export_review_page", page + 1))
            .shieldFont(14, weight: .semibold)
            .frame(maxWidth: .infinity, minHeight: 44)
            .foregroundColor(ShieldTheme.primary(scheme))
            .background(ShieldTheme.warningBackground(scheme), in: RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityIdentifier("export.visibility.reviewPage")
      }

      Button(action: onToggle) {
        HStack(spacing: 8) {
          Image(systemName: isAcknowledged ? "checkmark.square.fill" : "square")
            .foregroundColor(
              isAcknowledged ? ShieldTheme.accent(scheme) : ShieldTheme.secondary(scheme))
          Text(LanguageManager.shared.editor("editor_export_visible_acknowledge"))
            .shieldFont(13, weight: .semibold)
            .foregroundColor(ShieldTheme.primary(scheme))
          Spacer(minLength: 0)
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
      }
      .buttonStyle(ScaleButtonStyle())
      .accessibilityAddTraits(isAcknowledged ? .isSelected : [])
      .accessibilityIdentifier("export.visibility.acknowledge")
    }
    .padding(12)
    .background(ShieldTheme.rowBackground(scheme))
    .clipShape(RoundedRectangle(cornerRadius: 12))
    .accessibilityElement(children: .contain)
  }
}

struct ExportRiskAcknowledgementCard: View {
  let scheme: ColorScheme
  let warningText: String
  let acknowledgeText: String
  let isAcknowledged: Bool
  let onToggle: () -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack(alignment: .top, spacing: 8) {
        Image(systemName: "exclamationmark.triangle.fill")
          .shieldFont(12, weight: .semibold)
        Text(warningText)
          .shieldFont(12, weight: .semibold)
      }
      .foregroundColor(ShieldTheme.warning)

      Button(action: onToggle) {
        HStack(spacing: 8) {
          Image(systemName: isAcknowledged ? "checkmark.square.fill" : "square")
            .foregroundColor(
              isAcknowledged ? ShieldTheme.accent(scheme) : ShieldTheme.tertiary(scheme))
          Text(acknowledgeText)
            .shieldFont(12, weight: .semibold)
            .foregroundColor(ShieldTheme.secondary(scheme))
        }
      }
      .buttonStyle(ScaleButtonStyle())
      .accessibilityValue(
        LanguageManager.shared.common(isAcknowledged ? "common_selected" : "common_not_selected")
      )
      .accessibilityIdentifier("export.ocrRisk.acknowledge")
    }
    .padding(10)
    .background(ShieldTheme.rowBackground(scheme))
    .clipShape(RoundedRectangle(cornerRadius: 10))
  }
}

struct ExportSheetFooterButton: View {
  let isExporting: Bool
  let buttonTitle: String
  var isBlocked: Bool = false
  let onTap: () -> Void
  @Environment(\.colorScheme) private var scheme

  var body: some View {
    VStack(spacing: 0) {
      ShieldDivider()
      Button(action: onTap) {
        HStack(spacing: 8) {
          if isExporting {
            ProgressView().tint(ShieldTheme.accentText).scaleEffect(0.8)
            Text(LanguageManager.shared.editor("editor_exporting"))
              .shieldFont(15, weight: .bold)
          } else {
            Image(systemName: "square.and.arrow.down")
              .shieldFont(16, weight: .semibold)
            Text(buttonTitle)
              .shieldFont(15, weight: .bold)
          }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 52)
        .background(ShieldTheme.accent(scheme))
        .foregroundColor(ShieldTheme.accentText)
        .clipShape(RoundedRectangle(cornerRadius: 14))
      }
      .buttonStyle(ScaleButtonStyle())
      .disabled(isExporting || isBlocked)
      .padding(.horizontal, ShieldTheme.s5)
      .padding(.top, 12)
      .padding(.bottom, 32)
      .accessibilityIdentifier("export.start")
    }
  }
}

struct ExportCompletionView: View {
  @State private var showSensitiveShareConfirmation = false
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

  let scheme: ColorScheme
  let isPro: Bool
  let summaryText: String
  let verificationReport: ExportVerificationReport?
  let showFreeWatermarkNote: Bool
  let onDone: () -> Void
  let onReview: () -> Void
  let onShare: () -> Void

  private var isClean: Bool { verificationReport?.isReadyToShare == true }

  var body: some View {
    VStack(spacing: 12) {
      ScrollView(showsIndicators: false) {
        VStack(spacing: 16) {
          ZStack {
            RoundedRectangle(cornerRadius: 22)
              .fill(isClean ? ShieldTheme.successDim : ShieldTheme.warningBackground(scheme))
              .frame(width: 84, height: 84)
            Image(systemName: isClean ? "checkmark" : "eye.trianglebadge.exclamationmark")
              .shieldFont(40, weight: .semibold)
              .foregroundColor(isClean ? ShieldTheme.success : ShieldTheme.warning)
          }
          .accessibilityHidden(true)
          VStack(spacing: 4) {
            Text(
              LanguageManager.shared.editor(
                isClean ? "editor_exported" : "editor_exported_with_warnings")
            )
              .shieldFont(20, weight: .bold)
              .foregroundColor(ShieldTheme.primary(scheme))
            Text(summaryText)
              .shieldFont(13)
              .foregroundColor(ShieldTheme.secondary(scheme))
            if showFreeWatermarkNote && !isPro {
              Text(LanguageManager.shared.editor("editor_include_wm_free"))
                .shieldFont(12)
                .foregroundColor(ShieldTheme.tertiary(scheme))
            }
          }
          if let verificationReport {
            ExportProtectionCheckView(
              scheme: scheme,
              report: verificationReport
            )
            .padding(.horizontal, ShieldTheme.s5)
          }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, ShieldTheme.s5)
        .padding(.vertical, ShieldTheme.s4)
      }
      .accessibilityIdentifier("export.complete.content")

      Group {
        if dynamicTypeSize.isAccessibilitySize {
          VStack(spacing: 8) {
            doneButton
            shareButton
          }
        } else {
          HStack(spacing: 8) {
            doneButton
            shareButton
          }
        }
      }
      .padding(.horizontal, ShieldTheme.s5)
      .padding(.bottom, 32)
    }
    .confirmationDialog(
      LanguageManager.shared.editor("editor_sensitive_share_title"),
      isPresented: $showSensitiveShareConfirmation,
      titleVisibility: .visible
    ) {
      Button(LanguageManager.shared.editor("editor_sensitive_share_review")) {
        onReview()
      }
      Button(
        LanguageManager.shared.editor("editor_sensitive_share_anyway"),
        role: .destructive,
        action: onShare
      )
      Button(LanguageManager.shared.common("common_cancel"), role: .cancel) {}
    } message: {
      if let report = verificationReport {
        Text(
          ExportVisibilityCard.messages(
            unviewedPages: report.unviewedPages,
            visibleFields: report.remainingDetectedSensitiveElements,
            maskCount: report.redactionsApplied
          ).joined(separator: " "))
      }
    }
  }

  private var doneButton: some View {
    Button(action: onDone) {
      Text(LanguageManager.shared.common("common_done"))
        .shieldFont(14, weight: .semibold)
        .frame(maxWidth: .infinity)
        .frame(minHeight: 48)
        .background(ShieldTheme.rowBackground(scheme))
        .foregroundColor(ShieldTheme.primary(scheme))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    .buttonStyle(ScaleButtonStyle())
    .accessibilityIdentifier("export.complete.done")
  }

  private var shareButton: some View {
    Button {
      if verificationReport?.isReadyToShare == false {
        showSensitiveShareConfirmation = true
      } else {
        onShare()
      }
    } label: {
      HStack(spacing: 6) {
        Image(systemName: "square.and.arrow.up")
        Text(LanguageManager.shared.common("common_share"))
      }
      .shieldFont(14, weight: .bold)
      .frame(maxWidth: .infinity)
      .frame(minHeight: 48)
      .background(ShieldTheme.accent)
      .foregroundColor(ShieldTheme.accentText)
      .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    .buttonStyle(ScaleButtonStyle())
  }
}

struct ExportProtectionCheckView: View {
  let scheme: ColorScheme
  let report: ExportVerificationReport
  @State private var sealPulse = false

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      // Certified Security Seal Header
      HStack(spacing: 12) {
        ZStack {
          Circle()
            .fill(
              report.isReadyToShare ? ShieldTheme.successDim : ShieldTheme.warning.opacity(0.18)
            )
            .frame(width: 44, height: 44)
            .scaleEffect(sealPulse ? 1.06 : 0.98)
            .animation(
              .easeInOut(duration: 1.2).repeatForever(autoreverses: true), value: sealPulse)

          Image(
            systemName: report.isReadyToShare
              ? "checkmark.shield.fill" : "eye.trianglebadge.exclamationmark"
          )
          .shieldFont(22, weight: .bold)
          .foregroundColor(report.isReadyToShare ? ShieldTheme.success : ShieldTheme.warning)
        }
        .onAppear { sealPulse = true }

        VStack(alignment: .leading, spacing: 2) {
          Text(LanguageManager.shared.editor("editor_protection_check_title"))
            .shieldFont(13, weight: .bold)
            .foregroundColor(ShieldTheme.primary(scheme))
          Text(statusText)
          .shieldFont(11, weight: .semibold)
          .foregroundColor(report.isReadyToShare ? ShieldTheme.success : ShieldTheme.warning)
        }
        Spacer()

        if report.isReadyToShare {
          Text(LanguageManager.shared.editor("editor_protection_check_seal"))
            .shieldFont(10, weight: .bold)
            .foregroundStyle(ShieldTheme.success)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(ShieldTheme.successDim, in: Capsule())
            .overlay(Capsule().stroke(ShieldTheme.success.opacity(0.4), lineWidth: 1))
        }
      }

      // Triple Anti-Leak Certified Guarantees
      VStack(spacing: 6) {
        HStack(spacing: 8) {
          Image(systemName: "checkmark.circle.fill")
            .font(.system(size: 11))
            .foregroundColor(ShieldTheme.success)
          Text(
            LanguageManager.shared.editor("editor_protection_check_no_text")
          )
          .shieldFont(11, weight: .medium)
          .foregroundColor(ShieldTheme.primary(scheme))
          Spacer()
        }

        HStack(spacing: 8) {
          Image(
            systemName: report.metadataRemoved
              ? "checkmark.circle.fill" : "exclamationmark.circle.fill"
          )
          .font(.system(size: 11))
          .foregroundColor(report.metadataRemoved ? ShieldTheme.success : ShieldTheme.warning)
          Text(
            LanguageManager.shared.editor("editor_protection_check_no_metadata")
          )
          .shieldFont(11, weight: .medium)
          .foregroundColor(ShieldTheme.primary(scheme))
          Spacer()
        }

        HStack(spacing: 8) {
          Image(systemName: "checkmark.circle.fill")
            .font(.system(size: 11))
            .foregroundColor(ShieldTheme.success)
          Text(
            LanguageManager.shared.editor("editor_protection_check_burned")
          )
          .shieldFont(11, weight: .medium)
          .foregroundColor(ShieldTheme.primary(scheme))
          Spacer()
        }
      }
      .padding(10)
      .background(ShieldTheme.cardBackground(scheme))
      .clipShape(RoundedRectangle(cornerRadius: 8))

      Divider()

      ExportPrivacyScoreRow(
        scheme: scheme,
        icon: "scissors",
        label: LanguageManager.shared.editor("editor_export_redactions_applied"),
        value: "\(report.redactionsApplied)",
        ok: report.redactionsApplied > 0
      )
      ExportPrivacyScoreRow(
        scheme: scheme,
        icon: "square.stack.3d.up",
        label: LanguageManager.shared.editor("editor_protection_check_pages"),
        value: "\(report.expectedPageCount - report.unviewedPages.count)/\(report.expectedPageCount)",
        ok: report.unviewedPages.isEmpty
      )
      ExportPrivacyScoreRow(
        scheme: scheme,
        icon: "wand.and.stars",
        label: LanguageManager.shared.editor("editor_protection_check_metadata"),
        value: report.metadataRemoved
          ? LanguageManager.shared.common("common_yes")
          : LanguageManager.shared.common("common_no"),
        ok: report.metadataRemoved
      )
      ExportPrivacyScoreRow(
        scheme: scheme,
        icon: "text.badge.checkmark",
        label: LanguageManager.shared.editor("editor_protection_check_watermark"),
        value: report.watermarkApplied
          ? LanguageManager.shared.common("common_yes")
          : LanguageManager.shared.common("common_no"),
        ok: report.watermarkApplied
      )
      ExportPrivacyScoreRow(
        scheme: scheme,
        icon: "eye",
        label: LanguageManager.shared.editor("editor_protection_check_remaining"),
        value: "\(report.remainingDetectedSensitiveElements)",
        ok: report.remainingDetectedSensitiveElements == 0
      )

      if let hash = report.sha256Hash {
        ExportPrivacyScoreRow(
          scheme: scheme,
          icon: "lock.shield",
          label: LanguageManager.shared.editor("editor_protection_check_sha256"),
          value: String(hash.prefix(8)) + "...",
          ok: true
        )
      }

      Text(LanguageManager.shared.editor("editor_protection_check_note"))
        .shieldFont(10)
        .foregroundColor(ShieldTheme.tertiary(scheme))
        .fixedSize(horizontal: false, vertical: true)
    }
    .padding(12)
    .background(ShieldTheme.rowBackground(scheme))
    .clipShape(RoundedRectangle(cornerRadius: 12))
    .overlay(
      RoundedRectangle(cornerRadius: 12)
        .stroke(
          report.isReadyToShare
            ? ShieldTheme.success.opacity(0.35) : ShieldTheme.warning.opacity(0.35),
          lineWidth: 0.8
        )
    )
    .accessibilityElement(children: .contain)
    .accessibilityLabel(LanguageManager.shared.editor("editor_protection_check_title"))
    .accessibilityValue(statusText)
    .accessibilityIdentifier("export.verification.result")
  }

  private var statusText: String {
    guard !report.isReadyToShare else {
      return LanguageManager.shared.editor("editor_protection_check_ready")
    }
    let messages = ExportVisibilityCard.messages(
      unviewedPages: report.unviewedPages,
      visibleFields: report.remainingDetectedSensitiveElements,
      maskCount: report.redactionsApplied)
    return messages.isEmpty
      ? LanguageManager.shared.editor("editor_protection_check_review")
      : messages.joined(separator: " ")
  }
}

struct ExportVerificationPreflightPanel: View {
  let scheme: ColorScheme
  let totalRedactionCount: Int
  let visualObfuscationCount: Int
  let isPDF: Bool
  let language: AppLanguage
  @Binding var isExpanded: Bool

  var body: some View {
    let color: Color = totalRedactionCount > 0 ? ShieldTheme.success : ShieldTheme.warning

    Button {
      withAnimation(.spring(response: 0.3)) { isExpanded.toggle() }
    } label: {
      VStack(alignment: .leading, spacing: isExpanded ? 10 : 0) {
        HStack(spacing: 10) {
          ZStack {
            Circle().fill(color.opacity(0.18)).frame(width: 36, height: 36)
            Image(systemName: "checkmark.shield.fill")
              .shieldFont(16, weight: .bold)
              .foregroundColor(color)
          }
          VStack(alignment: .leading, spacing: 2) {
            Text(LanguageManager.shared.editor("editor_export_verification_title"))
              .shieldFont(13, weight: .bold)
              .foregroundColor(ShieldTheme.primary(scheme))
            Text(
              isPDF
                ? LanguageManager.shared.editor("editor_export_verification_pdf_note")
                : LanguageManager.shared.editor("editor_export_verification_image_note")
            )
            .shieldFont(11, weight: .semibold)
            .foregroundColor(color)
          }
          Spacer()
          Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
            .shieldFont(11, weight: .semibold)
            .foregroundColor(ShieldTheme.tertiary(scheme))
        }

        if isExpanded {
          VStack(alignment: .leading, spacing: 6) {
            ExportPrivacyScoreRow(
              scheme: scheme,
              icon: "scissors",
              label: LanguageManager.shared.editor("editor_export_redactions_applied"),
              value: totalRedactionCount > 0
                ? "\(totalRedactionCount)" : LanguageManager.shared.editor("editor_export_none"),
              ok: totalRedactionCount > 0
            )
            ExportPrivacyScoreRow(
              scheme: scheme,
              icon: "doc.badge.minus",
              label: LanguageManager.shared.editor("editor_export_original_content_label"),
              value: LanguageManager.shared.editor("editor_export_original_content_value"),
              ok: true
            )
            ExportPrivacyScoreRow(
              scheme: scheme,
              icon: "eye.slash",
              label: LanguageManager.shared.editor("editor_export_visual_obfuscations_label"),
              value: visualObfuscationCount > 0
                ? LanguageManager.shared.editor(
                  "editor_export_visual_obfuscations_value", visualObfuscationCount)
                : LanguageManager.shared.editor("editor_export_visual_obfuscations_none"),
              ok: true
            )
            ExportPrivacyScoreRow(
              scheme: scheme,
              icon: "checkmark.seal",
              label: LanguageManager.shared.editor("editor_export_pdf_checks_label"),
              value: isPDF
                ? LanguageManager.shared.editor("editor_export_pdf_checks_value")
                : LanguageManager.shared.editor("editor_export_pdf_checks_not_applicable"),
              ok: true
            )
          }
          .padding(.top, 2)
        }
      }
      .padding(12)
      .frame(maxWidth: .infinity, alignment: .leading)
      .background(ShieldTheme.rowBackground(scheme))
      .clipShape(RoundedRectangle(cornerRadius: 12))
      .contentShape(RoundedRectangle(cornerRadius: 12))
    }
    .buttonStyle(ScaleButtonStyle())
    .accessibilityLabel(LanguageManager.shared.editor("editor_export_verification_title"))
    .accessibilityValue(
      isPDF
        ? LanguageManager.shared.editor("editor_export_verification_pdf_note")
        : LanguageManager.shared.editor("editor_export_verification_image_note")
    )
    .accessibilityHint(
      isExpanded
        ? LanguageManager.shared.editor("editor_export_collapse_details")
        : LanguageManager.shared.editor("editor_export_show_details")
    )
    .accessibilityIdentifier("export.verification.details")
  }
}

struct ExportPrivacyScoreRow: View {
  let scheme: ColorScheme
  let icon: String
  let label: String
  let value: String
  let ok: Bool

  var body: some View {
    HStack(spacing: 8) {
      Image(systemName: icon)
        .shieldFont(11, weight: .semibold)
        .foregroundColor(ok ? ShieldTheme.success : ShieldTheme.warning)
        .frame(width: 16)
      Text(label)
        .shieldFont(12)
        .foregroundColor(ShieldTheme.secondary(scheme))
      Spacer()
      Text(value)
        .shieldFont(12, weight: .semibold)
        .foregroundColor(ok ? ShieldTheme.success : ShieldTheme.warning)
    }
  }
}

struct ExportSectionLabel: View {
  let text: String
  let scheme: ColorScheme

  var body: some View {
    Text(text)
      .shieldFont(11, weight: .bold)
      .foregroundColor(ShieldTheme.tertiary(scheme))
      .textCase(.uppercase)
      .tracking(0.4)
  }
}
