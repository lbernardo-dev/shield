import SwiftUI

struct ExportSheetHeader: View {
  let scheme: ColorScheme
  let title: String
  let onClose: () -> Void

  var body: some View {
    ZStack {
      Text(title)
        .shieldHeading(17)
        .foregroundStyle(ShieldTheme.primary(scheme))
        .lineLimit(1)
        .padding(.horizontal, 56)
        .accessibilityAddTraits(.isHeader)
      HStack {
        DockIconAction(LanguageManager.shared.common("common_close"), icon: "xmark", action: onClose)
          .accessibilityIdentifier("export.close")
        Spacer()
      }
    }
    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    .padding(.horizontal, ShieldTheme.s4)
    .padding(.top, ShieldTheme.s4)
    .padding(.bottom, ShieldTheme.s2)
  }
}

/// Exactly what the copy will contain: every page of a PDF, or the one page of an image.
struct ExportPreviewCard: View {
  let scheme: ColorScheme
  let doc: DocumentItem
  let pages: [Int]
  let pageRedactions: [Int: [Redaction]]
  let watermark: Watermark?
  @State private var page: Int?

  /// Blur and pixels can be undone, so the copy replaces them with opaque masks. Show that here too.
  private func finalMasks(for index: Int) -> [Redaction] {
    (pageRedactions[index] ?? []).map {
      var mask = $0
      mask.style = $0.style.secureExportStyle
      return mask
    }
  }

  var body: some View {
    VStack(spacing: ShieldTheme.s2) {
      GeometryReader { geo in
        ScrollView(.horizontal, showsIndicators: false) {
          LazyHStack(spacing: 0) {
            ForEach(pages, id: \.self) { index in
              DocumentView(
                kind: doc.kind,
                size: CGSize(width: max(1, geo.size.width - 32), height: geo.size.height - 24),
                fields: doc.fields,
                redactions: finalMasks(for: index),
                watermark: watermark,
                imageFileName: doc.imageFileName(for: index),
                isVaulted: doc.isVaulted,
                imageAdjustment: doc.imageAdjustment
              )
              .background {
                RoundedRectangle(cornerRadius: 8 + ShieldTheme.edge)
                  .fill(ShieldTheme.outline(scheme)).padding(-ShieldTheme.edge)
              }
              .frame(width: geo.size.width, height: geo.size.height)
              .accessibilityElement(children: .ignore)
              .accessibilityLabel(LanguageManager.shared.editor("editor_export_preview_accessibility"))
              .accessibilityValue(LanguageManager.shared.editor("editor_page_indicator", index + 1, doc.pageCount))
              .accessibilityAddTraits(.isImage)
            }
          }
          .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: $page)
        .scrollDisabled(pages.count < 2)
      }
      .frame(height: 196)
      if pages.contains(where: { pageRedactions[$0]?.contains { $0.style.isVisualObfuscation } == true }) {
        Text(LanguageManager.shared.editor("editor_export_opaque_note"))
          .shieldFont(13)
          .foregroundStyle(ShieldTheme.secondary(scheme))
          .multilineTextAlignment(.center)
          .fixedSize(horizontal: false, vertical: true)
      }
      if doc.pageCount > 1 {
        Text(
          pages.count > 1
            ? LanguageManager.shared.editor("editor_page_indicator", (page ?? pages[0]) + 1, pages.count)
            : LanguageManager.shared.editor("editor_export_only_page", pages[0] + 1)
        )
        .shieldFont(13, weight: .medium)
        .monospacedDigit()
        .foregroundStyle(ShieldTheme.secondary(scheme))
        .accessibilityHidden(pages.count > 1)
      }
    }
  }
}

/// One option of the copy: its name and its choices, side by side.
struct ExportOptionRow<Value: Hashable>: View {
  let scheme: ColorScheme
  let title: String
  let options: [(value: Value, label: String, identifier: String)]
  let selected: Value
  let onSelect: (Value) -> Void
  @Environment(\.dynamicTypeSize) private var typeSize

