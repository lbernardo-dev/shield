import SwiftUI
import UIKit

/// What must cover the whole app, sheets and full-screen covers included.
enum SecurityOverlayContent: Equatable {
  case none, privacy, lock
  case vaultPIN(VaultPINPrompt)
}

/// Shows the lock, the app-switcher cover and the Vault PIN in a window of their own. Whatever
/// was open underneath stays exactly as it was: page, masks and unsaved text.
struct SecurityOverlay: UIViewRepresentable {
  let content: SecurityOverlayContent
  let appState: AppState
  let seasonalThemes: SeasonalThemeCoordinator
  @Binding var notice: String?

  func makeCoordinator() -> Coordinator { Coordinator() }

  func makeUIView(context: Context) -> SceneAnchor {
    let view = SceneAnchor()
    view.onWindow = { [coordinator = context.coordinator] window in
      coordinator.attach(to: window)
    }
    return view
  }

  func updateUIView(_ view: SceneAnchor, context: Context) {
    let environment = context.environment
    let requestedScheme = appState.requestedScheme
    let interfaceStyle: UIUserInterfaceStyle = switch requestedScheme {
    case .dark: .dark
    case .light: .light
    case nil: .unspecified
    @unknown default: .unspecified
    }
    context.coordinator.interfaceStyle = interfaceStyle
    context.coordinator.show(content) {
      AnyView(
        SecurityOverlayView(content: content)
          .environmentObject(appState)
          .environmentObject(seasonalThemes)
          .environment(LanguageManager.shared)
          .environment(\.locale, Locale(identifier: LanguageManager.shared.current.rawValue))
          .environment(\.scenePhase, environment.scenePhase)
          .environment(\.reduceDecorativeEffects, environment.reduceDecorativeEffects)
          .preferredColorScheme(requestedScheme)
      )
    }
    if let notice {
      context.coordinator.enqueueNotice(notice) {
        self.notice = nil
      }
    }
  }

  static func dismantleUIView(_ view: SceneAnchor, coordinator: Coordinator) {
    coordinator.hide()
  }

  final class SceneAnchor: UIView {
    var onWindow: ((UIWindow) -> Void)?
    override func didMoveToWindow() {
      super.didMoveToWindow()
      if let window { onWindow?(window) }
    }
  }

  @MainActor final class Coordinator {
    private weak var appWindow: UIWindow?
    private var overlay: UIWindow?
    private var shown = SecurityOverlayContent.none
    private var pending: (SecurityOverlayContent, () -> AnyView)?
    private var pendingNotice: (message: String, onPresented: () -> Void)?
    var interfaceStyle: UIUserInterfaceStyle = .unspecified {
      didSet { overlay?.overrideUserInterfaceStyle = interfaceStyle }
    }

    func attach(to window: UIWindow) {
      guard appWindow !== window else { return }
      appWindow = window
      window.addGestureRecognizer(ActivityRecognizer())
      if let pending { show(pending.0, view: pending.1) }
    }

    func enqueueNotice(_ message: String, onPresented: @escaping () -> Void) {
      DispatchQueue.main.async { [weak self] in
        guard let self else { return }
        if self.present(message) {
          self.pendingNotice = nil
          onPresented()
        } else {
          self.pendingNotice = (message, onPresented)
        }
      }
    }

    func show(_ content: SecurityOverlayContent, view: @escaping () -> AnyView) {
      guard let appWindow, let scene = appWindow.windowScene else {
        pending = (content, view)
        return
      }
      pending = nil
      guard content != .none else { return hide() }
      if content == shown, let host = overlay?.rootViewController as? UIHostingController<AnyView> {
        overlay?.overrideUserInterfaceStyle = interfaceStyle
        host.rootView = view()
        return
      }
      hide(flushNotice: false)
      shown = content
      let window = UIWindow(windowScene: scene)
      window.overrideUserInterfaceStyle = interfaceStyle
      window.windowLevel = .alert + 1
      window.rootViewController = UIHostingController(rootView: view())
      window.accessibilityViewIsModal = true
      overlay = window
      if content == .privacy {
        window.isHidden = false
      } else {
        appWindow.endEditing(true)
        window.makeKeyAndVisible()
        UIAccessibility.post(notification: .screenChanged, argument: nil)
      }
    }

    func hide(flushNotice: Bool = true) {
      guard overlay != nil else { return }
      let wasKey = overlay?.isKeyWindow == true
      overlay?.isHidden = true
      overlay = nil
      shown = .none
      if wasKey { appWindow?.makeKey() }
      if flushNotice, let pendingNotice, present(pendingNotice.message) {
        self.pendingNotice = nil
        pendingNotice.onPresented()
      }
    }

