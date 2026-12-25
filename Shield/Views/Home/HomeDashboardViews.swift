import SwiftUI

enum HomeLibraryMetric: String, CaseIterable {
  case documents
  case redacted
  case vaulted
  case watermarked

  var localizationKey: String {
    switch self {
    case .documents: "home_metric_documents"
    case .redacted: "home_metric_redacted"
    case .vaulted: "home_metric_vault"
    case .watermarked: "home_metric_watermarked"
    }
  }

  var icon: String {
    switch self {
    case .documents: "doc.text.fill"
    case .redacted: "rectangle.slash"
    case .vaulted: "lock.fill"
    case .watermarked: "drop.halffull"
    }
  }

  func includes(_ document: DocumentItem) -> Bool {
    switch self {
    case .documents: true
    case .redacted: document.redactionCount > 0 || document.totalRedactionCount > 0
    case .vaulted: document.isVaulted
    case .watermarked:
      document.watermark?.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
    }
  }
}

struct HomeToolbarBrandLabel: View {
  let scheme: ColorScheme
  let isHalloween: Bool

  var body: some View {
    horizontalBrand
  }

  private var horizontalBrand: some View {
    HStack(spacing: 9) {
      MaskIDIdentityMark(size: 36, presentation: .staticMark, treatment: .compact)
      Text(LanguageManager.shared.common("common_app_name"))
        .shieldFont(22, weight: .heavy)
        .foregroundStyle(ShieldTheme.primary(scheme))
        .lineLimit(1)
        .fixedSize(horizontal: true, vertical: false)
      if isHalloween {
        Text("🎃")
          .font(.system(size: 16))
          .accessibilityHidden(true)
      }
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(LanguageManager.shared.common("common_app_name"))
    .accessibilityIdentifier("home.toolbar.brand")
    .fixedSize(horizontal: true, vertical: false)
  }
}

struct HomeProfileToolbarButton: View {
  let scheme: ColorScheme
  let onToggleLanguage: () -> Void
  let onToggleScheme: () -> Void
  let onOpenSettings: () -> Void

  @EnvironmentObject private var appState: AppState
  @ObservedObject private var profileManager = UserProfileManager.shared
  @State private var showProfileSheet = false

  private var isHalloween: Bool {
    ShieldTheme.activeThemeID == .halloween2026 && scheme == .dark
  }

  var body: some View {
    Button {
      showProfileSheet = true
    } label: {
      avatar
        .contentShape(Circle())
    }
    .buttonStyle(ScaleButtonStyle())
    .accessibilityLabel(LanguageManager.shared.settings("settings_profile_title"))
    .accessibilityHint(LanguageManager.shared.home("home_account_menu_hint"))
    .accessibilityIdentifier("home.toolbar.profile")
    .contextMenu {
      Button(action: { showProfileSheet = true }) {
        Label(
          LanguageManager.shared.settings("settings_profile_title"),
          systemImage: "person.crop.circle")
      }

      Button(action: onToggleLanguage) {
        Label(
          LanguageManager.shared.settings("settings_language"), systemImage: "character.book.closed"
        )
      }

      Button(action: onToggleScheme) {
        Label(
          LanguageManager.shared.settings("settings_dark_mode"),
          systemImage: scheme == .dark ? "sun.max.fill" : "moon.fill")
      }

      Button(action: onOpenSettings) {
        Label(LanguageManager.shared.common("common_tab_settings"), systemImage: "gearshape")
      }
    }
    .sheet(isPresented: $showProfileSheet) {
      UserProfileView()
        .environmentObject(appState)
    }
  }

  private var avatar: some View {
    Group {
      if #available(iOS 27.1, *) {
        DuoAdaptiveHomeProfileAvatar(
          image: profileManager.avatarImage,
          initials: profileManager.profile.initials,
          hasProfileData: profileManager.profile.hasData,
          scheme: scheme,
          isHalloween: isHalloween
        )
      } else {
        HomeProfileAvatar(
          image: profileManager.avatarImage,
          initials: profileManager.profile.initials,
          hasProfileData: profileManager.profile.hasData,
          scheme: scheme,
          isHalloween: isHalloween,
          diameter: 40
        )
      }
    }
    .contentShape(Circle())
    .accessibilityHidden(true)
  }
}

private struct HomeProfileAvatar: View {
  let image: UIImage?
  let initials: String
  let hasProfileData: Bool
  let scheme: ColorScheme
  let isHalloween: Bool
  let diameter: CGFloat

  private var gradientColors: [Color] {
    isHalloween
      ? [Color(hex: "4A2657"), Color(hex: "231433")]
      : [ShieldTheme.accent(scheme), Color(hex: "0077B6")]
  }

  private var ringColor: Color {
    isHalloween ? Color(hex: "F97316") : ShieldTheme.accent(scheme)
  }

  var body: some View {
    ZStack {
      Circle()
        .fill(
          LinearGradient(colors: gradientColors, startPoint: .topLeading, endPoint: .bottomTrailing)
        )

      // Keep a recognizable fallback under photos so transparent or
      // partially decoded avatar images never turn the toolbar action blank.
      if hasProfileData && !initials.isEmpty {
        Text(initials)
          .font(.system(size: diameter * 0.34, weight: .bold, design: .rounded))
          .foregroundStyle(.white)
      } else {
        Image(systemName: "person.fill")
          .font(.system(size: diameter * 0.44, weight: .semibold))
          .symbolRenderingMode(.monochrome)
          .foregroundStyle(.white)
      }

      if let image {
        Image(uiImage: image)
          .resizable()
          .scaledToFill()
          .frame(width: diameter - 4, height: diameter - 4)
          .clipShape(Circle())
      }
    }
    .frame(width: diameter, height: diameter)
    .clipShape(Circle())
    .overlay(Circle().stroke(ringColor.opacity(isHalloween ? 0.9 : 0.85), lineWidth: 2))
  }
}

@available(iOS 27.1, *)
private struct DuoAdaptiveHomeProfileAvatar: View {
  let image: UIImage?
  let initials: String
  let hasProfileData: Bool
  let scheme: ColorScheme
  let isHalloween: Bool

  @Environment(\.toolbarVerticalEdge) private var toolbarVerticalEdge

  var body: some View {
    HomeProfileAvatar(
      image: image,
      initials: initials,
      hasProfileData: hasProfileData,
      scheme: scheme,
      isHalloween: isHalloween,
      diameter: toolbarVerticalEdge == nil ? 40 : 54
    )
  }
}