  var body: some View {
    let layout = typeSize.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: ShieldTheme.s2))
      : AnyLayout(HStackLayout(spacing: ShieldTheme.s3))
    layout {
      Text(title)
        .shieldFont(15)
        .foregroundStyle(ShieldTheme.primary(scheme))
        .frame(maxWidth: typeSize.isAccessibilitySize ? .infinity : 84, alignment: .leading)
      let choices = typeSize.isAccessibilitySize
        ? AnyLayout(VStackLayout(spacing: 6)) : AnyLayout(HStackLayout(spacing: 6))
      choices {
        ForEach(options, id: \.value) { option in
          let isSelected = option.value == selected
          Button { onSelect(option.value) } label: {
            Text(option.label)
              .shieldFont(14, weight: isSelected ? .semibold : .medium)
              .foregroundStyle(isSelected ? ShieldTheme.onHighlight : ShieldTheme.primary(scheme))
              .lineLimit(1)
              .minimumScaleFactor(0.8)
              .frame(maxWidth: .infinity, minHeight: 40)
              .background(
                isSelected ? ShieldTheme.highlight : ShieldTheme.rowBackground(scheme),
                in: .rect(cornerRadius: ShieldTheme.rSM)
              )
              .overlay {
                RoundedRectangle(cornerRadius: ShieldTheme.rSM)
                  .strokeBorder(ShieldTheme.outline(scheme), lineWidth: 1.5)
              }
              .frame(minHeight: 44)
              .contentShape(.rect)
          }
          .buttonStyle(ScaleButtonStyle())
          .accessibilityLabel(option.label)
          .accessibilityHint(title)
          .accessibilityAddTraits(isSelected ? .isSelected : [])
          .accessibilityIdentifier(option.identifier)
        }
      }
    }
    .padding(.horizontal, ShieldTheme.s4)
    .padding(.vertical, ShieldTheme.s2)
    .sensoryFeedback(.selection, trigger: selected) { _, _ in ShieldHaptics.isEnabled }
  }
}

extension View {
  /// The one card shape of the export flow.
  func exportCard(_ scheme: ColorScheme, border: Color? = nil) -> some View {
    printedCard(edge: border)
  }
}

/// Tells the person what the copy will still show and asks for an explicit decision.
struct ExportVisibilityCard: View {
  let scheme: ColorScheme
  let audit: ExportVisibilityAudit
  var language: AppLanguage = LanguageManager.shared.current
  let isAcknowledged: Bool
  let onToggle: () -> Void
  let onReviewPage: (Int) -> Void
  var onProtectRemaining: (() -> Void)? = nil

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
      Label {
        Text(LanguageManager.shared.editor("editor_export_visible_title"))
      } icon: {
        CharacterSpot(mood: .attention, size: 52) {
          Image(systemName: "eye.trianglebadge.exclamationmark")
        }
      }
      .shieldFont(16, weight: .semibold)
      .foregroundColor(ShieldTheme.primary(scheme))

      ForEach(
        Self.messages(
          unviewedPages: audit.unviewedPages, visibleFields: audit.visibleFields,
          maskCount: audit.maskCount), id: \.self
      ) { message in
        Text(message)
          .shieldFont(15)
          .foregroundStyle(ShieldTheme.secondary(scheme))
          .fixedSize(horizontal: false, vertical: true)
      }

      if !audit.visibleKinds.isEmpty {
        let names = audit.visibleKinds
          .map { $0.title(lang: language) }
          .formatted(.list(type: .and).locale(Locale(identifier: language.rawValue)))
        Text(LanguageManager.shared.editor("editor_export_visible_fields_list", names))
          .shieldFont(14, weight: .semibold)
          .foregroundStyle(ShieldTheme.warning)
          .fixedSize(horizontal: false, vertical: true)
      }

