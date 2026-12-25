import SwiftUI

/// Try every mask on a sample document and start a new one with it.
struct StyleGalleryView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var pm = PremiumManager.shared
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var kind: DocumentKind = .dniESP
    @State private var style: MaskStyle = .block
    @State private var showPaywall = false
    @State private var verticalFoldWidth: CGFloat = 0
    @State private var contentWidth: CGFloat = 0

    private var strings: LanguageManager { .shared }
    private var isUnlocked: Bool { !style.isPremium || pm.isPro }

    var body: some View {
        ZStack {
            SeasonalThemeBackdrop()
            ScrollView(showsIndicators: false) {
                let isWide = horizontalSizeClass == .regular && contentWidth >= 560
                    && !typeSize.isAccessibilitySize
                let columns = isWide
                    ? AnyLayout(HStackLayout(alignment: .top, spacing: ShieldTheme.s5 + verticalFoldWidth))
                    : AnyLayout(VStackLayout(spacing: ShieldTheme.s4))
                columns {
                    VStack(spacing: ShieldTheme.s3) {
                        preview
                        kindPicker
                    }
                    .frame(maxWidth: .infinity)
                    stylePicker
                        .frame(maxWidth: .infinity)
                }
                .frame(maxWidth: ShieldTheme.workspaceWidth)
                .frame(maxWidth: .infinity)
                .padding(.vertical, ShieldTheme.s2)
            }
            .background { DuoVerticalDivisionReader(width: $verticalFoldWidth) }
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { contentWidth = $0 }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { startBar }
        .navigationTitle(strings.gallery("gallery_title"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(strings.common("common_tab_settings"), systemImage: "gearshape") {
                    appState.activeTab = .settings
                }
                .tint(ShieldTheme.primary(scheme))
                .accessibilityIdentifier("tab.3")
            }
        }
        .sensoryFeedback(.selection, trigger: style) { _, _ in ShieldHaptics.isEnabled }
        .sheet(isPresented: $showPaywall) {
            PaywallView(isPresented: $showPaywall, trigger: .styleLocked)
                .environmentObject(appState)
        }
    }

    // MARK: Preview

    private var preview: some View {
        VStack(alignment: .leading, spacing: ShieldTheme.s3) {
            GeometryReader { geo in
                DocumentView(
                    kind: kind, size: geo.size,
                    redactions: previewRedactions(for: kind, style: style)
                )
                .clipShape(.rect(cornerRadius: 14))
            }
            .aspectRatio(1.6, contentMode: .fit)
            .shadow(color: .black.opacity(scheme == .dark ? 0.4 : 0.14), radius: 12, y: 5)
            .accessibilityElement(children: .ignore)
            .accessibilityAddTraits(.isImage)
            .accessibilityLabel(strings.gallery("gallery_preview_accessibility", style.localizedLabel, kindLabel(kind)))

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: ShieldTheme.s2) {
                    Text(style.localizedLabel)
                        .shieldFont(20, weight: .bold)
                        .foregroundStyle(ShieldTheme.primary(scheme))
                    if style.isPremium && !pm.isPro { ProMark(scheme: scheme) }
                }
                Text(strings.gallery(style.isVisualObfuscation ? "gallery_note_visual" : "gallery_note_solid"))
                    .shieldFont(15)
                    .foregroundStyle(ShieldTheme.secondary(scheme))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, ShieldTheme.s4)
    }

    private var kindPicker: some View {
        DockChips {
            ForEach([DocumentKind.dniESP, .drivingUK, .dniITA, .passportUSA, .passportMEX, .genericID], id: \.self) { item in
                ToolChip(
                    title: kindLabel(item),
                    icon: item == .drivingUK ? "car" : [.passportUSA, .passportMEX].contains(item) ? "book.closed" : "person.text.rectangle",
                    state: item == kind ? .selected : .normal
                ) { withAnimation(ShieldMotion.state) { kind = item } }
            }
        }
    }

    // MARK: Styles

    private var stylePicker: some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 200 : 104), spacing: ShieldTheme.s2)],
            spacing: ShieldTheme.s2
        ) {
            ForEach(MaskStyle.allCases) { item in
                StyleTile(
                    style: item, isSelected: item == style, isLocked: item.isPremium && !pm.isPro
                ) { withAnimation(ShieldMotion.state) { style = item } }
            }
        }
        .padding(.horizontal, ShieldTheme.s4)
    }

    private var startBar: some View {
        ShieldButton(
            label: strings.gallery(isUnlocked ? "gallery_use_style" : "gallery_unlock_style"),
            icon: isUnlocked ? "camera.fill" : "lock.fill"
        ) {
            guard isUnlocked else {
                showPaywall = true
                return
            }
            appState.pendingMaskStyle = style
            appState.showCapture = true
        }
        .accessibilityIdentifier("gallery.useStyle")
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .frame(maxWidth: 560)
        .padding(.horizontal, ShieldTheme.s4)
        .padding(.vertical, ShieldTheme.s2)
        .frame(maxWidth: .infinity)
        .bottomBarFade(scheme)
    }

    private func previewRedactions(for kind: DocumentKind, style: MaskStyle) -> [Redaction] {
        let rects: [CGRect]
        switch kind {
        case .dniESP:
            rects = [
                CGRect(x: 0.04, y: 0.18, width: 0.22, height: 0.55),
                CGRect(x: 0.29, y: 0.732, width: 0.33, height: 0.105),
            ]
        case .dniITA:
            rects = [
                CGRect(x: 0.13, y: 0.20, width: 0.22, height: 0.52),
                CGRect(x: 0.37, y: 0.70, width: 0.39, height: 0.10),
            ]
        case .drivingUK:
            rects = [
                CGRect(x: 0.13, y: 0.22, width: 0.20, height: 0.55),
                CGRect(x: 0.35, y: 0.71, width: 0.47, height: 0.10),
            ]
        case .passportUSA:
            rects = [
                CGRect(x: 0.04, y: 0.20, width: 0.20, height: 0.55),
                CGRect(x: 0.61, y: 0.21, width: 0.35, height: 0.11),
            ]
        case .passportMEX:
            rects = [
                CGRect(x: 0.04, y: 0.20, width: 0.20, height: 0.52),
                CGRect(x: 0.27, y: 0.71, width: 0.33, height: 0.11),
            ]
        case .genericID, .photo:
            rects = [
                CGRect(x: 0.04, y: 0.20, width: 0.20, height: 0.52),
                CGRect(x: 0.29, y: 0.70, width: 0.38, height: 0.11),
            ]
        }
        return rects.map { Redaction(rect: $0, style: style) }
    }

    private func kindLabel(_ kind: DocumentKind) -> String {
        switch kind {
        case .dniESP: strings.gallery("gallery_doc_dni_esp")
        case .passportUSA: strings.gallery("gallery_doc_passport_usa")
        case .drivingUK: strings.gallery("gallery_doc_driving_uk")
        case .photo: strings.gallery("gallery_doc_photo")
        case .passportMEX: strings.gallery("gallery_doc_passport_mex")
        case .dniITA: strings.gallery("gallery_doc_dni_ita")
        case .genericID: strings.gallery("gallery_doc_generic_id")
        }
    }
}

