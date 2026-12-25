import SwiftUI

// MARK: - OBGoal

enum OBGoal: String, CaseIterable, Identifiable {
  case rental, work, vehicle, banking, travel, other
  var id: String { rawValue }

  static let defaultsKey = "shield.onboarding.goal"

  var icon: String {
    switch self {
    case .rental: "house"
    case .work: "briefcase"
    case .vehicle: "car"
    case .banking: "building.columns"
    case .travel: "airplane"
    case .other: "doc.text"
    }
  }

  /// The purpose Home offers first to someone who gave this answer.
  var mode: RedactionMode? {
    switch self {
    case .rental: .rental
    case .work: .job
    case .vehicle: .verify
    case .banking: .banking
    case .travel: .travel
    case .other: nil
    }
  }

  func label(lang: AppLanguage) -> String {
    switch self {
    case .rental:
      return LanguageManager.shared.t("onboarding_goal_rental", table: "Onboarding", language: lang)
    case .work:
      return LanguageManager.shared.t("onboarding_goal_work", table: "Onboarding", language: lang)
    case .vehicle:
      return LanguageManager.shared.t(
        "onboarding_goal_vehicle", table: "Onboarding", language: lang)
    case .banking:
      return LanguageManager.shared.t(
        "onboarding_goal_banking", table: "Onboarding", language: lang)
    case .travel:
      return LanguageManager.shared.t("onboarding_goal_travel", table: "Onboarding", language: lang)
    case .other:
      return LanguageManager.shared.t("onboarding_goal_other", table: "Onboarding", language: lang)
    }
  }
}

// MARK: - OnboardingState

@MainActor
final class OnboardingState: ObservableObject {
  @Published var currentStep: Int = 0
  @Published var selectedGoal: OBGoal? = nil

  // Four first-run moments: promise, purpose goal, interactive review demo, optional local security.
  let totalSteps = 4

  var progress: Double { Double(currentStep) / Double(totalSteps - 1) }
  var showTopBar: Bool { true }

  init() {
    #if DEBUG
      let args = ProcessInfo.processInfo.arguments
      if let idx = args.firstIndex(of: "-onboarding-step"), args.indices.contains(idx + 1),
        let step = Int(args[idx + 1])
      {
        currentStep = max(0, min(totalSteps - 1, step))
      }
    #endif
  }

  func next() {
    guard currentStep < totalSteps - 1 else { return }
    withAnimation(.snappy(duration: 0.32, extraBounce: 0.04)) { currentStep += 1 }
  }

  func previous() {
    guard currentStep > 0 else { return }
    withAnimation(.snappy(duration: 0.32, extraBounce: 0.04)) { currentStep -= 1 }
  }

  func persistAnswers() {
    let ud = UserDefaults.standard
    if let goal = selectedGoal {
      ud.set(goal.rawValue, forKey: OBGoal.defaultsKey)
    }
  }
}
