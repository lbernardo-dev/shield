import SwiftUI

// MARK: - AppTab

enum AppTab: Int, CaseIterable, Identifiable, Hashable {
  case library
  case gallery
  case vault
  case settings
  case capture

  static var navigationCases: [AppTab] {
    [.library, .gallery, .vault]
  }

  var id: Int { rawValue }

  func label(lang: AppLanguage) -> String {
    switch self {
    case .library:
      return LanguageManager.shared.t("common_tab_docs", table: "Common", language: lang)
    case .gallery:
      return LanguageManager.shared.t("common_tab_styles", table: "Common", language: lang)
    case .vault:
      return LanguageManager.shared.t("common_tab_vault", table: "Common", language: lang)
    case .settings:
      return LanguageManager.shared.t("common_tab_settings", table: "Common", language: lang)
    case .capture: return LanguageManager.shared.t("capture_scan_document", table: "Capture", language: lang)
    }
  }

  var icon: String {
    if ShieldTheme.activeThemeID == .halloween2026 {
      switch self {
      case .library: return "scroll"
      case .gallery: return "wand.and.stars"
      case .vault: return "lock.shield"
      case .settings: return "slider.horizontal.3"
      case .capture: return "camera.viewfinder"
      }
    }
    switch self {
    case .library: return "doc.on.doc"
    case .gallery: return "square.grid.2x2"
    case .vault: return "lock.rectangle.stack"
    case .settings: return "gearshape"
    case .capture: return "camera.viewfinder"
    }
  }

  var filledIcon: String {
    if ShieldTheme.activeThemeID == .halloween2026 {
      switch self {
      case .library: return "scroll.fill"
      case .gallery: return "wand.and.stars"
      case .vault: return "lock.shield.fill"
      case .settings: return "slider.horizontal.3"
      case .capture: return "camera.viewfinder"
      }
    }
    switch self {
    case .library: return "doc.on.doc.fill"
    case .gallery: return "square.grid.2x2.fill"
    case .vault: return "lock.rectangle.stack.fill"
    case .settings: return "gearshape.fill"
    case .capture: return "camera.viewfinder"
    }
  }
}

// MARK: - ShieldTabBar

struct ShieldTabBar: View {
  @Binding var selected: AppTab
  let lang: AppLanguage
  @Environment(\.colorScheme) var scheme
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    ZStack(alignment: .bottom) {
      // Background bar spanning into safe area
      VStack(spacing: 0) {
        Rectangle()
          .fill(ShieldTheme.line(scheme))
          .frame(height: 0.5)
        Rectangle()
          .fill(ShieldTheme.cardBackground(scheme))
      }
      .frame(height: 52)

      // Tabs
      HStack(spacing: 0) {
        tabItem(.library)
        tabItem(.gallery)
        prominentVaultTabItem
      }
      .frame(height: 52)
      .padding(.horizontal, 8)
    }
    .frame(height: 70, alignment: .bottom)
    .background(
      ShieldTheme.cardBackground(scheme)
        .ignoresSafeArea(edges: .bottom)
        .padding(.top, 18)
    )
  }
}

extension ShieldTabBar {
  @ViewBuilder
  private func tabItem(_ tab: AppTab) -> some View {
    let isActive = selected == tab
    Button {
      withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.15)) { selected = tab }
    } label: {
      VStack(spacing: 1.5) {
        Image(systemName: isActive ? tab.filledIcon : tab.icon)
          .font(.system(size: 18, weight: isActive ? .semibold : .regular))
          .foregroundStyle(isActive ? ShieldTheme.accentColor(scheme) : ShieldTheme.tertiary(scheme))
          .scaleEffect(isActive && !reduceMotion ? 1.05 : 1)
          .animation(reduceMotion ? nil : .spring(response: 0.25), value: isActive)
        if !dynamicTypeSize.isAccessibilitySize {
          Text(tab.label(lang: lang))
            .shieldFont(10, weight: isActive ? .bold : .medium)
            .foregroundStyle(isActive ? ShieldTheme.accentColor(scheme) : ShieldTheme.tertiary(scheme))
            .lineLimit(1)
        }
      }
      .frame(maxWidth: .infinity, minHeight: ShieldTheme.minimumTapTarget)
    }
    .buttonStyle(.plain)
    .accessibilityLabel(tab.label(lang: lang))
    .accessibilityValue(isActive ? LanguageManager.shared.common("common_selected") : "")
    .accessibilityAddTraits(isActive ? .isSelected : [])
    .accessibilityShowsLargeContentViewer {
      Label(tab.label(lang: lang), systemImage: tab.icon)
    }
    .accessibilityIdentifier("tab.\(tab.rawValue)")
  }

  private var prominentVaultTabItem: some View {
    let isActive = selected == .vault
    let sealRed = ShieldTheme.sealRed
    return Button {
      withAnimation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.75)) { selected = .vault }
    } label: {
      VStack(spacing: 2) {
        ZStack {
          Circle()
            .fill(sealRed)
            .frame(width: 46, height: 46)
            .overlay(
              Circle()
                .strokeBorder(
                  isActive ? Color.white.opacity(0.85) : Color.white.opacity(0.28),
                  lineWidth: isActive ? 2 : 1
                )
            )
            .shadow(color: sealRed.opacity(isActive ? 0.42 : 0.24), radius: isActive ? 8 : 4, y: 2)

          Image(systemName: isActive ? AppTab.vault.filledIcon : AppTab.vault.icon)
            .font(.system(size: 19, weight: .semibold))
            .foregroundStyle(.white)
        }
        .scaleEffect(isActive && !reduceMotion ? 1.06 : 1)
        .offset(y: -6)

        if !dynamicTypeSize.isAccessibilitySize {
          Text(AppTab.vault.label(lang: lang))
            .shieldFont(10, weight: isActive ? .bold : .medium)
            .foregroundStyle(isActive ? ShieldTheme.danger : ShieldTheme.tertiary(scheme))
            .lineLimit(1)
            .offset(y: -4)
        }
      }
      .frame(maxWidth: .infinity, minHeight: ShieldTheme.minimumTapTarget)
    }
    .buttonStyle(.plain)
    .accessibilityLabel(AppTab.vault.label(lang: lang))
    .accessibilityValue(isActive ? LanguageManager.shared.common("common_selected") : "")
    .accessibilityAddTraits(isActive ? .isSelected : [])
    .accessibilityShowsLargeContentViewer {
      Label(AppTab.vault.label(lang: lang), systemImage: AppTab.vault.icon)
    }
    .accessibilityIdentifier("tab.\(AppTab.vault.rawValue)")
  }
}