      if let onProtectRemaining, audit.visibleFields > 0 {
        let label = audit.visibleFields == 1
          ? LanguageManager.shared.editor("editor_export_protect_remaining_one")
          : LanguageManager.shared.editor("editor_export_protect_remaining", audit.visibleFields)
        ShieldButton(label: label, icon: "checkmark.shield.fill", action: onProtectRemaining)
          .accessibilityIdentifier("export.visibility.protectRemaining")
      }

      if let page = audit.unviewedPages.first {
        Button {
          onReviewPage(page)
        } label: {
          Text(LanguageManager.shared.editor("editor_export_review_page", page + 1))
            .shieldFont(15, weight: .semibold)
            .frame(maxWidth: .infinity, minHeight: 44)
            .foregroundStyle(ShieldTheme.primary(scheme))
            .background(ShieldTheme.warningBackground(scheme), in: .rect(cornerRadius: ShieldTheme.rSM))
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityIdentifier("export.visibility.reviewPage")
      }

      Button(action: onToggle) {
        HStack(spacing: 8) {
          Image(systemName: isAcknowledged ? "checkmark.square.fill" : "square")
            .foregroundColor(
              isAcknowledged ? ShieldTheme.accentColor(scheme) : ShieldTheme.secondary(scheme))
          Text(LanguageManager.shared.editor("editor_export_visible_acknowledge"))
            .shieldFont(15, weight: .semibold)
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
    .padding(ShieldTheme.s4)
    .exportCard(scheme, border: isAcknowledged ? nil : ShieldTheme.warning)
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
          .shieldFont(15, weight: .semibold)
        Text(warningText)
          .shieldFont(15, weight: .semibold)
      }
      .foregroundColor(ShieldTheme.warning)

      Button(action: onToggle) {
        HStack(spacing: 8) {
          Image(systemName: isAcknowledged ? "checkmark.square.fill" : "square")
            .foregroundColor(
              isAcknowledged ? ShieldTheme.accentColor(scheme) : ShieldTheme.tertiary(scheme))
          Text(acknowledgeText)
            .shieldFont(15, weight: .semibold)
            .foregroundColor(ShieldTheme.secondary(scheme))
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
      }
      .buttonStyle(ScaleButtonStyle())
      .accessibilityValue(
        LanguageManager.shared.common(isAcknowledged ? "common_selected" : "common_not_selected")
      )
      .accessibilityIdentifier("export.ocrRisk.acknowledge")
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(ShieldTheme.s4)
    .exportCard(scheme, border: isAcknowledged ? nil : ShieldTheme.warning)
  }
}

struct ExportSheetFooterButton: View {
  let isExporting: Bool
  let buttonTitle: String
  /// The copy leaves from here, so the button is the seal. Otherwise it only goes on with the review.
  let isFinal: Bool
  let onTap: () -> Void
  @Environment(\.colorScheme) private var scheme

  var body: some View {
    ShieldButton(
      label: isExporting ? LanguageManager.shared.editor("editor_exporting") : buttonTitle,
      icon: isFinal ? "checkmark.seal.fill" : "eye.fill",
      style: isFinal ? .seal : .primary,
      isLoading: isExporting,
      action: onTap
    )
    .disabled(isExporting)
    .accessibilityIdentifier("export.start")
    .dynamicTypeSize(...DynamicTypeSize.accessibility3)
    .padding(.horizontal, ShieldTheme.s4)
    .padding(.top, 10)
    .padding(.bottom, 4)
    .bottomBarFade(scheme)
  }
}

struct ExportCompletionView: View {
  @State private var showSensitiveShareConfirmation = false

  let scheme: ColorScheme
  let summaryText: String
  let verificationReport: ExportVerificationReport?
  let onDone: () -> Void
  var onExportAnother: (() -> Void)? = nil
  let onReview: () -> Void
  let onShare: () -> Void

  private var isClean: Bool { verificationReport?.isReadyToShare == true }

  var body: some View {
    VStack(spacing: 0) {
      ScrollView(showsIndicators: false) {
        VStack(spacing: ShieldTheme.s4) {
          CharacterSpot(mood: isClean ? .clear : .attention, size: 140) {
            Image(systemName: isClean ? "checkmark.shield.fill" : "eye.trianglebadge.exclamationmark")
              .font(.system(size: 56, weight: .semibold))
              .foregroundStyle(isClean ? ShieldTheme.success : ShieldTheme.warning)
              .accessibilityHidden(true)
          }
          .overlay(alignment: .bottomTrailing) { if isClean { SealStamp().offset(x: 50, y: 16) } }
          VStack(spacing: ShieldTheme.s1) {
            Text(
              LanguageManager.shared.editor(
                isClean ? "editor_exported" : "editor_exported_with_warnings")
            )
            .shieldHeading(24)
            .foregroundStyle(ShieldTheme.primary(scheme))
            .accessibilityAddTraits(.isHeader)
            Text(summaryText)
              .shieldFont(15)
              .foregroundStyle(ShieldTheme.secondary(scheme))
          }
          .multilineTextAlignment(.center)
          .fixedSize(horizontal: false, vertical: true)
          if let verificationReport {
            ExportProtectionCheckView(scheme: scheme, report: verificationReport)
          }
        }
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, ShieldTheme.s4)
        .padding(.vertical, ShieldTheme.s5)
      }
      .accessibilityIdentifier("export.complete.content")

      VStack(spacing: ShieldTheme.s1) {
        shareButton
        if let onExportAnother {
          Button(action: onExportAnother) {
            Text(LanguageManager.shared.editor("editor_export_another_format"))
              .shieldFont(15, weight: .semibold)
              .foregroundStyle(ShieldTheme.secondary(scheme))
              .frame(maxWidth: .infinity, minHeight: 44)
              .contentShape(.rect)
          }
          .buttonStyle(ScaleButtonStyle())
          .accessibilityIdentifier("export.complete.another")
        }
        doneButton
      }
      .frame(maxWidth: 560)
      .dynamicTypeSize(...DynamicTypeSize.accessibility3)
      .padding(.horizontal, ShieldTheme.s4)
      .padding(.top, 10)
      .padding(.bottom, 4)
      .frame(maxWidth: .infinity)
      .bottomBarFade(scheme)
    }
    .background(ShieldTheme.pageBackground(scheme))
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
        .shieldFont(16, weight: .semibold)
        .foregroundStyle(ShieldTheme.accentColor(scheme))
        .frame(maxWidth: .infinity, minHeight: 48)
        .contentShape(.rect)
    }
    .buttonStyle(ScaleButtonStyle())
    .accessibilityIdentifier("export.complete.done")
  }

