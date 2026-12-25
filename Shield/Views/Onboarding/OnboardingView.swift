import LocalAuthentication
import SwiftUI

// MARK: - LockScreenView

struct LockScreenView: View {
  var isBlockedBySplash: Bool = false
  @EnvironmentObject var appState: AppState
  @Environment(\.scenePhase) private var scenePhase
  @Environment(\.colorScheme) private var scheme
  @State private var isAuthenticating = false
  @State private var verified = false
  @State private var showPINEntry = false
  @State private var didTriggerAutoBiometric = false

  private var biometricEnabled: Bool {
    if UserDefaults.standard.object(forKey: "shield.biometric") != nil {
      return UserDefaults.standard.bool(forKey: "shield.biometric")
    }
    return hasBiometrics
  }

  private var hasBiometrics: Bool {
    let ctx = LAContext()
    var err: NSError?
    return ctx.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &err)
  }

  var body: some View {
    ZStack {
      lockBackground
        .ignoresSafeArea()

      GeometryReader { proxy in
        lockContent(in: proxy)
          .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
      }
    }
    .preferredColorScheme(appState.requestedScheme)
    .fullScreenCover(isPresented: $showPINEntry) {
      PINEntryView(isPresented: $showPINEntry) {
        withAnimation(.easeInOut(duration: 0.2)) {
          appState.completeSuccessfulUnlock()
        }
      }.environmentObject(appState)
    }
    .onAppear {
      autoPromptIfNeeded()
    }
    .onChange(of: scenePhase) { _, newPhase in
      if newPhase == .active {
        autoPromptIfNeeded()
      }
    }
    .onChange(of: isBlockedBySplash) { _, blocked in
      if !blocked {
        autoPromptIfNeeded()
      }
    }
  }

  @ViewBuilder
  private func lockContent(in proxy: GeometryProxy) -> some View {
    // Duo reserves an asymmetric strip for system controls. Recenter the
    // lock identity and primary action on the full display axis while
    // keeping the action inside the app's safe, tappable width.
    let centerOffset = (proxy.safeAreaInsets.trailing - proxy.safeAreaInsets.leading) / 2
    let centeredActionWidth = min(296, proxy.size.width)

    lockContentBody(centerOffset: centerOffset, centeredActionWidth: centeredActionWidth)
      .frame(width: proxy.size.width, height: proxy.size.height)
      .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
  }

  private func lockContentBody(centerOffset: CGFloat, centeredActionWidth: CGFloat) -> some View {
    VStack(spacing: ShieldTheme.s4) {
      ScrollView {
        VStack(spacing: ShieldTheme.s5) {
          identityMark(size: 200)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(LanguageManager.shared.common("common_app_name"))
            .accessibilityAddTraits(.isImage)
            .accessibilityIdentifier("lock.identityMark")

          VStack(spacing: ShieldTheme.s2) {
            Text(LanguageManager.shared.auth("lock_access_title"))
              .shieldFont(26, weight: .bold)
              .foregroundStyle(ShieldTheme.primary(scheme))
              .accessibilityAddTraits(.isHeader)
              .accessibilityIdentifier("lock.title")
            Text(LanguageManager.shared.auth("lock_verify_subtitle"))
              .shieldFont(16)
              .foregroundStyle(ShieldTheme.secondary(scheme))
          }
          .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
      }
      .scrollBounceBehavior(.basedOnSize)
      .defaultScrollAnchor(.center, for: .alignment)
      .frame(maxWidth: min(480, centeredActionWidth))
      .offset(x: centerOffset)

      lockActions
        .frame(width: centeredActionWidth)
        .offset(x: centerOffset)
        .padding(.bottom, ShieldTheme.s5)
    }
  }

  private func identityMark(size: CGFloat) -> some View {
    ZStack(alignment: .bottomTrailing) {
      CharacterSpot(mood: verified ? .greeting : isAuthenticating ? .listening : .resting, size: size) {
        MaskIDIdentityMark(
          size: size,
          presentation: .staticMark,
          treatment: .hero,
          isEmphasized: isAuthenticating
        )
      }

      if verified {
        Image(systemName: "checkmark.circle.fill")
          .shieldFont(28, weight: .bold)
          .foregroundStyle(ShieldTheme.success, ShieldTheme.cardBackground(scheme))
          .contentTransition(.symbolEffect(.replace))
          .accessibilityHidden(true)
      }
    }
  }

  private var lockActions: some View {
    VStack(spacing: ShieldTheme.s2) {
      ShieldButton(
        label: isAuthenticating ? LanguageManager.shared.auth("lock_verifying") : primaryUnlockTitle,
        icon: primaryUnlockIcon,
        height: 54,
        isLoading: isAuthenticating,
        action: primaryUnlockAction
      )
      .accessibilityIdentifier("lock.primaryUnlock")

      if showsSecondaryPINButton {
        Button {
          showPINEntry = true
        } label: {
          Text(LanguageManager.shared.auth("lock_use_pin"))
            .shieldFont(16, weight: .semibold)
            .foregroundStyle(ShieldTheme.accentColor(scheme))
            .frame(maxWidth: .infinity, minHeight: 48)
            .contentShape(.rect)
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityIdentifier("lock.secondaryPIN")
      }
    }
  }

  private var primaryUnlockTitle: String {
    if biometricEnabled && hasBiometrics {
      return LanguageManager.shared.auth("lock_unlock_faceid")
    }
    if PINManager.hasPIN {
      return LanguageManager.shared.auth("lock_unlock_pin")
    }
    return LanguageManager.shared.auth("lock_use_passcode")
  }

  private var primaryUnlockIcon: String {
    if biometricEnabled && hasBiometrics {
      return "faceid"
    }
    if PINManager.hasPIN {
      return "number.square.fill"
    }
    return "key.fill"
  }

  private func primaryUnlockAction() {
    if PINManager.hasPIN && !(biometricEnabled && hasBiometrics) {
      showPINEntry = true
    } else {
      authenticate()
    }
  }

  private var showsSecondaryPINButton: Bool {
    PINManager.hasPIN && biometricEnabled && hasBiometrics
  }

  private var lockBackground: some View {
    ZStack {
      if ShieldTheme.activeThemeID == .halloween2026 {
        SeasonalThemeBackdrop()
      } else if scheme == .dark {
        RadialGradient(
          colors: [
            Color(hex: "071E36"),
            Color(hex: "030E1B"),
            Color(hex: "01050A"),
          ],
          center: .center,
          startRadius: 30,
          endRadius: 460
        )
      } else {
        RadialGradient(
          colors: [
            Color(hex: "E0F2FE"),
            Color(hex: "F0F7FF"),
            Color(hex: "FFFFFF"),
          ],
          center: .center,
          startRadius: 30,
          endRadius: 460
        )
      }
    }
  }

  private func authenticate() {
    guard !isAuthenticating, !appState.isAuthenticated else { return }
    isAuthenticating = true
    Task { @MainActor in
      let outcome = await OwnerAuthenticator.authenticate(
        reason: LanguageManager.shared.auth("lock_reason"))
      isAuthenticating = false
      switch outcome {
      case .success, .nothingConfigured:
        // Nothing configured: the device has no passcode and MaskID no PIN, the same case in
        // which the app opens without a lock at launch.
        verified = true
        withAnimation(.easeInOut(duration: 0.2)) { appState.completeSuccessfulUnlock() }
      case .needsPIN:
        showPINEntry = true
      case .cancelled:
        break
      }
    }
  }

  private func autoPromptIfNeeded() {
    #if DEBUG
      guard !ASOScreenshotMode.isEnabled else { return }
    #endif
    guard !isBlockedBySplash else { return }
    guard !didTriggerAutoBiometric else { return }
    guard !appState.isAuthenticated else { return }
    guard scenePhase == .active else { return }
    guard biometricEnabled, hasBiometrics else { return }
    guard !showPINEntry, !isAuthenticating else { return }

    didTriggerAutoBiometric = true
    Task {
      // Give the lock UI time to settle before presenting Face ID.
      try? await Task.sleep(nanoseconds: 350_000_000)
      if !appState.isAuthenticated, scenePhase == .active, !isAuthenticating, !isBlockedBySplash {
        authenticate()
      }
    }
  }
}
