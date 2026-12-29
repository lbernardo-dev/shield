import SwiftUI

// MARK: - ShieldButton

struct ShieldButton: View {
    enum Style { case primary, secondary, ghost, danger, seal }

    let label: String
    var icon: String? = nil
    var style: Style = .primary
    var height: CGFloat = ShieldTheme.controlHeight
    var isLoading = false
    var action: () -> Void

    @Environment(\.colorScheme) private var scheme
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if isLoading {
                    SeasonalThemeLoadingIndicator(size: 18, color: fgColor)
                        .accessibilityHidden(true)
                } else if let icon {
                    Image(systemName: icon)
                        .shieldFont(15, weight: .semibold)
                }
                Text(label)
                    .shieldHeading(16)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, ShieldTheme.s4)
            .padding(.vertical, ShieldTheme.s2)
            .frame(maxWidth: .infinity)
            .frame(minHeight: max(ShieldTheme.minimumTapTarget, height))
            .background(bgColor)
            .foregroundColor(fgColor)
            .overlay {
                RoundedRectangle(cornerRadius: ShieldTheme.rMD)
                    .strokeBorder(borderColor, lineWidth: ShieldTheme.edge)
            }
            .clipShape(.rect(cornerRadius: ShieldTheme.rMD))
        }
        .buttonStyle(StampButtonStyle(shadow: shadowColor))
        .disabled(isLoading)
        .accessibilityValue(isLoading ? LanguageManager.shared.common("common_loading") : "")
    }

    private var shadowColor: Color {
        guard isEnabled else { return .clear }
        return switch style {
        case .primary: ShieldTheme.stampShadow(scheme)
        case .seal: Color(hex: "7A1712")
        case .secondary, .ghost, .danger: .clear
        }
    }
    private var bgColor: Color {
        guard isEnabled else { return ShieldTheme.rowBackground(scheme) }
        switch style {
        case .primary:   return ShieldTheme.accent(scheme).opacity(isLoading ? 0.85 : 1)
        case .secondary: return ShieldTheme.rowBackground(scheme)
        case .ghost:     return .clear
        case .danger:    return ShieldTheme.dangerDim
        case .seal:      return ShieldTheme.sealRed.opacity(isLoading ? 0.85 : 1)
        }
    }
    private var fgColor: Color {
        guard isEnabled else { return ShieldTheme.tertiary(scheme) }
        switch style {
        case .primary:   return ShieldTheme.accentText
        case .secondary: return ShieldTheme.primary(scheme)
        case .ghost:     return ShieldTheme.primary(scheme)
        case .danger:    return ShieldTheme.danger
        case .seal:      return .white
        }
    }

    private var borderColor: Color {
        switch style {
        case .primary, .seal: .clear
        case .secondary, .ghost: isEnabled ? ShieldTheme.outline(scheme) : ShieldTheme.strongLine(scheme)
        case .danger: ShieldTheme.danger.opacity(0.42)
        }
    }
}

/// A presentation-safe error surface for failures that can occur while a
/// sheet or full-screen flow is being dismissed. It stays in the current view
/// hierarchy instead of asking UIKit to present a second controller.
struct ShieldErrorCard: View {
    let title: String
    let message: String
    let scheme: ColorScheme
    let dismissLabel: String
    let dismissAction: () -> Void
    let accessibilityIdentifier: String
    var primaryLabel: String? = nil
    var primaryAction: (() -> Void)? = nil