  private var shareButton: some View {
    ShieldButton(
      label: LanguageManager.shared.common("common_share"), icon: "square.and.arrow.up"
    ) {
      if verificationReport?.isReadyToShare == false {
        showSensitiveShareConfirmation = true
      } else {
        onShare()
      }
    }
    .accessibilityIdentifier("export.complete.share")
  }
}

/// The seal that comes down on a copy with nothing left to review.
private struct SealStamp: View {
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.reduceDecorativeEffects) private var reduceDecorativeEffects
  @State private var isDown = false

  var body: some View {
    let isStill = reduceMotion || reduceDecorativeEffects
    let landed = isDown || isStill
    Image(systemName: "checkmark")
      .font(.system(size: 30, weight: .black))
      .foregroundStyle(.white)
      .frame(width: 72, height: 72)
      .background(ShieldTheme.sealRed, in: .circle)
      .overlay { Circle().inset(by: 5).stroke(.white.opacity(0.85), style: StrokeStyle(lineWidth: 1.5, dash: [3, 3])) }
      .rotationEffect(.degrees(landed ? -12 : 8))
      .scaleEffect(landed ? 1 : 1.9)
      .opacity(landed ? 1 : 0)
      .animation(.spring(duration: 0.32, bounce: 0.28), value: isDown)
      .sensoryFeedback(.impact(weight: .heavy), trigger: isDown) { _, _ in ShieldHaptics.isEnabled }
      .accessibilityHidden(true)
      .task {
        try? await Task.sleep(for: .milliseconds(250))
        isDown = true
      }
  }
}

