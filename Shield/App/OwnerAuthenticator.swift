import LocalAuthentication

/// Proves that the person holding the device is its owner. Failing Face ID never leads to
/// creating a new PIN: it leads to the existing PIN or to the device passcode.
enum OwnerAuthenticator {
  enum Route: Equatable { case biometricsThenPIN, pin, deviceOwner, nothingConfigured }
  enum Outcome: Equatable { case success, cancelled, needsPIN, nothingConfigured }

  static func route(hasPIN: Bool, canUseBiometrics: Bool, canUseDevicePasscode: Bool) -> Route {
    if hasPIN { return canUseBiometrics ? .biometricsThenPIN : .pin }
    return canUseDevicePasscode ? .deviceOwner : .nothingConfigured
  }

  /// Nothing on this device can tell the person apart yet, so the Vault needs its PIN.
  static var needsPIN: Bool {
    let context = LAContext()
    return route(
      hasPIN: PINManager.hasPIN, canUseBiometrics: false,
      canUseDevicePasscode: context.canEvaluatePolicy(.deviceOwnerAuthentication, error: nil)
    ) == .nothingConfigured
  }

  static func authenticate(reason: String) async -> Outcome {
    let context = LAContext()
    let route = route(
      hasPIN: PINManager.hasPIN,
      canUseBiometrics: context.canEvaluatePolicy(
        .deviceOwnerAuthenticationWithBiometrics, error: nil),
      canUseDevicePasscode: context.canEvaluatePolicy(.deviceOwnerAuthentication, error: nil)
    )
    switch route {
    case .pin: return .needsPIN
    case .nothingConfigured: return .nothingConfigured
    case .biometricsThenPIN:
      context.localizedFallbackTitle = LanguageManager.shared.vault("vault_use_pin")
      return await evaluate(
        .deviceOwnerAuthenticationWithBiometrics, in: context, reason: reason, onFailure: .needsPIN)
    case .deviceOwner:
      return await evaluate(
        .deviceOwnerAuthentication, in: context, reason: reason, onFailure: .cancelled)
    }
  }

  private static func evaluate(
    _ policy: LAPolicy, in context: LAContext, reason: String, onFailure: Outcome
  ) async -> Outcome {
    do {
      return try await context.evaluatePolicy(policy, localizedReason: reason)
        ? .success : onFailure
    } catch let error as LAError
      where [.userCancel, .systemCancel, .appCancel].contains(error.code)
    {
      return .cancelled
    } catch {
      return onFailure
    }
  }
}
