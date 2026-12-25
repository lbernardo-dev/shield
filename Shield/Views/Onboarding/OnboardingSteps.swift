import LocalAuthentication
import SwiftUI

/// Content that scrolls when the text is large, with the action always within reach below.
private struct OBStep<Content: View, Action: View>: View {
    @Environment(\.colorScheme) private var scheme
    @ViewBuilder let content: Content
    @ViewBuilder let action: Action

    var body: some View {
        ScrollView {
            VStack(spacing: ShieldTheme.s6) { content }
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, ShieldTheme.s5)
                .padding(.vertical, ShieldTheme.s4)
        }
        .scrollBounceBehavior(.basedOnSize)
        .defaultScrollAnchor(.center, for: .alignment)
        .safeAreaInset(edge: .bottom) {
            action
                .frame(maxWidth: 520)
                .padding(.horizontal, ShieldTheme.s5)
                .padding(.vertical, ShieldTheme.s3)
                .frame(maxWidth: .infinity)
                .background(ShieldTheme.premiumBackground(scheme)[1].ignoresSafeArea())
        }
    }
}

private struct OBTitle: View {
    @Environment(\.colorScheme) private var scheme
    let title: String
    let subtitle: String

    var body: some View {
        let titleLines = LanguageManager.shared.onboarding(title).components(separatedBy: "\n")
        let subtitleLines = LanguageManager.shared.onboarding(subtitle).components(separatedBy: "\n")
        VStack(spacing: ShieldTheme.s2) {
            VStack(spacing: 2) {
                ForEach(Array(titleLines.enumerated()), id: \.offset) { _, line in
                    Text(line)
                        .shieldFont(28, weight: .heavy)
                        .foregroundStyle(ShieldTheme.primary(scheme))
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(titleLines.joined(separator: " "))
            .accessibilityAddTraits(.isHeader)

            VStack(spacing: 2) {
                ForEach(Array(subtitleLines.enumerated()), id: \.offset) { _, line in
                    Text(line)
                        .shieldFont(16)
                        .foregroundStyle(ShieldTheme.secondary(scheme))
                }
            }
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }
}

// MARK: - Welcome

struct OBWelcomeView: View {
    @Environment(\.colorScheme) private var scheme
    @ObservedObject var state: OnboardingState

    var body: some View {
        OBStep {
            CharacterSpot(mood: .greeting, size: 210) {
                MaskIDIdentityMark(size: 150, presentation: .staticMark, treatment: .hero)
            }
            OBTitle(title: "onboarding_welcome_title", subtitle: "onboarding_welcome_subtitle")
            Label(LanguageManager.shared.onboarding("onboarding_welcome_privacy"), systemImage: "lock.shield.fill")
                .shieldFont(14, weight: .medium)
                .foregroundStyle(ShieldTheme.secondary(scheme))
                .fixedSize(horizontal: false, vertical: true)
        } action: {
            ShieldButton(
                label: LanguageManager.shared.onboarding("onboarding_welcome_cta"), height: 54, action: state.next
            )
            .accessibilityIdentifier("onboarding.welcome.continue")
        }
    }
}

// MARK: - Goal

struct OBGoalView: View {
    @EnvironmentObject private var appState: AppState
    @ObservedObject var state: OnboardingState

    var body: some View {
        OBStep {
            OBTitle(title: "onboarding_goal_title", subtitle: "onboarding_goal_subtitle")
            VStack(spacing: ShieldTheme.s3) {
                ForEach(OBGoal.allCases) { goal in
                    OBSelectRow(
                        icon: goal.icon,
                        label: goal.label(lang: appState.language),
                        isSelected: state.selectedGoal == goal
                    ) { state.selectedGoal = goal }
                        .accessibilityIdentifier("onboarding.goal.\(goal.rawValue)")
                }
            }
        } action: {
            ShieldButton(
                label: LanguageManager.shared.onboarding("onboarding_continue"), height: 54, action: state.next
            )
            .disabled(state.selectedGoal == nil)
            .accessibilityIdentifier("onboarding.goal.continue")
        }
        .sensoryFeedback(.selection, trigger: state.selectedGoal) { _, _ in ShieldHaptics.isEnabled }
    }
}

// MARK: - Demo

/// One sample document from start to finish: what people cover is exactly what the result shows covered.
struct OBDemoView: View {
    @ObservedObject var state: OnboardingState
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var covered: Set<String> = []
    @State private var showsResult = false

    private var strings: LanguageManager { .shared }

    var body: some View {
        OBStep {
            if showsResult {
                CharacterSpot(mood: .clear, size: 120) { EmptyView() }
                OBTitle(title: "onboarding_demo_result_title", subtitle: "onboarding_demo_result_subtitle")
            } else {
                OBTitle(title: "onboarding_demo_title", subtitle: "onboarding_demo_subtitle")
            }
            sampleDocument
            Text(status)
                .shieldFont(15, weight: .semibold)
                .foregroundStyle(covered.isEmpty ? ShieldTheme.secondary(scheme) : ShieldTheme.success)
                .multilineTextAlignment(.center)
                .accessibilityIdentifier("onboarding.demo.status")
        } action: {
            VStack(spacing: ShieldTheme.s2) {
                ShieldButton(
                    label: strings.onboarding(showsResult ? "onboarding_demo_result_cta" : "onboarding_demo_see_result"),
                    height: 54
                ) {
                    if showsResult { state.next() } else { setResult(true) }
                }
                .disabled(covered.isEmpty)
                .accessibilityIdentifier(showsResult ? "onboarding.demo.continue" : "onboarding.demo.showResult")
                if showsResult {
                    Button(strings.onboarding("onboarding_demo_try_again")) { setResult(false) }
                        .shieldFont(15, weight: .semibold)
                        .foregroundStyle(ShieldTheme.accentColor(scheme))
                        .frame(minWidth: 44, minHeight: 44)
                }
            }
        }
        .sensoryFeedback(.selection, trigger: covered) { _, _ in ShieldHaptics.isEnabled }
        .sensoryFeedback(.success, trigger: showsResult) { _, shown in shown && ShieldHaptics.isEnabled }
    }

    private var status: String {
        switch covered.count {
        case 0: strings.onboarding("onboarding_demo_instruction")
        case 1: strings.onboarding("onboarding_demo_count_one")
        default: strings.onboarding("onboarding_demo_result_count", covered.count)
        }
    }

    private func setResult(_ shown: Bool) {
        withAnimation(reduceMotion ? nil : ShieldMotion.state) { showsResult = shown }
    }

    private var sampleDocument: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(strings.onboarding("onboarding_demo_sample_country"))
                .shieldFont(13, weight: .bold)
                .foregroundStyle(ShieldTheme.secondary(scheme))
                .padding(ShieldTheme.s4)
            Divider()
            HStack(alignment: .top, spacing: ShieldTheme.s4) {
                field("photo", label: strings.onboarding("onboarding_demo_field_photo")) {
                    Image(systemName: "person.fill")
                        .font(.system(size: 34))
                        .foregroundStyle(ShieldTheme.secondary(scheme))
                        .frame(width: 80, height: 100)
                        .background(ShieldTheme.rowBackground(scheme))
                        .overlay { if covered.contains("photo") { Color.black } }
                        .clipShape(.rect(cornerRadius: ShieldTheme.rSM))
                }
                VStack(alignment: .leading, spacing: ShieldTheme.s1) {
                    textField("name", label: "onboarding_demo_name_label", value: "onboarding_demo_sample_name")
                    textField("dob", label: "onboarding_demo_field_dob", value: "onboarding_demo_sample_dob")
                    textField("docnum", label: "onboarding_demo_field_doc_num", value: "onboarding_demo_sample_doc_num")
                }
            }
            .padding(ShieldTheme.s4)
            Divider()
            textField("address", label: "onboarding_demo_field_address", value: "onboarding_demo_address_value")
                .padding(.horizontal, ShieldTheme.s4)
                .padding(.vertical, ShieldTheme.s2)
        }
        .background(ShieldTheme.cardBackground(scheme), in: .rect(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(ShieldTheme.line(scheme)))
    }

    private func textField(_ id: String, label: String, value: String) -> some View {
        field(id, label: strings.onboarding(label), value: strings.onboarding(value)) {
            VStack(alignment: .leading, spacing: 2) {
                Text(strings.onboarding(label).localizedUppercase)
                    .shieldFont(11, weight: .bold)
                    .foregroundStyle(ShieldTheme.secondary(scheme))
                Text(strings.onboarding(value))
                    .shieldFont(15, weight: .medium)
                    .foregroundStyle(ShieldTheme.primary(scheme))
                    .overlay { if covered.contains(id) { Color.black.padding(.horizontal, -3) } }
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        }
    }

    private func field(
        _ id: String, label: String, value: String = "", @ViewBuilder content: () -> some View
    ) -> some View {
        Button {
            if covered.remove(id) == nil { covered.insert(id) }
        } label: {
            content().contentShape(.rect)
        }
        .buttonStyle(.plain)
        .allowsHitTesting(!showsResult)
        .accessibilityLabel(label)
        .accessibilityValue(covered.contains(id) ? strings.onboarding("onboarding_demo_field_hidden") : value)
        .accessibilityIdentifier("onboarding.demo.field.\(id)")
    }
}

// MARK: - Optional PIN

struct OBSecuritySetupView: View {
    @Environment(\.colorScheme) private var scheme
    let onComplete: () -> Void

    @State private var pin = ""
    @State private var confirmPin = ""
    @State private var step = 0 // 0 = enter, 1 = confirm
    @State private var errorMsg = ""

    private var biometryType: LABiometryType {
        let context = LAContext()
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil) else {
            return .none
        }
        return context.biometryType
    }

    private var hasBiometrics: Bool { biometryType != .none }

    private var biometryIcon: String {
        switch biometryType {
        case .touchID: "touchid"
        case .opticID: "opticid"
        default: "faceid"
        }
    }

    var body: some View {
        OBStep {
            OBTitle(title: "onboarding_security_title", subtitle: "onboarding_security_subtitle")
            VStack(spacing: ShieldTheme.s3) {
                Text(LanguageManager.shared.onboarding(
                    step == 0 ? "onboarding_security_enter_pin" : "onboarding_security_confirm_pin"))
                    .shieldFont(16, weight: .bold)
                    .foregroundStyle(ShieldTheme.accentColor(scheme))
                HStack(spacing: 12) {
                    ForEach(0..<6, id: \.self) { index in
                        Circle()
                            .fill(index < currentPin.count ? ShieldTheme.accentColor(scheme) : ShieldTheme.rowBackground(scheme))
                            .frame(width: 16, height: 16)
                            .overlay(Circle().stroke(ShieldTheme.secondary(scheme), lineWidth: 1))
                    }
                }
                .frame(minWidth: 44, minHeight: 44)
                .background(Color.primary.opacity(0.001))
                .contentShape(.rect)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(LanguageManager.shared.onboarding("onboarding_security_digits", currentPin.count))
                if !errorMsg.isEmpty {
                    Text(errorMsg)
                        .shieldFont(14, weight: .semibold)
                        .foregroundStyle(ShieldTheme.danger)
                } else if hasBiometrics {
                    Label(LanguageManager.shared.onboarding("onboarding_security_faceid_prompt"), systemImage: biometryIcon)
                        .shieldFont(14)
                        .foregroundStyle(ShieldTheme.secondary(scheme))
                }
            }
            .multilineTextAlignment(.center)
            PINNumpad(onDigit: handleDigit, onDelete: handleDelete)
        } action: {
            Button(action: skipPIN) {
                Text(LanguageManager.shared.onboarding("onboarding_security_skip"))
                    .shieldFont(16, weight: .semibold)
                    .foregroundStyle(ShieldTheme.accentColor(scheme))
                    .frame(maxWidth: .infinity, minHeight: 48)
            }
            .accessibilityIdentifier("onboarding.security.skip")
        }
        .sensoryFeedback(.selection, trigger: currentPin.count) { _, _ in ShieldHaptics.isEnabled }
        .onChange(of: errorMsg) { _, message in
            if !message.isEmpty { AccessibilityNotification.Announcement(message).post() }
        }
    }

    private var currentPin: String { step == 0 ? pin : confirmPin }

    private func handleDigit(_ d: String) {
        guard currentPin.count < 6 else { return }
        errorMsg = ""
        if step == 0 {
            pin += d
        } else {
            confirmPin += d
        }
        if currentPin.count == 6 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { advance() }
        }
    }

    private func handleDelete() {
        if step == 0 {
            if !pin.isEmpty { pin.removeLast() }
        } else {
            if !confirmPin.isEmpty { confirmPin.removeLast() }
        }
    }

    private func advance() {
        if step == 0 {
            withAnimation(.easeInOut(duration: 0.2)) {
                step = 1
            }
        } else {
            if pin == confirmPin {
                let chosen = pin
                Task {
                    let saved = await Task.detached(priority: .userInitiated) {
                        PINManager.save(pin: chosen)
                    }.value
                    guard saved else {
                        errorMsg = LanguageManager.shared.vault("vault_pin_save_failed")
                        pin = ""
                        confirmPin = ""
                        step = 0
                        return
                    }
                    UserDefaults.standard.set(true, forKey: "shield.pin_configured")
                    AppState.trackEvent("onboarding_pin_configured")

                    if hasBiometrics {
                        enableBiometricsAndProceed()
                    } else {
                        onComplete()
                    }
                }
            } else {
                withAnimation(.easeInOut(duration: 0.2)) {
                    errorMsg = LanguageManager.shared.onboarding("onboarding_security_mismatch")
                    pin = ""
                    confirmPin = ""
                    step = 0
                }
            }
        }
    }

    private func enableBiometricsAndProceed() {
        let ctx = LAContext()
        ctx.evaluatePolicy(
            .deviceOwnerAuthenticationWithBiometrics,
            localizedReason: LanguageManager.shared.auth("lock_reason")
        ) { success, _ in
            DispatchQueue.main.async {
                UserDefaults.standard.set(success, forKey: "shield.biometric")
                onComplete()
            }
        }
    }

    private func skipPIN() {
        AppState.trackEvent("onboarding_pin_skipped")
        onComplete()
    }
}

private struct OBSelectRow: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.colorScheme) private var scheme
    let icon: String
    let label: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                if !typeSize.isAccessibilitySize {
                    Image(systemName: icon)
                        .shieldFont(18, weight: .medium)
                        .foregroundStyle(ShieldTheme.accentColor(scheme))
                        .frame(minWidth: 28)
                        .accessibilityHidden(true)
                }
                Text(label)
                    .shieldFont(16, weight: .medium)
                    .foregroundStyle(ShieldTheme.primary(scheme))
                    .multilineTextAlignment(.leading)
                Spacer(minLength: ShieldTheme.s2)
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .shieldFont(18)
                    .foregroundStyle(isSelected ? ShieldTheme.accentColor(scheme) : ShieldTheme.secondary(scheme))
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 54)
            .background(
                isSelected ? ShieldTheme.accentDim(scheme) : ShieldTheme.cardBackground(scheme),
                in: .rect(cornerRadius: 14)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(isSelected ? ShieldTheme.accentColor(scheme) : ShieldTheme.line(scheme))
            )
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