/// What was checked in the finished copy, once each.
struct ExportProtectionCheckView: View {
  let scheme: ColorScheme
  let report: ExportVerificationReport

  var body: some View {
    let strings = LanguageManager.shared
    VStack(alignment: .leading, spacing: ShieldTheme.s3) {
      Label {
        Text(statusText)
          .foregroundStyle(ShieldTheme.primary(scheme))
          .fixedSize(horizontal: false, vertical: true)
      } icon: {
        Image(
          systemName: report.isReadyToShare
            ? "checkmark.shield.fill" : "eye.trianglebadge.exclamationmark"
        )
        .foregroundStyle(report.isReadyToShare ? ShieldTheme.success : ShieldTheme.warning)
      }
      .shieldFont(15, weight: .semibold)

      Divider().overlay(ShieldTheme.line(scheme))

      row("scissors", "editor_export_redactions_applied", "\(report.redactionsApplied)", report.redactionsApplied > 0)
      row(
        "square.stack", "editor_protection_check_pages",
        "\(report.expectedPageCount - report.unviewedPages.count)/\(report.expectedPageCount)",
        report.unviewedPages.isEmpty)
      row(
        "eye", "editor_protection_check_remaining", "\(report.remainingDetectedSensitiveElements)",
        report.remainingDetectedSensitiveElements == 0)
      row("text.badge.xmark", "editor_protection_check_no_text", nil, true)
      row("square.stack.3d.down.right", "editor_protection_check_burned", nil, true)
      row("mappin.slash", "editor_protection_check_no_metadata", nil, report.metadataRemoved)
      row(
        "drop.halffull", "editor_protection_check_watermark",
        strings.common(report.watermarkApplied ? "common_yes" : "common_no"), true)
      if let hash = report.sha256Hash {
        row("number", "editor_protection_check_sha256", String(hash.prefix(8)) + "…", true)
      }

      Text(strings.editor("editor_protection_check_note"))
        .shieldFont(13)
        .foregroundStyle(ShieldTheme.secondary(scheme))
        .fixedSize(horizontal: false, vertical: true)
        .padding(.top, ShieldTheme.s1)
    }
    .padding(ShieldTheme.s4)
    .exportCard(scheme)
    .accessibilityElement(children: .contain)
    .accessibilityLabel(strings.editor("editor_protection_check_title"))
    .accessibilityValue(statusText)
    .accessibilityIdentifier("export.verification.result")
  }

