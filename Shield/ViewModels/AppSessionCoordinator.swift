import Combine
import LocalAuthentication
import SwiftUI

@MainActor
final class AppSessionCoordinator: ObservableObject {
  static let installedKey = "shield.installed"
  private static let biometricPreferenceKey = "shield.biometric"
  private let autoLockTimestampKey = "shield.autoLock.backgroundTimestamp"
  private static let userActivityTimestampKey = "shield.autoLock.lastActivity"
  private static var lastActivityWrite: TimeInterval = 0
  private let userDefaults: UserDefaults

  @Published var isOnboarded: Bool {
    didSet {
      userDefaults.set(isOnboarded, forKey: "shield.onboarded")
    }
  }

  @Published var isAuthenticated: Bool = false {
    didSet {
      if isAuthenticated {
        Self.markUserActivity(force: true)
      }
    }
  }

  private var inactivityCheckCancellable: AnyCancellable?
  private var currentScenePhase: ScenePhase = .active
  private let bypassAutoLockForAutomation: Bool
  private var sessionIsActive = true

  init(userDefaults: UserDefaults = .standard) {
    self.userDefaults = userDefaults
    bypassAutoLockForAutomation = ProcessInfo.processInfo.arguments.contains("-aso-screenshots")
    isOnboarded = userDefaults.bool(forKey: "shield.onboarded")

    let hasInstalled = userDefaults.bool(forKey: Self.installedKey)
    let migrationEvidenceKey = "shield.access.preMigrationInstallEvidence"
    if userDefaults.object(forKey: migrationEvidenceKey) == nil {
      let hasPriorUse =
        hasInstalled
        || isOnboarded
        || userDefaults.integer(forKey: PremiumManager.processedDocumentsKey) > 0
      userDefaults.set(hasPriorUse, forKey: migrationEvidenceKey)
    }
    if !hasInstalled {
      userDefaults.set(true, forKey: Self.installedKey)
      if !isOnboarded {
        PINManager.clear()
        userDefaults.removeObject(forKey: "shield.biometric")
        userDefaults.removeObject(forKey: "shield.pin_configured")
      }
    }

    if userDefaults.object(forKey: "shield.autoLock") == nil {
      userDefaults.set(1, forKey: "shield.autoLock")
    }

    isAuthenticated = Self.shouldStartAuthenticated(
      isOnboarded: isOnboarded,
      hasPIN: PINManager.hasPIN,
      biometricEnabled: Self.biometricPreference(in: userDefaults),
      biometricsAvailable: Self.deviceSupportsBiometrics(in: userDefaults)
    )

    Self.markUserActivity(force: true)
    startInactivityMonitoring()
    ReviewFeedbackCoordinator.shared.track(.appLaunched)
    ReviewFeedbackCoordinator.shared.track(.sessionStarted)
  }

  static func shouldStartAuthenticated(
    isOnboarded: Bool,
    hasPIN: Bool,
    biometricEnabled: Bool,
    biometricsAvailable: Bool
  ) -> Bool {
    isOnboarded
      && !requiresWorkspaceAuthentication(
        hasPIN: hasPIN,
        biometricEnabled: biometricEnabled,
        biometricsAvailable: biometricsAvailable
      )
  }

  static func requiresWorkspaceAuthentication(
    hasPIN: Bool,
    biometricEnabled: Bool,
    biometricsAvailable: Bool
  ) -> Bool {
    hasPIN || (biometricEnabled && biometricsAvailable)
  }

  private static func biometricPreference(in userDefaults: UserDefaults) -> Bool {
    userDefaults.object(forKey: biometricPreferenceKey) as? Bool ?? true
  }

