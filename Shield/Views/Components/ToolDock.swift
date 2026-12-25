import SwiftUI

// The tool panel shared by the editor and the scan review: what the chosen tool offers, and the tools.

// MARK: - ToolChip

/// The one shape for a choice inside a tool panel.
struct ToolChip: View {
    enum State { case normal, selected, done, locked }

    let title: String
    let icon: String
    var state: State = .normal
    let action: () -> Void

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: symbol)
                    .shieldFont(13, weight: .semibold)
                    .foregroundStyle(tint)
                    .contentTransition(.symbolEffect(.replace))
                Text(title)
                    .shieldFont(14, weight: .semibold)
                    .foregroundStyle(ShieldTheme.primary(scheme))
            }
            .lineLimit(1)
            .padding(.horizontal, 14)
            .frame(minHeight: 40)
            .background(fill, in: Capsule())
            .overlay(Capsule().strokeBorder(border))
            .frame(minHeight: 44)
            .contentShape(.rect)
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityAddTraits(state == .selected || state == .done ? .isSelected : [])
        .accessibilityHint(state == .locked ? LanguageManager.shared.editor("editor_requires_maskid_pro") : "")
    }

    private var symbol: String {
        switch state {
        case .done: "checkmark.circle.fill"
        case .locked: "lock.fill"
        default: icon
        }
    }
    private var tint: Color {
        switch state {
        case .done: ShieldTheme.success
        case .locked: ShieldTheme.secondary(scheme)
        default: ShieldTheme.accentColor(scheme)
        }
    }
    private var fill: Color {
        state == .selected ? ShieldTheme.accentDim(scheme) : ShieldTheme.rowBackground(scheme)
    }
    private var border: Color {
        state == .selected ? ShieldTheme.accentColor(scheme) : .clear
    }
}

// MARK: - DockTabs

/// Every tool on screen at once, each with its name.
struct DockTabs<Item: Identifiable & Equatable>: View {
    let items: [Item]
    let selected: Item
    let title: (Item) -> String
    let icon: (Item) -> String
    var badge: (Item) -> Bool = { _ in false }
    let identifier: (Item) -> String
    let onSelect: (Item) -> Void

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        HStack(spacing: 0) {
            ForEach(items) { item in
                let isSelected = selected == item
                Button { onSelect(item) } label: {
                    VStack(spacing: 3) {
                        Image(systemName: icon(item))
                            .font(.system(size: 18, weight: .semibold))
                            .frame(width: 48, height: 28)
                            .background(isSelected ? ShieldTheme.accentDim(scheme) : .clear, in: Capsule())
                            .overlay(alignment: .topTrailing) {
                                if badge(item) {
                                    Circle().fill(ShieldTheme.warningFill).frame(width: 8, height: 8)
                                        .offset(x: -6)
                                }
                            }
                        Text(title(item))
                            .shieldFont(10, weight: isSelected ? .bold : .medium)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .dynamicTypeSize(...DynamicTypeSize.xLarge)
                    }
                    .foregroundStyle(isSelected ? ShieldTheme.accentColor(scheme) : ShieldTheme.secondary(scheme))
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .contentShape(.rect)
                }
                .buttonStyle(ScaleButtonStyle())
                .accessibilityLabel(title(item))
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .accessibilityIdentifier(identifier(item))
                .accessibilityShowsLargeContentViewer {
                    Label(title(item), systemImage: icon(item))
                }
            }
        }
        .frame(maxWidth: 640)
        .padding(.horizontal, ShieldTheme.s2)
        .padding(.vertical, ShieldTheme.s1)
        .frame(maxWidth: .infinity)
        .overlay(alignment: .top) { Divider().overlay(ShieldTheme.line(scheme)) }
        .sensoryFeedback(.selection, trigger: selected.id) { _, _ in ShieldHaptics.isEnabled }
    }
}

// MARK: - Panel pieces

struct DockHeader<Trailing: View>: View {
    let title: String
    let detail: String?
    let trailing: Trailing
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var typeSize

