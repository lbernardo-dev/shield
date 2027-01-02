import SwiftUI

// The tool panel shared by the editor and the scan review: the tools, and what the chosen one offers.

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
                    .foregroundStyle(state == .selected ? ShieldTheme.onHighlight : ShieldTheme.primary(scheme))
            }
            .lineLimit(1)
            .padding(.horizontal, 12)
            .frame(minHeight: 40)
            .background(fill, in: .rect(cornerRadius: ShieldTheme.rSM))
            .overlay {
                RoundedRectangle(cornerRadius: ShieldTheme.rSM)
                    .strokeBorder(ShieldTheme.outline(scheme), lineWidth: 1.5)
            }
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
        case .selected: ShieldTheme.onHighlight
        case .normal: ShieldTheme.accentColor(scheme)
        }
    }
    private var fill: Color {
        state == .selected ? ShieldTheme.highlight : ShieldTheme.rowBackground(scheme)
    }
}

// MARK: - DockTabs

/// Folder tabs on top of the tray. Every tool stays on screen as an icon; the chosen one opens to show its name.
struct DockTabs<Item: Identifiable & Equatable>: View {
    let items: [Item]
    let selected: Item
    let title: (Item) -> String
    let icon: (Item) -> String
    var badge: (Item) -> Bool = { _ in false }
    let identifier: (Item) -> String
    let onSelect: (Item) -> Void

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(alignment: .bottom, spacing: 3) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                let isSelected = selected == item
                Button { onSelect(item) } label: { label(item, index: index, isSelected: isSelected) }
                    .buttonStyle(ScaleButtonStyle())
                    // The chosen tab takes the room its name needs; the others share the rest.
                    .layoutPriority(isSelected ? 1 : 0)
                    .zIndex(isSelected ? 1 : 0)
                    .accessibilityLabel(title(item))
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                    .accessibilityIdentifier(identifier(item))
                    .accessibilityShowsLargeContentViewer {
                        Label(title(item), systemImage: icon(item))
                    }
            }
        }
        .frame(maxWidth: 640, minHeight: 52, alignment: .bottom)
        .padding(.horizontal, ShieldTheme.s2)
        .frame(maxWidth: .infinity)
        .animation(reduceMotion ? nil : .spring(duration: 0.34, bounce: 0.18), value: selected.id)
        .sensoryFeedback(.selection, trigger: selected.id) { _, _ in ShieldHaptics.isEnabled }
    }

    private func label(_ item: Item, index: Int, isSelected: Bool) -> some View {
        Group {
            if isSelected {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 7) {
                        symbol(item)
                        name(item)
                    }
                    name(item)
                    name(item).minimumScaleFactor(0.7)
                }
                .padding(.horizontal, 11)
                .frame(minHeight: 52)
            } else {
                symbol(item).frame(minWidth: 44, maxWidth: .infinity, minHeight: 44)
            }
        }
        .foregroundStyle(ShieldTheme.onTab)
        .background { FolderTab().fill(ShieldTheme.tab(index)) }
        .overlay { FolderTab().stroke(ShieldTheme.outline(scheme), lineWidth: ShieldTheme.edge) }
        .overlay(alignment: .topTrailing) {
            if badge(item) {
                Circle().fill(ShieldTheme.sealRed)
                    .overlay(Circle().strokeBorder(ShieldTheme.onTab, lineWidth: 1))
                    .frame(width: 10, height: 10)
                    .padding(5)
            }
        }
        .contentShape(.rect)
    }

    private func symbol(_ item: Item) -> some View {
        Image(systemName: icon(item))
            .font(.system(size: 18, weight: .semibold))
            .frame(width: 22)
    }

    private func name(_ item: Item) -> some View {
        Text(title(item))
            .shieldHeading(16)
            .lineLimit(1)
            // Six tabs share the width; beyond this size, a long press shows the name in large.
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }
}

/// Rounded on top and open below, where it joins the tray.
struct FolderTab: Shape {
    func path(in rect: CGRect) -> Path {
        let radius = min(ShieldTheme.rMD, rect.width / 2)
        let rect = rect.insetBy(dx: ShieldTheme.edge / 2, dy: 0)
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addArc(
            tangent1End: CGPoint(x: rect.minX, y: rect.minY + 1),
            tangent2End: CGPoint(x: rect.maxX, y: rect.minY + 1), radius: radius)
        path.addArc(
            tangent1End: CGPoint(x: rect.maxX, y: rect.minY + 1),
            tangent2End: CGPoint(x: rect.maxX, y: rect.maxY), radius: radius)
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        return path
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
                    .shieldHeading(16)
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
                .foregroundStyle(ShieldTheme.onHighlight)
                .padding(.horizontal, 14)
                .frame(minHeight: 44)
                .background(ShieldTheme.highlight, in: .rect(cornerRadius: ShieldTheme.rSM))
                .overlay {
                    RoundedRectangle(cornerRadius: ShieldTheme.rSM)
                        .strokeBorder(ShieldTheme.outline(scheme), lineWidth: ShieldTheme.edge)
                }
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
                .background(ShieldTheme.rowBackground(scheme), in: .rect(cornerRadius: ShieldTheme.rSM))
                .overlay {
                    RoundedRectangle(cornerRadius: ShieldTheme.rSM)
                        .strokeBorder(ShieldTheme.outline(scheme), lineWidth: 1.5)
                }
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

private struct DockTray: ViewModifier {
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        ZStack(alignment: .top) { content }
            .background(ShieldTheme.cardBackground(scheme), ignoresSafeAreaEdges: [.bottom, .horizontal])
            .overlay(alignment: .top) {
                Rectangle().fill(ShieldTheme.outline(scheme)).frame(height: ShieldTheme.edge)
                    .ignoresSafeArea(edges: .horizontal)
            }
            // Under the tabs, so the chosen one covers the line and opens onto the tray.
            .padding(.top, -ShieldTheme.edge)
            .zIndex(-1)
    }
}

extension View {
    /// One height for every tool, so the document does not move when changing between them.
    func dockPanel() -> some View {
        frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
            .padding(.top, ShieldTheme.s3)
            .padding(.bottom, ShieldTheme.s2)
            .frame(minHeight: 132, alignment: .top)
            .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }

    /// The tray the tabs open onto.
    func dockTray() -> some View { modifier(DockTray()) }
}

extension View {
    /// Lets scrolling content fade out smoothly above bottom actions while staying opaque behind links and text.
    func bottomBarFade(_ scheme: ColorScheme) -> some View {
        let base = ShieldTheme.pageBackground(scheme)
        return background {
            LinearGradient(
                stops: [
                    .init(color: base.opacity(0), location: 0.0),
                    .init(color: base.opacity(0.68), location: 0.18),
                    .init(color: base.opacity(0.96), location: 0.34),
                    .init(color: base, location: 0.44),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .padding(.top, -ShieldTheme.s5)
            .ignoresSafeArea(edges: .bottom)
            .allowsHitTesting(false)
        }
    }
}
