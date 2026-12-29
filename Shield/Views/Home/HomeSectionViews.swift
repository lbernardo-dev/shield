import SwiftUI

/// The three ways to start, always within reach of the thumb.
struct HomeActionBar: View {
  let onScan: () -> Void
  let onPhotos: () -> Void
  let onFiles: () -> Void
  @Environment(\.colorScheme) private var scheme

  var body: some View {
    HStack(spacing: ShieldTheme.s2) {
      ShieldButton(
        label: LanguageManager.shared.home("home_primary_action"), icon: "camera.fill", action: onScan
      )
      .accessibilityIdentifier("home.primaryAction")
      shortcut("home_photos", icon: "photo.on.rectangle", identifier: "home.photos", action: onPhotos)
      shortcut("home_files", icon: "folder", identifier: "home.files", action: onFiles)
    }
    .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    .frame(maxWidth: 560)
    .padding(.horizontal, ShieldTheme.s4)
    .padding(.vertical, ShieldTheme.s2)
    .frame(maxWidth: .infinity)
    .bottomBarFade(scheme)
  }

  private func shortcut(
    _ key: String, icon: String, identifier: String, action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      Image(systemName: icon)
        .font(.system(size: 20, weight: .medium))
        .foregroundStyle(ShieldTheme.primary(scheme))
        .frame(width: 52, height: 50)
        .printedCard()
        .padding(.bottom, StampButtonStyle.depth)
    }
    .buttonStyle(ScaleButtonStyle())
    .accessibilityLabel(LanguageManager.shared.home(key))
    .accessibilityIdentifier(identifier)
  }
}

/// Start from what the copy is for, or prepare several documents at once.
struct HomePurposesSection: View {
  let scheme: ColorScheme
  let isPro: Bool
  let onSelect: (RedactionMode) -> Void
  let onBatch: () -> Void
  let onPaywall: () -> Void
  @AppStorage(OBGoal.defaultsKey) private var goal: OBGoal?
  @Environment(\.dynamicTypeSize) private var typeSize

  /// The answer given on first use comes first; the rest keep their order.
  private var modes: [RedactionMode] {
    let first = RedactionMode.allCases.filter { $0 == goal?.mode }
    return first + RedactionMode.allCases.filter { !first.contains($0) }
  }

  var body: some View {
    VStack(alignment: .leading, spacing: ShieldTheme.s3) {
      Text(LanguageManager.shared.home("home_purposes_title"))
        .shieldHeading(20)
        .foregroundStyle(ShieldTheme.primary(scheme))
        .accessibilityAddTraits(.isHeader)
        .padding(.horizontal, ShieldTheme.s4)
      ScrollView(.horizontal, showsIndicators: false) {
        HStack(spacing: ShieldTheme.s2) {
          ForEach(Array(modes.enumerated()), id: \.element) { index, mode in
            let locked = mode.requiresPro && !isPro
            tile(mode.localizedLabel, detail: mode.localizedSubtitle, icon: mode.icon, color: ShieldTheme.tab(index), locked: locked) {
              if locked {
                PremiumManager.recordFeatureGate(.professionalModes, trigger: .settingsUpgrade)
                onPaywall()
              } else {
                onSelect(mode)
              }
            }
            .accessibilityIdentifier("home.purpose.\(mode.rawValue)")
          }
        }
        .padding(.horizontal, ShieldTheme.s4)
      }
      // The system stretches it under the side bar of the open Duo.
      .clipped()
      batchRow
    }
  }

  private func tile(
    _ title: String, detail: String, icon: String, color: Color, locked: Bool, action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      VStack(alignment: .leading, spacing: ShieldTheme.s2) {
        HStack {
          Image(systemName: icon)
            .font(.system(size: 20, weight: .medium))
            .frame(height: 26)
          Spacer(minLength: 0)
          if locked { ProMark(scheme: scheme) }
        }
        VStack(alignment: .leading, spacing: 1) {
          Text(title)
            .shieldHeading(16)
          Text(detail)
            .shieldFont(13)
            .lineLimit(typeSize.isAccessibilitySize ? 4 : 2, reservesSpace: true)
        }
        .multilineTextAlignment(.leading)
      }
      .padding(ShieldTheme.s3)
      .frame(width: typeSize.isAccessibilitySize ? 260 : 150, alignment: .leading)
      .foregroundStyle(ShieldTheme.onTab)
      .printedCard(fill: color)
    }
    .buttonStyle(ScaleButtonStyle())
  }

  private var batchRow: some View {
    HomeRow(
      scheme: scheme, icon: "square.stack.3d.up",
      title: LanguageManager.shared.home("home_batch_protect"),
      detail: LanguageManager.shared.home("home_multi_page_processing"), locked: !isPro
    ) {
      if isPro {
        onBatch()
      } else {
        PremiumManager.recordFeatureGate(.batchProcessing, trigger: .settingsUpgrade)
        onPaywall()
      }
    }
    .accessibilityIdentifier("home.quickModes.batch")
    .printedCard()
    .padding(.horizontal, ShieldTheme.s4)
  }
}

/// Where the documents live: counts, Vault and cloud.
struct HomeSpaceSection: View {
  let scheme: ColorScheme
  let isPro: Bool
  let documents: [DocumentItem]
  let cloudStatus: (text: String, color: Color)
  let deliveredCount: Int
  let onDeliveredCopies: () -> Void
  let onVault: () -> Void
  let onICloud: () -> Void
  let onProviders: () -> Void
  let onMetric: (HomeLibraryMetric) -> Void
  @Environment(\.dynamicTypeSize) private var typeSize