    init(_ title: String, detail: String? = nil, @ViewBuilder trailing: () -> Trailing) {
        self.title = title
        self.detail = detail
        self.trailing = trailing()
    }

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: ShieldTheme.s2))
            : AnyLayout(HStackLayout(spacing: ShieldTheme.s3))
        layout {
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .shieldFont(15, weight: .bold)
                    .foregroundStyle(ShieldTheme.primary(scheme))
                if let detail {
                    Text(detail)
                        .shieldFont(13)
                        .foregroundStyle(ShieldTheme.secondary(scheme))
                }
            }
            .lineLimit(2)
            .frame(maxWidth: .infinity, alignment: .leading)
            trailing
        }
        .frame(minHeight: 44)
        .padding(.horizontal, ShieldTheme.s4)
    }
}

struct DockChips<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: ShieldTheme.s2) { content }
                .padding(.horizontal, ShieldTheme.s4)
        }
    }
}

struct DockAction: View {
    let title: String
    let icon: String
    let action: () -> Void
    @Environment(\.colorScheme) private var scheme

    init(_ title: String, icon: String, action: @escaping () -> Void) {
        self.title = title
        self.icon = icon
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .shieldFont(14, weight: .bold)
                .lineLimit(1)
                .fixedSize()
                .foregroundStyle(ShieldTheme.accentText)
                .padding(.horizontal, ShieldTheme.s4)
                .frame(minHeight: 44)
                .background(ShieldTheme.accent(scheme), in: Capsule())
        }
        .buttonStyle(ScaleButtonStyle())
    }
}

struct DockIconAction: View {
    let title: String
    let icon: String
    var tint: Color?
    let action: () -> Void
    @Environment(\.colorScheme) private var scheme

    init(_ title: String, icon: String, tint: Color? = nil, action: @escaping () -> Void) {
        self.title = title
        self.icon = icon
        self.tint = tint
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(tint ?? ShieldTheme.primary(scheme))
                .frame(width: 44, height: 44)
                .background(ShieldTheme.rowBackground(scheme), in: Circle())
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityLabel(title)
    }
}

struct DockSlider: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let neutral: Double
    let onEditing: (Bool) -> Void
    @Environment(\.colorScheme) private var scheme

    /// Position within the range, so every control reads the same way.
    private var percent: Int {
        let span = max(range.upperBound - neutral, neutral - range.lowerBound)
        return Int(((value - neutral) / span * 100).rounded())
    }

    var body: some View {
        HStack(spacing: ShieldTheme.s3) {
            Text(title)
                .shieldFont(14, weight: .bold)
                .foregroundStyle(ShieldTheme.primary(scheme))
                .lineLimit(1)
                .layoutPriority(1)
            Slider(value: $value, in: range, onEditingChanged: onEditing)
                .tint(ShieldTheme.accentColor(scheme))
                .frame(minWidth: 120)
                .accessibilityLabel(title)
                .accessibilityValue(Text("\(percent)%"))
            Text(percent, format: .number.sign(strategy: .always(includingZero: false)))
                .shieldFont(14, weight: .semibold)
                .monospacedDigit()
                .foregroundStyle(ShieldTheme.secondary(scheme))
                .frame(minWidth: 40, alignment: .trailing)
        }
        .frame(minHeight: 44)
        .padding(.horizontal, ShieldTheme.s4)
    }
}

private struct DockBackground: ViewModifier {
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        content
            .background(ShieldTheme.cardBackground(scheme), ignoresSafeAreaEdges: [.bottom, .horizontal])
            .overlay(alignment: .top) {
                Divider().overlay(ShieldTheme.line(scheme)).ignoresSafeArea(edges: .horizontal)
            }
    }
}

extension View {
    /// One height for every tool, so the document does not move when changing between them.
    func dockPanel() -> some View {
        frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
            .padding(.top, ShieldTheme.s3)
            .padding(.bottom, ShieldTheme.s2)
            .frame(minHeight: 112, alignment: .top)
            .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }

    func dockBackground() -> some View { modifier(DockBackground()) }
}

extension View {
    /// Lets scrolling content fade out behind a bar of actions at the bottom.
    func bottomBarFade(_ scheme: ColorScheme) -> some View {
        let base = ShieldTheme.pageBackground(scheme)
        return background {
            VStack(spacing: 0) {
                LinearGradient(
                    colors: [base.opacity(0), base.opacity(0.92)],
                    startPoint: .top, endPoint: .bottom
                )
                .frame(height: ShieldTheme.s5)
                base.opacity(0.95)
            }
            .padding(.top, -ShieldTheme.s4)
            .ignoresSafeArea(edges: .bottom)
            .allowsHitTesting(false)
        }
    }
}