    var body: some View {
        ZStack {
            Color.black.opacity(scheme == .dark ? 0.52 : 0.22)
                .ignoresSafeArea()
                .accessibilityHidden(true)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: ShieldTheme.s4) {
                    CharacterSpot(mood: .apology, size: 84, isSerious: true) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 23, weight: .semibold))
                            .foregroundStyle(ShieldTheme.warning)
                            .accessibilityHidden(true)
                    }

                    VStack(alignment: .leading, spacing: ShieldTheme.s2) {
                        Text(title)
                            .shieldHeading(20)
                            .foregroundStyle(ShieldTheme.primary(scheme))
                            .fixedSize(horizontal: false, vertical: true)

                        Text(message)
                            .shieldFont(15)
                            .foregroundStyle(ShieldTheme.secondary(scheme))
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    VStack(spacing: ShieldTheme.s2) {
                        if let primaryLabel, let primaryAction {
                            Button(action: primaryAction) {
                                Label(primaryLabel, systemImage: "arrow.clockwise")
                                    .frame(maxWidth: .infinity, minHeight: ShieldTheme.minimumTapTarget)
                            }
                            .buttonStyle(.borderedProminent)
                            .accentFill(scheme)
                            .accessibilityIdentifier("\(accessibilityIdentifier).primary")
                        }

                        Button(role: .cancel, action: dismissAction) {
                            Text(dismissLabel)
                                .frame(maxWidth: .infinity, minHeight: ShieldTheme.minimumTapTarget)
                        }
                        .buttonStyle(.bordered)
                        .tint(ShieldTheme.primary(scheme))
                        .accessibilityIdentifier("\(accessibilityIdentifier).dismiss")
                    }
                }
                .padding(ShieldTheme.s5)
                .frame(maxWidth: 440, alignment: .leading)
                .printedCard()
                .accessibilityAddTraits(.isModal)
            }
            .frame(maxWidth: 440)
            .padding(.horizontal, ShieldTheme.s5)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .accessibilityIdentifier(accessibilityIdentifier)
    }
}

// MARK: - ScaleButtonStyle

struct ScaleButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.reduceDecorativeEffects) private var reduceDecorativeEffects

    private var isStill: Bool { reduceMotion || reduceDecorativeEffects }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(isStill ? 1 : (configuration.isPressed ? 0.97 : 1))
            .rotationEffect(
                .degrees(
                    !isStill && ShieldTheme.activeThemeID == .halloween2026 && configuration.isPressed
                        ? -1.2
                        : 0
                )
            )
            .animation(isStill ? nil : ShieldMotion.press, value: configuration.isPressed)
            .modifier(PressFeedback(isPressed: configuration.isPressed))
    }
}

/// A raised stamp: it sinks onto its shadow when pressed.
struct StampButtonStyle: ButtonStyle {
    let shadow: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.reduceDecorativeEffects) private var reduceDecorativeEffects

    static let depth: CGFloat = 4

    func makeBody(configuration: Configuration) -> some View {
        let isDown = configuration.isPressed && !reduceMotion && !reduceDecorativeEffects
        configuration.label
            .offset(y: isDown ? Self.depth - 1 : 0)
            .background {
                RoundedRectangle(cornerRadius: ShieldTheme.rMD).fill(shadow).offset(y: Self.depth)
            }
            .padding(.bottom, Self.depth)
            .animation(isDown || reduceMotion ? nil : ShieldMotion.press, value: configuration.isPressed)
            .modifier(PressFeedback(isPressed: configuration.isPressed))
    }
}

/// What every button does when touched, besides how it moves.
private struct PressFeedback: ViewModifier {
    let isPressed: Bool
    @Environment(\.isEnabled) private var isEnabled

    func body(content: Content) -> some View {
        content
            .onChange(of: isPressed) { _, isPressed in
                guard isPressed else { return }
                AppState.markUserActivity()
                // Not `sensoryFeedback`: on iPad it crashes when the button removes itself, as a row's delete does.
                if isEnabled, ShieldHaptics.isEnabled { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
            }
    }
}

// MARK: - Printed surfaces

private struct PrintedCard: ViewModifier {
    let fill: Color?
    let edge: Color?
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        content
            .background(fill ?? ShieldTheme.cardBackground(scheme))
            .clipShape(.rect(cornerRadius: ShieldTheme.rMD))
            .overlay {
                RoundedRectangle(cornerRadius: ShieldTheme.rMD)
                    .strokeBorder(edge ?? ShieldTheme.outline(scheme), lineWidth: ShieldTheme.edge)
            }
    }
}

private struct FolderCard: ViewModifier {
    let color: Color
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        content
            .printedCard()
            .padding(.top, 11)
            .background(alignment: .topLeading) {
                FolderTab().fill(color)
                    .overlay { FolderTab().stroke(ShieldTheme.outline(scheme), lineWidth: ShieldTheme.edge) }
                    .frame(width: 104, height: 11 + ShieldTheme.rMD)
            }
    }
}

extension View {
    /// The one card of the app: flat paper with a printed edge.
    func printedCard(fill: Color? = nil, edge: Color? = nil) -> some View {
        modifier(PrintedCard(fill: fill, edge: edge))
    }

