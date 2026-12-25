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
    case .capture: return LanguageManager.shared.capture("capture_scan_document")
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
      withAnimation(.easeInOut(duration: 0.15)) { selected = tab }
    } label: {
      VStack(spacing: 1.5) {
        Image(systemName: isActive ? tab.filledIcon : tab.icon)
          .font(.system(size: 18, weight: isActive ? .semibold : .regular))
          .foregroundStyle(isActive ? ShieldTheme.accentColor(scheme) : ShieldTheme.tertiary(scheme))
          .scaleEffect(isActive ? 1.05 : 1)
          .animation(.spring(response: 0.25), value: isActive)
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
    .accessibilityIdentifier("tab.\(tab.rawValue)")
  }

  private var prominentVaultTabItem: some View {
    let isActive = selected == .vault
    let vaultColor = Color(hex: "7C3AED")
    return Button {
      withAnimation(.spring(response: 0.28, dampingFraction: 0.75)) { selected = .vault }
    } label: {
      VStack(spacing: 2) {
        ZStack {
          Circle()
            .stroke(vaultColor.opacity(isActive ? 0.35 : 0.15), lineWidth: 3)
            .frame(width: 48, height: 48)

          Circle()
            .fill(
              LinearGradient(
                colors: [
                  Color(hex: "8B5CF6"),
                  vaultColor,
                  Color(hex: "5B21B6"),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
              )
            )
            .frame(width: 44, height: 44)
            .overlay(
              Circle()
                .stroke(Color.white.opacity(isActive ? 0.5 : 0.25), lineWidth: 1.2)
            )
            .shadow(
              color: vaultColor.opacity(isActive ? 0.7 : 0.35), radius: isActive ? 10 : 5, y: 2)

          Image(systemName: isActive ? "lock.rectangle.stack.fill" : "lock.rectangle.stack")
            .font(.system(size: 20, weight: .bold))
            .foregroundStyle(.white)
        }
        .offset(y: -8)

        if !dynamicTypeSize.isAccessibilitySize {
          Text(AppTab.vault.label(lang: lang))
            .shieldFont(10, weight: isActive ? .heavy : .semibold)
            .foregroundStyle(isActive ? vaultColor : Color(hex: "A78BFA").opacity(0.85))
            .lineLimit(1)
            .offset(y: -6)
        }
      }
      .frame(maxWidth: .infinity, minHeight: ShieldTheme.minimumTapTarget)
    }
    .buttonStyle(.plain)
    .accessibilityLabel(AppTab.vault.label(lang: lang))
    .accessibilityValue(isActive ? LanguageManager.shared.common("common_selected") : "")
    .accessibilityAddTraits(isActive ? .isSelected : [])
    .accessibilityIdentifier("tab.\(AppTab.vault.rawValue)")
  }
}