  var body: some View {
    VStack(alignment: .leading, spacing: ShieldTheme.s3) {
      Text(LanguageManager.shared.home("home_library_summary"))
        .shieldHeading(20)
        .foregroundStyle(ShieldTheme.primary(scheme))
        .accessibilityAddTraits(.isHeader)
      VStack(spacing: 0) {
        let layout = typeSize.isAccessibilitySize
          ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(alignment: .top, spacing: 0))
        layout {
          ForEach(HomeLibraryMetric.allCases, id: \.self) { metric($0) }
        }
        .padding(.vertical, ShieldTheme.s2)
        divider
        HomeRow(
          scheme: scheme, icon: "lock.rectangle.stack",
          title: LanguageManager.shared.home("home_vault"),
          detail: LanguageManager.shared.home("home_secure_storage_faceid"), action: onVault
        )
        .accessibilityIdentifier("home.vault")
        divider
        HomeRow(
          scheme: scheme, icon: "tray.full",
          title: LanguageManager.shared.vault("copies_title"),
          detail: deliveredCount == 0
            ? LanguageManager.shared.vault("copies_home_empty")
            : LanguageManager.shared.vault("copies_home_count", deliveredCount),
          action: onDeliveredCopies
        )
        .accessibilityIdentifier("home.deliveredCopies")
        divider
        HomeRow(
          scheme: scheme, icon: "icloud", title: "iCloud", detail: cloudStatus.text,
          detailColor: isPro ? cloudStatus.color : nil, locked: !isPro, action: onICloud
        )
        .accessibilityIdentifier("home.icloud")
        divider
        HomeRow(
          scheme: scheme, icon: "externaldrive.badge.icloud",
          title: LanguageManager.shared.home("home_cloud_import"),
          detail: LanguageManager.shared.home("home_cloud_import_providers"),
          locked: false, action: onProviders
        )
        .accessibilityIdentifier("home.cloudImport")
      }
      .printedCard()
    }
    .padding(.horizontal, ShieldTheme.s4)
  }

  private var divider: some View {
    Divider().overlay(ShieldTheme.line(scheme)).padding(.leading, 60)
  }

  private func metric(_ metric: HomeLibraryMetric) -> some View {
    let count = documents.count(where: metric.includes)
    let name = LanguageManager.shared.home(metric.localizationKey)
    let layout = typeSize.isAccessibilitySize
      ? AnyLayout(HStackLayout(spacing: ShieldTheme.s3)) : AnyLayout(VStackLayout(spacing: 2))
    return Button {
      guard count > 0 else { return }
      onMetric(metric)
    } label: {
      layout {
        Text(count, format: .number)
          .shieldHeading(22)
          .monospacedDigit()
          .foregroundStyle(ShieldTheme.primary(scheme))
          .contentTransition(.numericText())
        Text(name)
          .shieldFont(12)
          .foregroundStyle(ShieldTheme.secondary(scheme))
          .multilineTextAlignment(typeSize.isAccessibilitySize ? .leading : .center)
          .fixedSize(horizontal: false, vertical: true)
      }
      .padding(.horizontal, 4)
      .frame(maxWidth: .infinity, minHeight: 60, alignment: typeSize.isAccessibilitySize ? .leading : .top)
      .padding(.horizontal, typeSize.isAccessibilitySize ? ShieldTheme.s3 : 0)
      .contentShape(.rect)
    }
    .buttonStyle(ScaleButtonStyle())
    .accessibilityElement(children: .ignore)
    .accessibilityAddTraits(count > 0 ? .isButton : .isStaticText)
    .accessibilityLabel(name)
    .accessibilityValue(count.formatted())
    .accessibilityHint(count > 0 ? LanguageManager.shared.home("home_metric_open_hint") : "")
    .accessibilityIdentifier("home.metric.\(metric.rawValue)")
  }
}

/// A destination in a grouped card.
struct HomeRow: View {
  let scheme: ColorScheme
  let icon: String
  let title: String
  let detail: String
  var detailColor: Color?
  var locked = false
  let action: () -> Void

  var body: some View {
    Button(action: action) {
      HStack(spacing: ShieldTheme.s3) {
        Image(systemName: icon)
          .font(.system(size: 19, weight: .medium))
          .foregroundStyle(ShieldTheme.accentColor(scheme))
          .frame(width: 32)
        VStack(alignment: .leading, spacing: 1) {
          Text(title)
            .shieldFont(16, weight: .semibold)
            .foregroundStyle(ShieldTheme.primary(scheme))
          Text(detail)
            .shieldFont(13)
            .foregroundStyle(detailColor ?? ShieldTheme.secondary(scheme))
        }
        .multilineTextAlignment(.leading)
        Spacer(minLength: 0)
        if locked {
          ProMark(scheme: scheme)
        } else {
          Image(systemName: "chevron.right")
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(ShieldTheme.tertiary(scheme))
        }
      }
      .padding(.horizontal, ShieldTheme.s4)
      .padding(.vertical, ShieldTheme.s2)
      .frame(minHeight: 60)
      .contentShape(.rect)
    }
    .buttonStyle(ScaleButtonStyle())
  }
}

/// Marks what belongs to MaskID Pro. The same everywhere.
struct ProMark: View {
  let scheme: ColorScheme

  var body: some View {
    Text(LanguageManager.shared.common("common_pro"))
      .shieldFont(11, weight: .bold)
      .foregroundStyle(ShieldTheme.onHighlight)
      .padding(.horizontal, 7)
      .padding(.vertical, 3)
      .background(ShieldTheme.highlight, in: .rect(cornerRadius: ShieldTheme.rXS))
      .overlay {
        RoundedRectangle(cornerRadius: ShieldTheme.rXS).strokeBorder(ShieldTheme.onHighlight, lineWidth: 1)
      }
      .fixedSize()
  }
}