    /// A card kept in a folder, with its coloured tab showing.
    func folderCard(_ color: Color) -> some View { modifier(FolderCard(color: color)) }
}

enum ShieldHaptics {
    static var isEnabled: Bool {
        let defaults = UserDefaults.standard
        if defaults.object(forKey: "shield.haptic") == nil { return true }
        return defaults.bool(forKey: "shield.haptic")
    }
}

// MARK: - ShieldDivider

struct ShieldDivider: View {
    @Environment(\.colorScheme) var scheme
    var body: some View {
        Rectangle()
            .frame(height: 0.5)
            .foregroundColor(ShieldTheme.line(scheme))
    }
}

// MARK: - Shared surface primitives

struct ShieldStateView: View {
    enum Kind {
        case empty
        case loading
        case error
        case success
    }

    let kind: Kind
    var mood: MaskedCharacter.Mood? = nil
    let title: String
    var message: String? = nil
    var actionLabel: String? = nil
    var action: (() -> Void)? = nil

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(spacing: ShieldTheme.s3) {
            if let mood {
                CharacterSpot(mood: mood, size: 104) { statusBadge }
            } else {
                statusBadge
            }

            Text(title)
                .shieldHeading(20)
                .foregroundStyle(ShieldTheme.primary(scheme))
                .multilineTextAlignment(.center)

            if let message {
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(ShieldTheme.secondary(scheme))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let actionLabel, let action {
                ShieldButton(label: actionLabel, style: .secondary, action: action)
                    .frame(maxWidth: 320)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(ShieldTheme.s6)
        .accessibilityElement(children: action == nil ? .combine : .contain)
    }

    private var statusBadge: some View {
        stateIcon
            .font(.title.weight(.semibold))
            .frame(width: 56, height: 56)
            .background(iconColor.opacity(0.14), in: Circle())
            .foregroundStyle(iconColor)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var stateIcon: some View {
        switch kind {
        case .loading:
            SeasonalThemeLoadingIndicator(size: 30)
        default:
            Image(systemName: iconName)
        }
    }

    private var iconName: String {
        switch kind {
        case .empty: "tray"
        case .loading: "hourglass"
        case .error: "exclamationmark.triangle.fill"
        case .success: "checkmark.circle.fill"
        }
    }

    private var iconColor: Color {
        switch kind {
        case .empty, .loading: ShieldTheme.accentColor(scheme)
        case .error: ShieldTheme.danger
        case .success: ShieldTheme.success
        }
    }
}

struct ShieldStickyFooter<Content: View>: View {
    @ViewBuilder let content: Content
    @Environment(\.colorScheme) private var scheme

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(.horizontal, ShieldTheme.s4)
            .padding(.top, 8)
            .padding(.bottom, 6)
            .frame(maxWidth: .infinity)
            .background(ShieldTheme.pageBackground(scheme))
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(ShieldTheme.outline(scheme))
                    .frame(height: ShieldTheme.edge)
            }
    }
}

/// Reports the active width of a vertical fold division to custom layouts.
/// Earlier OS versions and fully open devices return zero so existing gutters
/// remain unchanged outside the folded inner-display pose.
struct DuoVerticalDivisionReader: View {
    @Binding var width: CGFloat

    var body: some View {
        GeometryReader { _ in
            Color.clear
                .onGeometryChange(for: CGFloat.self) { geometry in
                    Self.activeVerticalDivisionWidth(in: geometry)
                } action: { nextWidth in
                    guard abs(width - nextWidth) > 0.5 else { return }
                    width = nextWidth
                }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// Whether the window lies across a fold, bent or flat.
    @available(iOS 27.1, *)
    static func hasFold(in geometry: GeometryProxy) -> Bool {
        !geometry.reservedRegions(
            kind: .division, options: [.includeInactive], layoutDirectionBehavior: .fixed
        ).isEmpty
    }

    private static func activeVerticalDivisionWidth(in geometry: GeometryProxy) -> CGFloat {
        guard #available(iOS 27.1, *) else { return 0 }

        return geometry.reservedRegions(
            kind: .division,
            options: [.includeInactive],
            layoutDirectionBehavior: .fixed
        )
        .filter { region in
            region.isActive && region.frame.width > 0 && region.frame.height > region.frame.width
        }
        .map(\.frame.width)
        .max() ?? 0
    }
}