    /// `false` while there is no screen able to show it, so the message is kept.
    func present(_ message: String) -> Bool {
      guard overlay == nil, var top = appWindow?.rootViewController else { return false }
      while let next = top.presentedViewController, !next.isBeingDismissed { top = next }
      guard !(top is UIAlertController) else { return false }
      let alert = UIAlertController(title: message, message: nil, preferredStyle: .alert)
      alert.overrideUserInterfaceStyle = interfaceStyle
      alert.addAction(
        UIAlertAction(title: LanguageManager.shared.common("common_ok"), style: .default))
      top.present(alert, animated: true)
      return true
    }
  }

  /// Any touch counts as activity for the auto-lock. It never recognizes, so it never interferes.
  private final class ActivityRecognizer: UIGestureRecognizer {
    init() {
      super.init(target: nil, action: nil)
      cancelsTouchesInView = false
      delaysTouchesBegan = false
      delaysTouchesEnded = false
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
      AppState.markUserActivity()
      state = .failed
    }
  }
}

private struct SecurityOverlayView: View {
  @EnvironmentObject private var appState: AppState
  let content: SecurityOverlayContent

  private var isPINPresented: Binding<Bool> {
    Binding(get: { true }, set: { if !$0 { appState.resolveVaultPIN(false) } })
  }

  var body: some View {
    switch content {
    case .none: EmptyView()
    case .privacy: PrivacySnapshotShield()
    case .lock: LockScreenView()
    case .vaultPIN(.enter):
      PINEntryView(isPresented: isPINPresented) { appState.resolveVaultPIN(true) }
    case .vaultPIN(.create):
      PINSetupView(isPresented: isPINPresented) { appState.resolveVaultPIN(true) }
    }
  }
}

/// Shown in place of the library when its file cannot be read.
struct LibraryRecoveryView: View {
  @EnvironmentObject private var appState: AppState
  @Environment(\.colorScheme) private var scheme
  @State private var confirmsRecovery = false
  let issue: LibraryIssue

  private var strings: LanguageManager { .shared }

  private var message: String {
    if issue.kind == .missingKey { return strings.home("home_library_missing_key_message") }
    return issue.recoverableCount > 0
      ? strings.home("home_library_partial_message", issue.recoverableCount)
      : strings.home("home_library_unreadable_message")
  }

  var body: some View {
    ScrollView {
      VStack(spacing: ShieldTheme.s4) {
        CharacterSpot(mood: .apology, size: 130, isSerious: true) {
          Image(systemName: issue.kind == .missingKey ? "key.slash" : "externaldrive.badge.exclamationmark")
            .shieldFont(44, weight: .semibold)
            .foregroundStyle(ShieldTheme.accentColor(scheme))
            .accessibilityHidden(true)
        }
        Text(strings.home("home_library_unreadable_title"))
          .shieldFont(24, weight: .heavy)
          .foregroundStyle(ShieldTheme.primary(scheme))
        Text(message)
          .shieldFont(15)
          .foregroundStyle(ShieldTheme.secondary(scheme))
        ShieldButton(
          label: strings.home("home_library_retry"), icon: "arrow.clockwise", height: 52
        ) { appState.retryLoadingLibrary() }
        .accessibilityIdentifier("library.recovery.retry")
        Button {
          confirmsRecovery = true
        } label: {
          Text(
            issue.recoverableCount > 0
              ? strings.home("home_library_recover", issue.recoverableCount)
              : strings.home("home_library_start_new")
          )
          .shieldFont(15, weight: .semibold)
          .frame(minWidth: 44, minHeight: 44)
          .contentShape(.rect)
        }
        .accessibilityIdentifier("library.recovery.continue")
      }
      .multilineTextAlignment(.center)
      .frame(maxWidth: 560)
      .padding(ShieldTheme.s5)
      .frame(maxWidth: .infinity)
    }
    .defaultScrollAnchor(.center)
    .background(ShieldTheme.pageBackground(scheme).ignoresSafeArea())
    .confirmationDialog(
      strings.home("home_library_continue_title"), isPresented: $confirmsRecovery,
      titleVisibility: .visible
    ) {
      Button(strings.home("home_library_continue_action")) { appState.recoverLibrary() }
      Button(strings.common("common_cancel"), role: .cancel) {}
    } message: {
      Text(strings.home("home_library_continue_message"))
    }
  }
}
