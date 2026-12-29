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
                .background(ShieldTheme.pageBackground(scheme).ignoresSafeArea())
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
                        .shieldHeading(28)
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
    let onFinish: () -> Void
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
                    if showsResult { onFinish() } else { setResult(true) }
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
        .printedCard()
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
                        .frame(minWidth: 28)
                        .accessibilityHidden(true)
                }
                Text(label)
                    .shieldFont(16, weight: .medium)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: ShieldTheme.s2)
                Image(systemName: isSelected ? "checkmark.square" : "square")
                    .shieldFont(20, weight: .medium)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 54)
            .foregroundStyle(isSelected ? ShieldTheme.onHighlight : ShieldTheme.primary(scheme))
            .printedCard(fill: isSelected ? ShieldTheme.highlight : nil)
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
