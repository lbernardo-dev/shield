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
        .foregroundStyle(ShieldTheme.accentColor(scheme))
        .frame(width: 52, height: 52)
        .background(ShieldTheme.cardBackground(scheme), in: .rect(cornerRadius: 14))
        .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(ShieldTheme.line(scheme)) }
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
        .shieldFont(20, weight: .bold)
        .foregroundStyle(ShieldTheme.primary(scheme))
        .accessibilityAddTraits(.isHeader)
        .padding(.horizontal, ShieldTheme.s4)
      ScrollView(.horizontal, showsIndicators: false) {
        HStack(spacing: ShieldTheme.s2) {
          ForEach(modes) { mode in
            let locked = mode.requiresPro && !isPro
            tile(mode.localizedLabel, detail: mode.localizedSubtitle, icon: mode.icon, locked: locked) {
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
      batchRow
    }
  }

  private func tile(
    _ title: String, detail: String, icon: String, locked: Bool, action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      VStack(alignment: .leading, spacing: ShieldTheme.s2) {
        HStack {
          Image(systemName: icon)
            .font(.system(size: 20, weight: .medium))
            .foregroundStyle(ShieldTheme.accentColor(scheme))
            .frame(height: 26)
          Spacer(minLength: 0)
          if locked { ProMark(scheme: scheme) }
        }
        VStack(alignment: .leading, spacing: 1) {
          Text(title)
            .shieldFont(15, weight: .semibold)
            .foregroundStyle(ShieldTheme.primary(scheme))
          Text(detail)
            .shieldFont(13)
            .foregroundStyle(ShieldTheme.secondary(scheme))
            .lineLimit(typeSize.isAccessibilitySize ? 4 : 2, reservesSpace: true)
        }
        .multilineTextAlignment(.leading)
      }
      .padding(ShieldTheme.s3)
      .frame(width: typeSize.isAccessibilitySize ? 260 : 150, alignment: .leading)
      .background(ShieldTheme.cardBackground(scheme), in: .rect(cornerRadius: 18))
      .overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(ShieldTheme.line(scheme)) }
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
    .background(ShieldTheme.cardBackground(scheme), in: .rect(cornerRadius: 18))
    .overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(ShieldTheme.line(scheme)) }
    .padding(.horizontal, ShieldTheme.s4)
  }
}

/// Where the documents live: counts, Vault and cloud.
struct HomeSpaceSection: View {
  let scheme: ColorScheme
  let isPro: Bool
  let documents: [DocumentItem]
  let cloudStatus: (text: String, color: Color)
  let onVault: () -> Void
  let onICloud: () -> Void
  let onProviders: () -> Void
  let onMetric: (HomeLibraryMetric) -> Void
  @Environment(\.dynamicTypeSize) private var typeSize

  var body: some View {
    VStack(alignment: .leading, spacing: ShieldTheme.s3) {
      Text(LanguageManager.shared.home("home_library_summary"))
        .shieldFont(20, weight: .bold)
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
          scheme: scheme, icon: "icloud", title: "iCloud", detail: cloudStatus.text,
          detailColor: isPro ? cloudStatus.color : nil, locked: !isPro, action: onICloud
        )
        .accessibilityIdentifier("home.icloud")
        divider
        HomeRow(
          scheme: scheme, icon: "externaldrive.badge.icloud",
          title: LanguageManager.shared.home("home_cloud_import"),
          detail: ExternalStorageProvider.allCases.map(\.displayName).formatted(.list(type: .and, width: .narrow)),
          locked: !isPro, action: onProviders
        )
        .accessibilityIdentifier("home.cloudImport")
      }
      .background(ShieldTheme.cardBackground(scheme), in: .rect(cornerRadius: 20))
      .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(ShieldTheme.line(scheme)) }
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
          .shieldFont(22, weight: .bold)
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
      .foregroundStyle(ShieldTheme.accentColor(scheme))
      .padding(.horizontal, 7)
      .padding(.vertical, 3)
      .background(ShieldTheme.accentDim(scheme), in: Capsule())
      .fixedSize()
  }
}