  /// Too many failed faces, or Face ID switched off for MaskID in iOS Settings, must not open
  /// the workspace: the device passcode still protects it.
  private static func deviceSupportsBiometrics(in userDefaults: UserDefaults) -> Bool {
    let context = LAContext()
    var error: NSError?
    if context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) {
      return true
    }
    if error?.code == LAError.biometryLockout.rawValue { return true }
    let isExplicitlyEnabled = userDefaults.object(forKey: biometricPreferenceKey) as? Bool ?? true
    return isExplicitlyEnabled && context.canEvaluatePolicy(.deviceOwnerAuthentication, error: nil)
  }

  /// Locks now, whatever the auto-lock setting says, as long as there is a way back in.
  func lock() {
    guard !bypassAutoLockForAutomation, isOnboarded, isAuthenticated else { return }
    guard PINManager.hasPIN || LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: nil)
    else { return }
    isAuthenticated = false
  }

  private var hasUsableWorkspaceAuthentication: Bool {
    Self.requiresWorkspaceAuthentication(
      hasPIN: PINManager.hasPIN,
      biometricEnabled: Self.biometricPreference(in: userDefaults),
      biometricsAvailable: Self.deviceSupportsBiometrics(in: userDefaults)
    )
  }

  static var lastActivity: Date { Date(timeIntervalSince1970: lastActivityWrite) }

  static func markUserActivity(force: Bool = false) {
    let now = Date().timeIntervalSince1970
    if !force && now - lastActivityWrite < 1.0 {
      return
    }

    lastActivityWrite = now
    UserDefaults.standard.set(now, forKey: userActivityTimestampKey)
  }

  func completeSuccessfulUnlock() {
    isAuthenticated = true
    userDefaults.removeObject(forKey: autoLockTimestampKey)
    Self.markUserActivity(force: true)
  }

  func handleScenePhaseChange(_ phase: ScenePhase) {
    currentScenePhase = phase

    switch phase {
    case .active:
      applyAutoLockIfNeededOnResume()
      Self.markUserActivity(force: true)
      if !sessionIsActive {
        sessionIsActive = true
        ReviewFeedbackCoordinator.shared.track(.sessionStarted)
      }
    case .background:
      markBackgroundTimestampAndLockIfImmediate()
      if sessionIsActive {
        sessionIsActive = false
        ReviewFeedbackCoordinator.shared.track(.sessionEnded)
      }
    case .inactive:
      break
    @unknown default:
      break
    }
  }

  private func markBackgroundTimestampAndLockIfImmediate() {
    guard !bypassAutoLockForAutomation else { return }
    userDefaults.set(Date().timeIntervalSince1970, forKey: autoLockTimestampKey)

    guard isOnboarded, isAuthenticated, hasUsableWorkspaceAuthentication else { return }
    if autoLockDelaySeconds == 0 {
      isAuthenticated = false
    }
  }

  private func applyAutoLockIfNeededOnResume() {
    guard !bypassAutoLockForAutomation else {
      Self.markUserActivity(force: true)
      return
    }
    guard isOnboarded, isAuthenticated, hasUsableWorkspaceAuthentication else { return }
    guard let delay = autoLockDelaySeconds else { return }
    guard delay > 0 else {
      Self.markUserActivity(force: true)
      return
    }

    let backgroundTimestamp = userDefaults.double(forKey: autoLockTimestampKey)
    guard backgroundTimestamp > 0 else { return }
    userDefaults.removeObject(forKey: autoLockTimestampKey)

    let elapsed = Date().timeIntervalSince1970 - backgroundTimestamp
    if elapsed >= delay {
      isAuthenticated = false
    } else {
      Self.markUserActivity(force: true)
    }
  }

  private var autoLockDelaySeconds: TimeInterval? {
    let idx = userDefaults.integer(forKey: "shield.autoLock")
    switch idx {
    case 0: return 0
    case 1: return 60
    case 2: return 5 * 60
    case 3: return 15 * 60
    case 4: return nil
    default: return 0
    }
  }

  private func startInactivityMonitoring() {
    inactivityCheckCancellable = Timer.publish(every: 15, on: .main, in: .common)
      .autoconnect()
      .sink { [weak self] _ in
        self?.applyForegroundInactivityLockIfNeeded()
      }
  }

  private func applyForegroundInactivityLockIfNeeded() {
    guard !bypassAutoLockForAutomation else { return }
    guard currentScenePhase == .active else { return }
    guard isOnboarded, isAuthenticated, hasUsableWorkspaceAuthentication else { return }
    guard let delay = autoLockDelaySeconds else { return }
    guard delay > 0 else { return }

    let lastActivity = userDefaults.double(forKey: Self.userActivityTimestampKey)
    guard lastActivity > 0 else { return }

    let elapsed = Date().timeIntervalSince1970 - lastActivity
    if elapsed >= delay {
      isAuthenticated = false
    }
  }
}
