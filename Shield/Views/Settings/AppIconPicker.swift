import SwiftUI

/// The icons to choose from. Without Pro every icon can be seen, and only the original is in use.
struct AppIconPicker: View {
    let selected: AppIconOption
    let isPro: Bool
    let onChoose: (AppIconOption) -> Void
    let onUnlock: () -> Void

    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var typeSize
    private var strings: LanguageManager { .shared }

    var body: some View {
        SettingsCardSection(title: strings.settings("settings_app_icon_title"), icon: "app.badge") {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 150 : 92), spacing: ShieldTheme.s2)],
                spacing: ShieldTheme.s2
            ) {
                ForEach(AppIconOption.allCases) { tile($0) }
            }
            .padding(ShieldTheme.s3)
        }
        .sensoryFeedback(.selection, trigger: selected) { _, _ in ShieldHaptics.isEnabled }
    }

    private func tile(_ icon: AppIconOption) -> some View {
        let isSelected = icon == selected
        let isLocked = icon.isPro && !isPro
        return Button {
            if isLocked { onUnlock() } else { onChoose(icon) }
        } label: {
            VStack(spacing: ShieldTheme.s2) {
                icon.image
                    .resizable()
                    .scaledToFit()
                    .frame(width: 62, height: 62)
                    .clipShape(.rect(cornerRadius: 14, style: .continuous))
                    .accessibilityHidden(true)
                Text(icon.localizedName(language: strings.currentLanguage))
                    .shieldFont(13, weight: .semibold)
                    .foregroundStyle(isSelected ? ShieldTheme.onHighlight : ShieldTheme.primary(scheme))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(ShieldTheme.s2)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .printedCard(fill: isSelected ? ShieldTheme.highlight : nil)
            .overlay(alignment: .topTrailing) {
                if isLocked { ProMark(scheme: scheme).padding(4) }
            }
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(icon.localizedName(language: strings.currentLanguage))
        .accessibilityValue(isLocked ? strings.common("common_pro") : "")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("settings.icon.\(icon.rawValue)")
    }
}