  private func row(_ icon: String, _ key: String, _ value: String?, _ ok: Bool) -> some View {
    ExportPrivacyScoreRow(
      scheme: scheme, icon: icon, label: LanguageManager.shared.editor(key), value: value, ok: ok)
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

/// What will be checked when the copy is made. Closed until someone wants the detail.
struct ExportVerificationPreflightPanel: View {
  let scheme: ColorScheme
  let totalRedactionCount: Int
  let visualObfuscationCount: Int
  let isPDF: Bool
  let language: AppLanguage
  @Binding var isExpanded: Bool
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    let strings = LanguageManager.shared
    let note = strings.editor(
      isPDF ? "editor_export_verification_pdf_note" : "editor_export_verification_image_note")
    VStack(alignment: .leading, spacing: ShieldTheme.s3) {
      Button {
        withAnimation(reduceMotion ? nil : ShieldMotion.state) { isExpanded.toggle() }
      } label: {
        HStack(spacing: ShieldTheme.s3) {
          Image(systemName: "checkmark.shield")
            .font(.system(size: 19, weight: .medium))
            .foregroundStyle(ShieldTheme.accentColor(scheme))
            .frame(minWidth: 28)
          VStack(alignment: .leading, spacing: 1) {
            Text(strings.editor("editor_export_verification_title"))
              .shieldFont(15, weight: .semibold)
              .foregroundStyle(ShieldTheme.primary(scheme))
            Text(note)
              .shieldFont(13)
              .foregroundStyle(ShieldTheme.secondary(scheme))
          }
          .multilineTextAlignment(.leading)
          Spacer(minLength: 0)
          Image(systemName: "chevron.down")
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(ShieldTheme.tertiary(scheme))
            .rotationEffect(.degrees(isExpanded ? 180 : 0))
        }
        .frame(minHeight: 44)
        .contentShape(.rect)
      }
      .buttonStyle(ScaleButtonStyle())
      .accessibilityElement(children: .ignore)
      .accessibilityAddTraits(.isButton)
      .accessibilityLabel(strings.editor("editor_export_verification_title"))
      .accessibilityValue(note)
      .accessibilityHint(strings.editor(isExpanded ? "editor_export_collapse_details" : "editor_export_show_details"))
      .accessibilityIdentifier("export.verification.details")

      if isExpanded {
        Divider().overlay(ShieldTheme.line(scheme))
        row(
          "scissors", "editor_export_redactions_applied",
          totalRedactionCount > 0 ? "\(totalRedactionCount)" : strings.editor("editor_export_none"),
          totalRedactionCount > 0)
        row(
          "doc.badge.minus", "editor_export_original_content_label",
          strings.editor("editor_export_original_content_value"))
        row(
          "eye.slash", "editor_export_visual_obfuscations_label",
          visualObfuscationCount > 0
            ? strings.editor("editor_export_visual_obfuscations_value", visualObfuscationCount)
            : strings.editor("editor_export_visual_obfuscations_none"))
        row(
          "checkmark.seal", "editor_export_pdf_checks_label",
          strings.editor(isPDF ? "editor_export_pdf_checks_value" : "editor_export_pdf_checks_not_applicable"))
        Text(strings.editor("editor_export_baked_note"))
          .shieldFont(13)
          .foregroundStyle(ShieldTheme.secondary(scheme))
          .fixedSize(horizontal: false, vertical: true)
      }
    }
    .padding(.horizontal, ShieldTheme.s4)
    .padding(.vertical, ShieldTheme.s3)
    .exportCard(scheme)
  }

  private func row(_ icon: String, _ key: String, _ value: String, _ ok: Bool = true) -> some View {
    ExportPrivacyScoreRow(
      scheme: scheme, icon: icon, label: LanguageManager.shared.editor(key), value: value, ok: ok)
  }
}

struct ExportPrivacyScoreRow: View {
  let scheme: ColorScheme
  let icon: String
  let label: String
  /// Without a value the row shows whether the check passed.
  let value: String?
  let ok: Bool

  var body: some View {
    HStack(alignment: .firstTextBaseline, spacing: ShieldTheme.s3) {
      Image(systemName: icon)
        .shieldFont(14, weight: .medium)
        .foregroundStyle(ok ? ShieldTheme.accentColor(scheme) : ShieldTheme.warning)
        .frame(minWidth: 24)
        .accessibilityHidden(true)
      Text(label)
        .shieldFont(14)
        .foregroundStyle(ShieldTheme.primary(scheme))
        .fixedSize(horizontal: false, vertical: true)
      Spacer(minLength: ShieldTheme.s2)
      if let value {
        Text(value)
          .shieldFont(14, weight: .semibold)
          .monospacedDigit()
          .multilineTextAlignment(.trailing)
          .foregroundStyle(ok ? ShieldTheme.secondary(scheme) : ShieldTheme.warning)
      } else {
        Image(systemName: ok ? "checkmark" : "exclamationmark.circle.fill")
          .shieldFont(14, weight: .bold)
          .foregroundStyle(ok ? ShieldTheme.success : ShieldTheme.warning)
          .accessibilityLabel(LanguageManager.shared.common(ok ? "common_yes" : "common_no"))
      }
    }
    .accessibilityElement(children: .combine)
  }
}
