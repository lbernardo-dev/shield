import SwiftUI

/// Clean MaskID brand mark without legacy neon halos, orbital rings, or laser sweeps.
struct MaskIDIdentityMark: View {
    enum Presentation {
        case animatedOnce
        case animatedLoop
        case staticMark
    }

    enum Treatment {
        case splash
        case hero
        case feature
        case card
        case compact
    }

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.reduceDecorativeEffects) private var reduceDecorativeEffects
    @State private var hasAppeared = false

    let size: CGFloat
    var presentation: Presentation = .animatedOnce
    var treatment: Treatment = .hero
    var isEmphasized = false
    var icon: AppIconOption? = nil
    var onAnimationFinished: ((Bool) -> Void)?

    private var shouldReduceMotion: Bool { reduceMotion || reduceDecorativeEffects }

    private var resolvedIcon: AppIconOption {
        icon ?? ShieldTheme.activeThemeID.icon
    }

    var body: some View {
        let markSize = resolvedMarkSize
        let cornerRadius = markSize * (treatment == .compact ? 0.24 : 0.225)

        resolvedIcon.image
            .resizable()
            .scaledToFill()
            .frame(width: markSize, height: markSize)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        ShieldTheme.line(scheme).opacity(scheme == .dark ? 0.65 : 0.55),
                        lineWidth: treatment == .compact ? 0.75 : 1
                    )
            }
            .shadow(
                color: Color.black.opacity(scheme == .dark ? 0.40 : 0.14),
                radius: shadowRadius,
                y: shadowRadius * 0.35
            )
            .frame(width: size, height: size)
            .scaleEffect(isEmphasized && !shouldReduceMotion ? 1.04 : 1)
            .scaleEffect(usesEntranceMotion && !hasAppeared ? 0.94 : 1)
            .opacity(usesEntranceMotion && !hasAppeared ? 0 : 1)
            .animation(
                shouldReduceMotion ? nil : .spring(response: 0.46, dampingFraction: 0.84),
                value: hasAppeared
            )
            .animation(shouldReduceMotion ? nil : .smooth(duration: 0.22), value: isEmphasized)
            .onAppear {
                hasAppeared = true
                if presentation == .animatedOnce {
                    if shouldReduceMotion {
                        onAnimationFinished?(true)
                    } else {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
                            onAnimationFinished?(true)
                        }
                    }
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private var usesEntranceMotion: Bool {
        treatment == .splash || treatment == .hero || treatment == .feature
    }

    private var resolvedMarkSize: CGFloat {
        switch treatment {
        case .splash:
            min(156, size * 0.58)
        case .hero:
            size * 0.82
        case .feature:
            size * 0.88
        case .card, .compact:
            size
        }
    }

    private var shadowRadius: CGFloat {
        switch treatment {
        case .splash, .hero, .feature: 14
        case .card: 6
        case .compact: 2
        }
    }
}

/// Reusable loading screen featuring the animated masked character instead of bare spinners or the app icon.
struct ShieldLoadingView: View {
    var mood: MaskedCharacter.Mood = .working
    let message: String
    var detail: String? = nil
    var characterSize: CGFloat = 132

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(spacing: ShieldTheme.s4) {
            CharacterSpot(mood: mood, size: characterSize, alwaysUnlessHidden: true) {
                ProgressView()
                    .controlSize(.large)
                    .tint(ShieldTheme.accentColor(scheme))
            }
            VStack(spacing: ShieldTheme.s2) {
                ProgressView()
                    .tint(ShieldTheme.accentColor(scheme))
                Text(message)
                    .shieldFont(17, weight: .semibold)
                    .foregroundStyle(ShieldTheme.primary(scheme))
                if let detail {
                    Text(detail)
                        .shieldFont(14)
                        .foregroundStyle(ShieldTheme.secondary(scheme))
                }
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(ShieldTheme.s5)
        .frame(maxWidth: ShieldTheme.readableWidth)
    }
}

// MARK: - SplashView

/// Smooth light/dark-adaptive handoff from the static iOS launch screen into the app shell,
/// led by the animated masked character instead of the static app icon.
struct SplashView: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.reduceDecorativeEffects) private var reduceDecorativeEffects
    @State private var didFinish = false
    @State private var splashMood: MaskedCharacter.Mood = .idle
    @State private var hasAppeared = false

    private var shouldReduceMotion: Bool { reduceMotion || reduceDecorativeEffects }

    let onFinished: () -> Void

    var body: some View {
        ZStack {
            SeasonalThemeBackdrop()

            VStack(spacing: ShieldTheme.s4) {
                CharacterSpot(mood: splashMood, size: 184, alwaysUnlessHidden: true) {
                    MaskIDIdentityMark(
                        size: 96,
                        presentation: .staticMark,
                        treatment: .compact,
                        icon: ShieldTheme.activeThemeID.icon
                    )
                }
                .scaleEffect(hasAppeared || shouldReduceMotion ? 1 : 0.92)
                .opacity(hasAppeared || shouldReduceMotion ? 1 : 0)
                .animation(
                    shouldReduceMotion ? nil : .spring(response: 0.44, dampingFraction: 0.78),
                    value: hasAppeared
                )

                Text("MaskID")
                    .shieldFont(28, weight: .bold)
                    .foregroundStyle(ShieldTheme.primary(scheme))
                    .opacity(hasAppeared || shouldReduceMotion ? 1 : 0)
                    .animation(
                        shouldReduceMotion ? nil : .easeOut(duration: 0.3),
                        value: hasAppeared
                    )
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { finish() }
        .accessibilityHidden(true)
        .task {
            hasAppeared = true
            if shouldReduceMotion {
                splashMood = .greeting
                finish()
                return
            }
            try? await Task.sleep(for: .milliseconds(140))
            guard !Task.isCancelled else { return }
            splashMood = .greeting
            try? await Task.sleep(for: .milliseconds(610))
            guard !Task.isCancelled else { return }
            finish()
        }
    }

    private func finish() {
        guard !didFinish else { return }
        didFinish = true
        onFinished()
    }
}

#Preview {
    SplashView(onFinished: {})
}
