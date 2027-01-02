import SwiftUI

// MARK: - MaskStylePicker

struct MaskStylePicker: View {
    @Binding var selected: MaskStyle
    let lang: AppLanguage
    var isUnlocked: (MaskStyle) -> Bool = { _ in true }
    var onLockedSelect: ((MaskStyle) -> Void)? = nil
    var onSelect: ((MaskStyle) -> Void)? = nil
    @Environment(\.colorScheme) var scheme

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: ShieldTheme.s3) {
                    ForEach(MaskStyle.allCases) { style in
                        let unlocked = isUnlocked(style)
                        StyleCell(
                            style: style, isSelected: selected == style, isUnlocked: unlocked, lang: lang
                        ) {
                            guard unlocked else { onLockedSelect?(style); return }
                            selected = style
                            onSelect?(style)
                        }
                        .id(style.id)
                    }
                }
                .padding(.horizontal, ShieldTheme.s4)
                .padding(.vertical, 2)
            }
            .accessibilityIdentifier("editor.maskStyles")
            .onAppear { proxy.scrollTo(selected.id, anchor: .center) }
        }
        .sensoryFeedback(.selection, trigger: selected) { _, _ in ShieldHaptics.isEnabled }
    }
}

// MARK: - StyleCell

private struct StyleCell: View {
    let style: MaskStyle
    let isSelected: Bool
    let isUnlocked: Bool
    let lang: AppLanguage
    let action: () -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                StylePreviewMini(style: style)
                    .frame(width: 72, height: 32)
                    .clipShape(.rect(cornerRadius: ShieldTheme.rXS))
                    .overlay {
                        RoundedRectangle(cornerRadius: ShieldTheme.rXS)
                            .strokeBorder(ShieldTheme.outline(scheme), lineWidth: 1.5)
                    }
                    .padding(3)
                    .overlay {
                        if isSelected {
                            RoundedRectangle(cornerRadius: ShieldTheme.rSM)
                                .strokeBorder(ShieldTheme.accentColor(scheme), lineWidth: 2.5)
                        }
                    }
                HStack(spacing: 3) {
                    if !isUnlocked { Image(systemName: "lock.fill").font(.system(size: 9, weight: .bold)) }
                    Text(style.label(lang: lang)).lineLimit(1)
                }
                .shieldFont(12, weight: isSelected ? .bold : .medium)
                .foregroundStyle(isSelected ? ShieldTheme.accentColor(scheme) : ShieldTheme.secondary(scheme))
            }
            .frame(minWidth: 78)
            .contentShape(.rect)
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(style.label(lang: lang))
        .accessibilityHint(isUnlocked ? "" : LanguageManager.shared.editor("editor_requires_maskid_pro"))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("editor.maskStyle.\(style.id)")
    }
}

// MARK: - StylePreviewMini
// Small preview showing the mask applied over sample text

struct StylePreviewMini: View {
    let style: MaskStyle

    var body: some View {
        Canvas { context, size in
            // Background (document color)
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(hex: "E8E4D8")))
            // Sample text behind
            let t = Text("12345678Z")
                .font(.system(size: 12, weight: .medium, design: .monospaced))
                .foregroundColor(Color(hex: "333333"))
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let maskRect = CGRect(x: 6, y: 8, width: size.width - 12, height: size.height - 16)

            if style == .blurStrong || style == .blurSoft {
                // Draw crisp background text, then actually blur the masked region so both blur styles look authentic.
                context.draw(t, at: center)
                let radius: CGFloat = style == .blurStrong ? 5.5 : 2.2
                context.drawLayer { layer in
                    layer.clip(to: Path(maskRect))
                    layer.fill(Path(maskRect), with: .color(Color(hex: "E8E4D8")))
                    layer.addFilter(.blur(radius: radius))
                    layer.draw(t, at: center)
                }
                context.fill(
                    Path(maskRect),
                    with: .color(Color.white.opacity(style == .blurStrong ? 0.32 : 0.16))
                )
            } else {
                context.draw(t, at: center)
                drawMask(context: &context, rect: maskRect, style: style, id: "preview-\(style.rawValue)")
            }
        }
    }
}