private struct StyleTile: View {
    let style: MaskStyle
    let isSelected: Bool
    let isLocked: Bool
    let action: () -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Button(action: action) {
            VStack(spacing: ShieldTheme.s2) {
                StylePreviewMini(style: style)
                    .frame(height: 40)
                    .clipShape(.rect(cornerRadius: 8))
                HStack(spacing: 4) {
                    if isLocked { Image(systemName: "lock.fill").font(.system(size: 10, weight: .bold)) }
                    Text(style.localizedLabel).lineLimit(1).minimumScaleFactor(0.8)
                }
                .shieldFont(13, weight: isSelected ? .bold : .medium)
                .foregroundStyle(isSelected ? ShieldTheme.accentColor(scheme) : ShieldTheme.primary(scheme))
            }
            .padding(ShieldTheme.s2)
            .frame(maxWidth: .infinity)
            .background(ShieldTheme.cardBackground(scheme), in: .rect(cornerRadius: 16))
            .overlay {
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(
                        isSelected ? ShieldTheme.accentColor(scheme) : ShieldTheme.line(scheme),
                        lineWidth: isSelected ? 2 : 1)
            }
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(style.localizedLabel)
        .accessibilityHint(isLocked ? LanguageManager.shared.editor("editor_requires_maskid_pro") : "")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("gallery.style.\(style.rawValue)")
    }
}
