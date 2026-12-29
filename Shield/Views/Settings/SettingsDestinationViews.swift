import LocalAuthentication
import SwiftUI
import UIKit
import UserNotifications

// MARK: - Public web destinations

enum ShieldPublicPage: String, CaseIterable, Sendable {
    case overview
    case privacy
    case terms
    case subscriptions
    case support
    case faq

    func localizedURL(for language: AppLanguage) -> URL {
        let path: String
        switch (self, language) {
        case (.overview, .es): path = "apps/maskid/"
        case (.privacy, .es): path = "apps/maskid/privacidad/"
        case (.terms, .es): path = "apps/maskid/terminos/"
        case (.subscriptions, .es): path = "apps/maskid/suscripciones/"
        case (.support, .es): path = "apps/maskid/soporte/"
        case (.faq, .es): path = "apps/maskid/faq/"
        case (.overview, .en): path = "en/apps/maskid/"
        case (.privacy, .en): path = "en/apps/maskid/privacy/"
        case (.terms, .en): path = "en/apps/maskid/terms/"
        case (.subscriptions, .en): path = "en/apps/maskid/subscriptions/"
        case (.support, .en): path = "en/apps/maskid/support/"
        case (.faq, .en): path = "en/apps/maskid/faq/"
        }
        return URL(string: Self.baseURL.absoluteString + path)!
    }

    var compatibilityURL: URL {
        let path: String
        switch self {
        case .overview: path = "apps/maskid/"
        case .privacy: path = "apps/maskid/privacidad/"
        case .terms: path = "apps/maskid/terminos/"
        case .subscriptions: path = "apps/maskid/suscripciones/"
        case .support: path = "apps/maskid/soporte/"
        case .faq: path = "apps/maskid/faq/"
        }
        return URL(string: Self.baseURL.absoluteString + path)!
    }

    private static let baseURL = URL(string: "https://romerodevstudio.com/")!
}

struct ShieldPublicPageButton: View {
    let page: ShieldPublicPage
    let language: AppLanguage

    @Environment(\.openURL) private var openURL
    private var strings: LanguageManager { .shared }

    var body: some View {
        SettingsActionRow(icon: "safari", title: strings.settings("settings_open_official_page"), action: openPage)
            .accessibilityHint(strings.settings("settings_opens_browser"))
            .shieldSettingsCard()
    }

    private func openPage() {
        openURL(page.localizedURL(for: language)) { accepted in
            guard !accepted else { return }
            openURL(page.compatibilityURL)
        }
    }
}

// MARK: - Shared settings chrome

extension View {
    func shieldSettingsCard() -> some View { printedCard() }
}

/// One quiet icon style for every row; `color` is kept for the few that carry meaning, such as deleting.
struct SettingsIconBadge: View {
    let icon: String
    var color: Color? = nil
    var size: CGFloat = 32

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Image(systemName: icon)
            .font(.system(size: size * 0.62, weight: .medium))
            .foregroundStyle(color ?? ShieldTheme.accentColor(scheme))
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// What the person has today and the one thing they can do about it.
struct SettingsSummaryCard: View {
    let accessState: AppAccessState
    let isPro: Bool
    let isRestoring: Bool
    let onUnlockPro: () -> Void
    let onRestore: () -> Void
    var onManageSubscription: (() -> Void)? = nil

    @ObservedObject private var premium = PremiumManager.shared
    @Environment(\.colorScheme) private var scheme
    private var strings: LanguageManager { .shared }

    private var documentsLeft: Int? {
        if case .temporaryFullAccess(let documentsLeft, _) = accessState { return documentsLeft }
        return nil
    }

    private var title: String {
        if documentsLeft != nil { return strings.settings("settings_temporary_full_access") }
        return strings.settings(isPro ? "settings_plan_pro" : "settings_plan_free")
    }

    private var detail: String {
        if let documentsLeft {
            return documentsLeft == 1
                ? strings.settings("settings_trial_documents_left_one")
                : strings.settings("settings_trial_documents_left_other", documentsLeft)
        }
        if isPro, !premium.hasManageableSubscription, let end = premium.expirationDate {
            let style = Date.FormatStyle(date: .long, time: .omitted)
                .locale(Locale(identifier: strings.current.rawValue))
            return strings.settings("settings_pro_until", end.formatted(style))
        }
        return strings.settings(isPro ? "settings_pro_active_subtitle" : "settings_pro_unlock_features")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: ShieldTheme.s4) {
            HStack(alignment: .top, spacing: ShieldTheme.s3) {
                MaskIDIdentityMark(size: 48, presentation: .staticMark, treatment: .compact)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .shieldHeading(18)
                        .foregroundStyle(ShieldTheme.primary(scheme))
                    Text(detail)
                        .shieldFont(15)
                        .foregroundStyle(ShieldTheme.secondary(scheme))
                }
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("settings.access.status")
            }

            if documentsLeft != nil || !isPro {
                ShieldButton(label: strings.settings("settings_see"), action: onUnlockPro)
                    .accessibilityIdentifier("settings.access.viewPlans")
            } else if let onManageSubscription {
                ShieldButton(
                    label: strings.settings("settings_manage_subscription"), style: .secondary,
                    action: onManageSubscription)
            }

            if documentsLeft != nil || !isPro {
                Button(action: onRestore) {
                    Text(strings.settings(
                        isRestoring ? "settings_subscription_restoring" : "settings_subscription_restore_action"))
                        .shieldFont(15, weight: .semibold)
                        .foregroundStyle(ShieldTheme.accentColor(scheme))
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(ScaleButtonStyle())
                .disabled(isRestoring)
                .padding(.vertical, -ShieldTheme.s2)
                .accessibilityIdentifier("settings.subscription.restore")
            }
        }
        .padding(ShieldTheme.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .shieldSettingsCard()
        .accessibilityElement(children: .contain)
    }
}

struct SettingsCardSection<Content: View>: View {
    let title: String
    let icon: String
    @ViewBuilder let content: Content

    @Environment(\.colorScheme) private var scheme

    init(title: String, icon: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.icon = icon
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: ShieldTheme.s3) {
            Text(title)
                .shieldHeading(20)
                .foregroundStyle(ShieldTheme.primary(scheme))
                .accessibilityAddTraits(.isHeader)
                .padding(.leading, ShieldTheme.s1)

            VStack(spacing: 0) {
                content
            }
            .shieldSettingsCard()
        }
    }
}

struct SettingsNavigationRow: View {
    let route: SettingsRoute
    let icon: String
    var color: Color? = nil
    let title: String
    var subtitle: String? = nil

    var body: some View {
        NavigationLink(value: route) {
            SettingsRowLabel(icon: icon, color: color, title: title, subtitle: subtitle, showsChevron: true)
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityIdentifier(route.accessibilityIdentifier)
    }
}

struct SettingsActionRow: View {
    let icon: String
    var color: Color? = nil
    let title: String
    var subtitle: String? = nil
    var accessibilityIdentifier: String? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            SettingsRowLabel(icon: icon, color: color, title: title, subtitle: subtitle, showsChevron: false)
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityIdentifier(accessibilityIdentifier ?? title)
    }
}

/// The ID that support needs to give a promotion. It stays folded until the person opens it.
struct SettingsUserIDRow: View {
    let userID: String
    @EnvironmentObject private var appState: AppState
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isExpanded = false

    private var strings: LanguageManager { .shared }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(reduceMotion ? nil : ShieldMotion.state) { isExpanded.toggle() }
            } label: {
                HStack(spacing: 0) {
                    SettingsRowLabel(
                        icon: "person.text.rectangle", color: nil,
                        title: strings.settings("settings_user_id"),
                        subtitle: strings.settings("settings_user_id_subtitle"), showsChevron: false)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(ShieldTheme.tertiary(scheme))
                        .rotationEffect(.degrees(isExpanded ? -180 : 0))
                        .padding(.trailing, ShieldTheme.s4)
                        .accessibilityHidden(true)
                }
                .contentShape(.rect)
            }
            .buttonStyle(ScaleButtonStyle())
            .accessibilityValue(strings.common(isExpanded ? "common_expanded" : "common_collapsed"))
            .accessibilityIdentifier("settings.action.userID")

            if isExpanded {
                VStack(alignment: .leading, spacing: ShieldTheme.s3) {
                    Text(strings.settings("settings_user_id_detail"))
                        .shieldFont(14)
                        .foregroundStyle(ShieldTheme.secondary(scheme))
                        .fixedSize(horizontal: false, vertical: true)
                    Text(verbatim: userID)
                        .shieldFont(14, weight: .medium, design: .monospaced)
                        .foregroundStyle(ShieldTheme.primary(scheme))
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(ShieldTheme.s3)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(ShieldTheme.rowBackground(scheme), in: .rect(cornerRadius: ShieldTheme.rSM))
                        .accessibilityIdentifier("settings.userID.value")
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: ShieldTheme.s2) { actions }
                        VStack(spacing: ShieldTheme.s2) { actions }
                    }
                }
                .padding(.horizontal, ShieldTheme.s4)
                .padding(.bottom, ShieldTheme.s4)
                .transition(.opacity)
            }
        }
    }

    @ViewBuilder
    private var actions: some View {
        Button {
            UIPasteboard.general.string = userID
            appState.notice = strings.settings("settings_user_id_copied")
        } label: {
            action("settings_user_id_copy", icon: "doc.on.doc", fill: nil, ink: ShieldTheme.primary(scheme))
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityIdentifier("settings.userID.copy")

        ShareLink(
            item: strings.settings("settings_user_id_share_body", AppRelease.installedVersion ?? "", userID)
        ) {
            action(
                "settings_user_id_share", icon: "square.and.arrow.up",
                fill: ShieldTheme.highlight, ink: ShieldTheme.onHighlight)
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityIdentifier("settings.userID.share")
    }

    private func action(_ key: String, icon: String, fill: Color?, ink: Color) -> some View {
        Label(strings.settings(key), systemImage: icon)
            .shieldFont(15, weight: .semibold)
            .foregroundStyle(ink)
            .padding(.horizontal, ShieldTheme.s3)
            .frame(maxWidth: .infinity, minHeight: 46)
            .printedCard(fill: fill)
    }
}

struct SettingsRowLabel: View {
    let icon: String
    let color: Color?
    let title: String
    let subtitle: String?
    let showsChevron: Bool

    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: ShieldTheme.s3) {
            if !typeSize.isAccessibilitySize { SettingsIconBadge(icon: icon, color: color) }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .shieldFont(17, weight: .medium)
                    .foregroundStyle(color ?? ShieldTheme.primary(scheme))
                if let subtitle {
                    Text(subtitle)
                        .shieldFont(14)
                        .foregroundStyle(ShieldTheme.secondary(scheme))
                }
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: ShieldTheme.s2)
            if showsChevron {
                Image(systemName: "chevron.forward")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(ShieldTheme.tertiary(scheme))
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, ShieldTheme.s4)
        .padding(.vertical, ShieldTheme.s3)
        .frame(minHeight: 56)
        .contentShape(.rect)
    }
}

struct SettingsRowDivider: View {
    var inset: CGFloat = 60
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Rectangle()
            .fill(
                ShieldTheme.line(scheme)
            )
            .frame(height: 0.8)
            .padding(.leading, inset)
            .accessibilityHidden(true)
    }
}

struct SettingsControlRow<Control: View>: View {
    let icon: String
    let color: Color?
    let title: String
    let subtitle: String?
    @ViewBuilder let control: Control

    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var typeSize

    init(
        icon: String,
        color: Color? = nil,
        title: String,
        subtitle: String? = nil,
        @ViewBuilder control: () -> Control
    ) {
        self.icon = icon
        self.color = color
        self.title = title
        self.subtitle = subtitle
        self.control = control()
    }

    var body: some View {
        let isLarge = typeSize.isAccessibilitySize
        let layout = isLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: ShieldTheme.s3))
            : AnyLayout(HStackLayout(spacing: ShieldTheme.s3))
        layout {
            if !isLarge { SettingsIconBadge(icon: icon, color: color) }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .shieldFont(17, weight: .medium)
                    .foregroundStyle(ShieldTheme.primary(scheme))
                if let subtitle {
                    Text(subtitle)
                        .shieldFont(14)
                        .foregroundStyle(ShieldTheme.secondary(scheme))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            control
        }
        .padding(ShieldTheme.s4)
    }
}

extension EnvironmentValues {
    /// Set when a settings page is shown on its own as a sheet: it then has one way out instead of back and close.
    @Entry var settingsSheetClose: (() -> Void)? = nil
}

/// Shows a settings page outside Settings.
struct SettingsPageSheet<Content: View>: View {
    @Binding var isPresented: Bool
    @ViewBuilder let content: Content

    var body: some View {
        NavigationStack { content }
            .environment(\.settingsSheetClose) { isPresented = false }
    }
}

struct SettingsDetailScaffold<Content: View>: View {
    let title: String
    let subtitle: String?
    @ViewBuilder let content: Content

    @Environment(\.colorScheme) private var scheme
    @Environment(\.dismiss) private var dismiss
    @Environment(\.settingsSheetClose) private var sheetClose
    @EnvironmentObject private var appState: AppState

    init(title: String, subtitle: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.subtitle = subtitle
        self.content = content()
    }

    private func closeSettings() {
        withAnimation(.easeInOut(duration: 0.15)) {
            appState.activeTab = .library
        }
    }

    var body: some View {
        ZStack {
            SeasonalThemeBackdrop()

            ScrollView(showsIndicators: false) {
                LazyVStack(alignment: .leading, spacing: ShieldTheme.s5) {
                    if let subtitle {
                        Text(subtitle)
                            .shieldFont(15)
                            .foregroundStyle(ShieldTheme.secondary(scheme))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    content
                }
                .frame(maxWidth: ShieldTheme.readableWidth)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(ShieldTheme.s4)
                .padding(.bottom, 24)
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(sheetClose == nil)
        .toolbar {
            settingsDetailToolbar
        }
        .toolbarBackground(ShieldTheme.pageBackground(scheme), for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
    }

    @ToolbarContentBuilder
    private var settingsDetailToolbar: some ToolbarContent {
        if let sheetClose {
            ToolbarItem(placement: .topBarTrailing) { SettingsCloseButton(action: sheetClose) }
        } else if #available(iOS 27.1, *) {
            ToolbarItem(placement: .cancellationAction) {
                Button {
                    dismiss()
                } label: {
                    Label(LanguageManager.shared.common("common_back"), systemImage: "chevron.left")
                }
                .accessibilityIdentifier("settings.back")
            }
            .axisBehavior(.verticalPreferred)

            ToolbarItem(placement: .topBarTrailing) {
                SettingsCloseButton(action: closeSettings)
            }
            .axisBehavior(.verticalPreferred)
        } else {
            ToolbarItem(placement: .cancellationAction) {
                Button {
                    dismiss()
                } label: {
                    Label(LanguageManager.shared.common("common_back"), systemImage: "chevron.left")
                }
                .accessibilityIdentifier("settings.back")
            }

            ToolbarItem(placement: .topBarTrailing) {
                SettingsCloseButton(action: closeSettings)
            }
        }
    }
}

struct SettingsCloseButton: View {
    let action: () -> Void

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Button(LanguageManager.shared.common("common_close"), systemImage: "xmark", action: action)
            .tint(ShieldTheme.primary(scheme))
            .accessibilityIdentifier("settings.close")
    }
}

struct SettingsFooter: View {
    @Environment(\.colorScheme) private var scheme
    private var strings: LanguageManager { .shared }

    var body: some View {
        VStack(spacing: ShieldTheme.s3) {
            Link(destination: URL(string: "https://romerodevstudio.com")!) {
                Image("RomeroDevStudioLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 48, height: 48)
                    .clipShape(.rect(cornerRadius: 12))
            }
            .buttonStyle(ScaleButtonStyle())
            .accessibilityLabel("RomeroDev")
            .accessibilityHint("https://romerodevstudio.com")
            details
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, ShieldTheme.s4)
    }

    private var details: some View {
        VStack(spacing: ShieldTheme.s2) {
            Text(strings.settings("settings_footer_version", appVersion))
                .font(.headline.weight(.bold))
                .foregroundStyle(ShieldTheme.primary(scheme))
            Text(strings.settings("settings_footer_build", appBuild))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(ShieldTheme.secondary(scheme))
            Text(strings.settings("settings_footer_designed"))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(ShieldTheme.secondary(scheme))
            Label(strings.settings("settings_footer_privacy"), systemImage: "lock.shield.fill")
                .font(.caption)
                .foregroundStyle(ShieldTheme.tertiary(scheme))
                .multilineTextAlignment(.center)
            Text(strings.settings("settings_footer_rights"))
                .font(.caption)
                .foregroundStyle(ShieldTheme.tertiary(scheme))
        }
        .accessibilityElement(children: .combine)
    }

    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
    }

    private var appBuild: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "—"
    }
}

// MARK: - App preferences

struct AppPreferencesSettingsView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var coordinator: SeasonalThemeCoordinator
    @Environment(\.colorScheme) private var scheme
    @State private var selectedLanguage: AppLanguage = LanguageManager.shared.current
    @AppStorage(CharacterPresence.key) private var characterPresence = CharacterPresence.full
    @AppStorage("shield.haptic") private var hapticEnabled = true

    private var strings: LanguageManager { .shared }

    private var characterSection: some View {
        SettingsCardSection(title: strings.settings("settings_character_title"), icon: "theatermasks.fill") {
            VStack(alignment: .leading, spacing: ShieldTheme.s3) {
                HStack(spacing: ShieldTheme.s4) {
                    if characterPresence != .hidden {
                        MaskedCharacter(mood: characterPresence == .full ? .greeting : .working, size: 84)
                    }
                    Text(strings.settings("settings_character_\(characterPresence.rawValue)_detail"))
                        .shieldFont(14)
                        .foregroundStyle(ShieldTheme.secondary(scheme))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Picker(strings.settings("settings_character_title"), selection: $characterPresence) {
                    ForEach(CharacterPresence.allCases, id: \.self) { presence in
                        Text(strings.settings("settings_character_\(presence.rawValue)")).tag(presence)
                    }
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("settings.character.presence")
            }
            .padding(ShieldTheme.s4)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    var body: some View {
        SettingsDetailScaffold(
            title: strings.settings("settings_app_preferences"),
            subtitle: strings.settings("settings_app_preferences_detail")
        ) {
            SettingsCardSection(title: strings.settings("settings_appearance"), icon: "paintbrush.fill") {
                SettingsControlRow(
                    icon: "moon.fill",
                    title: strings.settings("settings_appearance_mode")
                ) {
                    Picker(strings.settings("settings_appearance_mode"), selection: Binding(
                        get: { appState.requestedScheme },
                        set: { appState.setRegularAppearanceScheme($0) }
                    )) {
                        Text(strings.settings("settings_appearance_system")).tag(ColorScheme?.none)
                        Text(strings.settings("settings_appearance_light")).tag(ColorScheme?.some(.light))
                        Text(strings.settings("settings_appearance_dark")).tag(ColorScheme?.some(.dark))
                    }
                    .labelsHidden()
                    .tint(ShieldTheme.accentColor(scheme))
                }
                SettingsRowDivider()
                SettingsControlRow(
                    icon: "sparkle.magnifyingglass",
                    title: strings.settings("settings_reduce_decorative_effects"),
                    subtitle: strings.settings("settings_reduce_decorative_effects_detail")
                ) {
                    Toggle("", isOn: Binding(
                        get: { coordinator.isReducingDecorativeEffects },
                        set: { coordinator.setReduceDecorativeEffects($0) }
                    ))
                    .labelsHidden()
                    .tint(ShieldTheme.accentColor(scheme))
                    .accessibilityLabel(strings.settings("settings_reduce_decorative_effects"))
                    .accessibilityHint(strings.settings("settings_reduce_decorative_effects_detail"))
                }
                SettingsRowDivider()
                SettingsControlRow(
                    icon: "globe",
                    title: strings.settings("settings_language")
                ) {
                    Picker(strings.settings("settings_language"), selection: $selectedLanguage) {
                        Text(strings.common("common_language_es")).tag(AppLanguage.es)
                        Text(strings.common("common_language_en")).tag(AppLanguage.en)
                    }
                    .pickerStyle(.menu)
                    .tint(ShieldTheme.accentColor(scheme))
                }
                SettingsRowDivider()
                SettingsControlRow(
                    icon: "hand.tap",
                    title: strings.settings("settings_haptic_feedback")
                ) {
                    Toggle(strings.settings("settings_haptic_feedback"), isOn: $hapticEnabled)
                        .labelsHidden()
                        .tint(ShieldTheme.accentColor(scheme))
                }
            }

            characterSection
        }
        .onAppear {
            guard selectedLanguage != appState.language else { return }
            selectedLanguage = appState.language
        }
        .onChange(of: appState.language) { _, newValue in
            if selectedLanguage != newValue { selectedLanguage = newValue }
        }
        .onChange(of: selectedLanguage) { _, newValue in
            guard appState.language != newValue else { return }
            appState.language = newValue
        }
        .onChange(of: hapticEnabled) { _, value in
            AppState.trackConsentGatedEvent(
                "preference_changed",
                properties: ["name": "haptics", "mode": value ? "enabled" : "disabled"]
            )
        }
    }
}

// MARK: - Seasonal themes

struct SeasonalThemeGalleryView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var coordinator: SeasonalThemeCoordinator
    @Environment(\.colorScheme) private var scheme
    @StateObject private var premium = PremiumManager.shared
    @State private var previewTheme: SeasonalThemeID?
    @State private var showPaywall = false
#if DEBUG
#if targetEnvironment(simulator)
    @State private var debugPreviewSelection = "automatic"
#endif
#endif

    private var strings: LanguageManager { .shared }

    var body: some View {
        SettingsDetailScaffold(
            title: strings.settings("settings_themes_title"),
            subtitle: strings.settings("settings_themes_detail")
        ) {
            SeasonalThemeStatusCard(
                activeThemeID: coordinator.activeThemeID,
                onBase: selectBase
            )

            AppIconPicker(
                selected: premium.isPro ? appState.currentAppIcon : .base,
                isPro: premium.isPro,
                onChoose: { appState.chooseAppIcon($0, isPro: premium.isPro) },
                onUnlock: { showPaywall = true }
            )

            SeasonalEventThemePreferenceCard(
                preference: coordinator.eventThemePreference,
                activeEventThemeID: coordinator.activeScheduledThemeID,
                activeThemeID: coordinator.activeThemeID,
                onPreferenceChange: coordinator.setEventThemePreference,
                onApply: {
                    appState.clearSeasonalIconOverride()
                    _ = coordinator.acceptCurrentEventTheme()
                    syncSelectedSeasonalThemeIcon()
                },
                onReturn: coordinator.declineCurrentEventTheme
            )

            SettingsCardSection(
                title: strings.settings("settings_theme_gallery_section"),
                icon: "square.grid.2x2.fill"
            ) {
                ForEach(Array(coordinator.definitions.enumerated()), id: \.element.id) { index, definition in
                    let availability = coordinator.availability(for: definition.id)
                    SeasonalThemeCard(
                        definition: definition,
                        availability: availability,
                        isSelected: coordinator.activeThemeID == definition.id,
                        isPro: premium.isPro,
                        canActivate: coordinator.canManuallyActivate(definition.id)
                            || (definition.id == coordinator.activeScheduledThemeID
                                && availability == .active
                                && coordinator.eventThemePreference != .never),
                        onPreview: { previewTheme = definition.id },
                        onActivate: { activate(definition.id) },
                        onUnlock: { showPaywall = true }
                    )
                    if index < coordinator.definitions.count - 1 {
                        SettingsRowDivider()
                    }
                }
            }

            if !premium.isPro {
                ThemePremiumCallout(onUnlock: { showPaywall = true })
            }

#if DEBUG
#if targetEnvironment(simulator)
            debugThemePreviewSection
#endif
#endif
        }
        .onAppear {
            let deepLinkTarget = appState.pendingThemeDeepLink
            Task { @MainActor in
                await Task.yield()
                coordinator.refresh(
                    isPro: premium.isPro,
                    hasResolvedEntitlement: premium.hasResolvedSubscription
                )
                if let deepLinkTarget,
                   appState.pendingThemeDeepLink == deepLinkTarget {
                    previewTheme = deepLinkTarget
                    appState.pendingThemeDeepLink = nil
                }
#if DEBUG
#if targetEnvironment(simulator)
                debugPreviewSelection = coordinator.debugPreviewThemeID?.rawValue ?? "automatic"
#endif
#endif
            }
        }
        .sheet(item: $previewTheme) { themeID in
            SeasonalThemePreviewSheet(
                themeID: themeID,
                isPro: premium.isPro,
                reduceDecorativeEffects: coordinator.isReducingDecorativeEffects,
                availability: coordinator.availability(for: themeID),
                canActivate: coordinator.canManuallyActivate(themeID)
                    || (themeID == coordinator.activeScheduledThemeID
                        && coordinator.availability(for: themeID) == .active
                        && coordinator.eventThemePreference != .never),
                isSelected: coordinator.activeThemeID == themeID,
                isSoundscapeEnabled: coordinator.isSoundscapeEnabled,
                onToggleSoundscape: { enabled in
                    coordinator.setSoundscapeEnabled(enabled)
                },
                onActivate: { activate(themeID) },
                onUnlock: { showPaywall = true }
            )
        }
        .sheet(isPresented: $showPaywall) {
            PaywallView(isPresented: $showPaywall, trigger: .styleLocked)
                .environmentObject(appState)
        }
    }

    private func selectBase() {
        appState.clearSeasonalIconOverride()
        _ = coordinator.select(.base)
        syncSelectedSeasonalThemeIcon()
    }

    private func activate(_ themeID: SeasonalThemeID) {
        if themeID == .base {
            selectBase()
            previewTheme = nil
            return
        }
        if themeID == coordinator.activeScheduledThemeID,
           coordinator.availability(for: themeID) == .active,
           coordinator.eventThemePreference != .never {
            appState.clearSeasonalIconOverride()
            _ = coordinator.acceptCurrentEventTheme()
            syncSelectedSeasonalThemeIcon()
            previewTheme = nil
            return
        }
        guard premium.isPro else {
            showPaywall = true
            return
        }
        guard coordinator.canManuallyActivate(themeID) else {
            return
        }
        appState.clearSeasonalIconOverride()
        _ = coordinator.select(themeID == .base ? .base : .manual(themeID))
        syncSelectedSeasonalThemeIcon()
        previewTheme = nil
    }

    private func syncSelectedSeasonalThemeIcon() {
        guard premium.hasResolvedSubscription else { return }
        appState.applySeasonalThemeIcon(for: coordinator.activeThemeID, isPro: premium.isPro)
    }

#if DEBUG
#if targetEnvironment(simulator)
    private var debugThemePreviewSection: some View {
        SettingsCardSection(
            title: strings.settings("settings_theme_debug_section"),
            icon: "ladybug.fill"
        ) {
            SettingsControlRow(
                icon: "wand.and.stars",
                title: strings.settings("settings_theme_debug_selector"),
                subtitle: strings.settings("settings_theme_debug_detail")
            ) {
                Picker(
                    strings.settings("settings_theme_debug_selector"),
                    selection: $debugPreviewSelection
                ) {
                    Text(strings.settings("settings_theme_debug_automatic"))
                        .tag("automatic")
                    ForEach(coordinator.definitions) { definition in
                        Text(definition.id.title(language: strings.currentLanguage))
                            .tag(definition.id.rawValue)
                    }
                }
                .pickerStyle(.menu)
                .tint(ShieldTheme.accentColor(scheme))
                .accessibilityIdentifier("settings.theme.debugPicker")
                .onChange(of: debugPreviewSelection) { _, newValue in
                    applyDebugPreviewSelection(newValue)
                }
            }

            SettingsRowDivider()

            Button {
                debugPreviewSelection = "automatic"
                applyDebugPreviewSelection("automatic")
            } label: {
                HStack(spacing: ShieldTheme.s2) {
                    Image(systemName: "arrow.uturn.backward.circle")
                    Text(strings.settings("settings_theme_debug_reset"))
                    Spacer(minLength: 0)
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(ShieldTheme.primary(scheme))
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .padding(.horizontal, ShieldTheme.s4)
            }
            .buttonStyle(ScaleButtonStyle())
            .accessibilityIdentifier("settings.theme.debugReset")
        }
    }

    private func applyDebugPreviewSelection(_ rawValue: String) {
        let themeID = rawValue == "automatic" ? nil : SeasonalThemeID(rawValue: rawValue)
        // This simulator-only path intentionally bypasses the production
        // Premium gate so Free accounts can inspect the complete theme.
        coordinator.setDebugPreviewTheme(themeID)
        appState.applySeasonalThemeIcon(for: coordinator.activeThemeID, isPro: premium.isPro)
    }
#endif
#endif
}

private struct SeasonalThemeSoundControl: View {
    let isEnabled: Bool
    let onChange: @MainActor @Sendable (Bool) -> Void

    @Environment(\.colorScheme) private var scheme
    private var strings: LanguageManager { .shared }

    var body: some View {
        SettingsControlRow(
            icon: isEnabled ? "speaker.wave.2" : "speaker.slash",
            title: strings.settings("settings_theme_soundscape_title"),
            subtitle: strings.settings("settings_theme_soundscape_detail")
        ) {
            Toggle(
                strings.settings("settings_theme_soundscape_title"),
                isOn: Binding(get: { isEnabled }, set: onChange)
            )
            .labelsHidden()
            .tint(ShieldTheme.accentColor(scheme))
        }
        .shieldSettingsCard()
    }
}

private struct SeasonalThemeStatusCard: View {
    let activeThemeID: SeasonalThemeID
    let onBase: () -> Void

    @Environment(\.colorScheme) private var scheme
    private var strings: LanguageManager { .shared }

    var body: some View {
        VStack(alignment: .leading, spacing: ShieldTheme.s4) {
            HStack(spacing: ShieldTheme.s3) {
                SettingsIconBadge(icon: "wand.and.stars", size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(strings.settings("settings_theme_current"))
                        .shieldFont(14)
                        .foregroundStyle(ShieldTheme.secondary(scheme))
                    Text(activeThemeID.title(language: strings.currentLanguage))
                        .shieldHeading(18)
                        .foregroundStyle(ShieldTheme.primary(scheme))
                }
            }
            .accessibilityElement(children: .combine)

            if activeThemeID != .base {
                ShieldButton(
                    label: strings.settings("settings_theme_use_base"), icon: "arrow.uturn.backward",
                    style: .secondary, action: onBase
                )
                .accessibilityIdentifier("settings.theme.useBase")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(ShieldTheme.s4)
        .shieldSettingsCard()
        .accessibilityElement(children: .contain)
    }
}

private struct SeasonalEventThemePreferenceCard: View {
    let preference: SeasonalEventThemePreference
    let activeEventThemeID: SeasonalThemeID?
    let activeThemeID: SeasonalThemeID
    let onPreferenceChange: (SeasonalEventThemePreference) -> Void
    let onApply: () -> Void
    let onReturn: () -> Void

    @Environment(\.colorScheme) private var scheme
    private var strings: LanguageManager { .shared }

    var body: some View {
        SettingsCardSection(
            title: strings.settings("settings_theme_preference_title"),
            icon: "calendar"
        ) {
            SettingsControlRow(
                icon: "calendar",
                title: strings.settings("settings_theme_preference_row"),
                subtitle: strings.settings("settings_theme_preference_detail")
            ) {
                Picker(
                    strings.settings("settings_theme_preference_title"),
                    selection: Binding(get: { preference }, set: onPreferenceChange)
                ) {
                    Text(strings.settings("settings_theme_preference_ask")).tag(SeasonalEventThemePreference.askEachEvent)
                    Text(strings.settings("settings_theme_preference_automatic")).tag(SeasonalEventThemePreference.automatic)
                    Text(strings.settings("settings_theme_preference_never")).tag(SeasonalEventThemePreference.never)
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .tint(ShieldTheme.accentColor(scheme))
                .accessibilityIdentifier("settings.theme.eventPreference")
            }

            if let activeEventThemeID,
               let definition = SeasonalThemeCatalog.definition(for: activeEventThemeID),
               let eventNameKey = definition.eventNameKey {
                let isApplied = activeThemeID == activeEventThemeID
                SettingsRowDivider()
                VStack(alignment: .leading, spacing: ShieldTheme.s3) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(strings.settings("settings_theme_current_event"))
                            .shieldFont(14)
                            .foregroundStyle(ShieldTheme.secondary(scheme))
                        Text(strings.settings(eventNameKey))
                            .shieldHeading(17)
                            .foregroundStyle(ShieldTheme.primary(scheme))
                    }
                    .accessibilityElement(children: .combine)
                    ShieldButton(
                        label: strings.settings(isApplied ? "settings_theme_return_regular" : "settings_theme_apply_event"),
                        style: isApplied ? .secondary : .primary,
                        action: isApplied ? onReturn : onApply
                    )
                    .disabled(!isApplied && preference == .never)
                    .accessibilityIdentifier("settings.theme.eventAction")
                }
                .padding(ShieldTheme.s4)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

private struct SeasonalThemeCard: View {
    let definition: SeasonalThemeDefinition
    let availability: SeasonalThemeAvailability
    let isSelected: Bool
    let isPro: Bool
    let canActivate: Bool
    let onPreview: () -> Void
    let onActivate: () -> Void
    let onUnlock: () -> Void

    @Environment(\.colorScheme) private var scheme
    private var strings: LanguageManager { .shared }

    var body: some View {
        VStack(alignment: .leading, spacing: ShieldTheme.s3) {
            Button(action: onPreview) {
                HStack(spacing: ShieldTheme.s3) {
                    definition.icon.image
                        .resizable()
                        .scaledToFit()
                        .frame(width: 54, height: 54)
                        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: ShieldTheme.s2) {
                            Text(definition.id.title(language: strings.currentLanguage))
                                .shieldHeading(17)
                                .foregroundStyle(ShieldTheme.primary(scheme))
                            if definition.requiresProForManualActivation && (isPro || !canActivate) {
                                ThemeProTag()
                            }
                        }
                        Text(definition.id.subtitle(language: strings.currentLanguage))
                            .shieldFont(14)
                            .foregroundStyle(ShieldTheme.secondary(scheme))
                        Text(statusTitle)
                            .shieldFont(13, weight: .semibold)
                            .foregroundStyle(ShieldTheme.accentColor(scheme))
                    }
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.forward")
                        .shieldFont(13, weight: .semibold)
                        .foregroundStyle(ShieldTheme.tertiary(scheme))
                        .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(ScaleButtonStyle())
            .accessibilityHint(strings.settings("settings_theme_preview"))
            .accessibilityIdentifier("settings.theme.preview.\(definition.id.rawValue)")

            if isSelected {
                Label(strings.settings("settings_theme_active"), systemImage: "checkmark.circle.fill")
                    .shieldFont(15, weight: .semibold)
                    .foregroundStyle(ShieldTheme.accentColor(scheme))
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .accessibilityIdentifier("settings.theme.activate.\(definition.id.rawValue)")
            } else {
                ShieldButton(
                    label: actionTitle, icon: isLocked ? "lock.fill" : nil,
                    style: .secondary, action: handleAction
                )
                .disabled(availability == .upcoming)
                .accessibilityIdentifier("settings.theme.activate.\(definition.id.rawValue)")
                .accessibilityHint(availability == .upcoming ? strings.settings("settings_theme_event_upcoming_message") : "")
            }
        }
        .padding(ShieldTheme.s4)
    }

    private var isLocked: Bool {
        if isSelected { return false }
        if availability == .upcoming { return false }
        if !isPro && !canActivate && definition.requiresProForManualActivation { return true }
        return false
    }

    private func handleAction() {
        if isSelected || availability == .upcoming { return }
        if isPro {
            onActivate()
        } else {
            if isLocked {
                onUnlock()
            } else {
                onActivate()
            }
        }
    }

    private var statusTitle: String {
        switch availability {
        case .base: strings.settings("settings_theme_status_base")
        case .upcoming: strings.settings("settings_theme_status_upcoming")
        case .active: strings.settings("settings_theme_status_active")
        case .archived: strings.settings("settings_theme_status_archived")
        }
    }

    private var actionTitle: String {
        if availability == .upcoming {
            return strings.settings("settings_theme_scheduled")
        }
        if isLocked {
            return strings.settings("settings_theme_unlock")
        }
        if definition.id == .base {
            return strings.settings("settings_theme_use_base")
        }
        return strings.settings("settings_theme_activate")
    }
}

private struct ThemePremiumCallout: View {
    let onUnlock: () -> Void
    @Environment(\.colorScheme) private var scheme
    private var strings: LanguageManager { .shared }

    var body: some View {
        VStack(alignment: .leading, spacing: ShieldTheme.s3) {
            Text(strings.settings("settings_theme_pro_callout_title"))
                .shieldHeading(18)
                .foregroundStyle(ShieldTheme.primary(scheme))
            Text(strings.settings("settings_theme_pro_callout_subtitle"))
                .shieldFont(15)
                .foregroundStyle(ShieldTheme.secondary(scheme))
                .fixedSize(horizontal: false, vertical: true)
            ShieldButton(label: strings.settings("settings_view_options"), action: onUnlock)
        }
        .padding(ShieldTheme.s4)
        .shieldSettingsCard()
    }
}

private struct ThemeProTag: View {
    var body: some View {
        Text(LanguageManager.shared.common("common_pro"))
            .shieldFont(13, weight: .bold)
            .foregroundStyle(ShieldTheme.onHighlight)
            .padding(.horizontal, ShieldTheme.s2)
            .padding(.vertical, 2)
            .background(ShieldTheme.highlight, in: .rect(cornerRadius: ShieldTheme.rXS))
    }
}

private struct SeasonalThemePreviewSheet: View {
    let themeID: SeasonalThemeID
    let isPro: Bool
    let reduceDecorativeEffects: Bool
    let availability: SeasonalThemeAvailability
    let canActivate: Bool
    let isSelected: Bool
    let isSoundscapeEnabled: Bool
    let onToggleSoundscape: @MainActor @Sendable (Bool) -> Void
    let onActivate: () -> Void
    let onUnlock: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private var strings: LanguageManager { .shared }

    var body: some View {
        NavigationStack {
            ZStack {
                SeasonalThemeBackdrop()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: ShieldTheme.s5) {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: ShieldTheme.s2) {
                                Text(themeID.title(language: strings.currentLanguage))
                                    .font(.title2.weight(.heavy))
                                    .foregroundStyle(ShieldTheme.primary(scheme))
                                if let definition = SeasonalThemeCatalog.definition(for: themeID),
                                   definition.requiresProForManualActivation && (isPro || !canActivate) {
                                    ThemeProTag()
                                }
                            }
                            Text(themeID.subtitle(language: strings.currentLanguage))
                                .font(.subheadline)
                                .foregroundStyle(ShieldTheme.secondary(scheme))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        if let assetName = SeasonalThemeCatalog.definition(for: themeID)?.eventDetailArtworkAssetName {
                            SeasonalThemePreviewArtwork(
                                assetName: assetName,
                                accessibilityLabel: strings.settings("settings_theme_event_artwork")
                            )
                        }

                        if themeID == .halloween2026 {
                            SeasonalThemeSoundControl(
                                isEnabled: isSoundscapeEnabled,
                                onChange: { enabled in
                                    onToggleSoundscape(enabled)
                                }
                            )
                        }

                        SeasonalThemePreviewOverview(themeID: themeID)

                        SeasonalThemePreviewVisuals(
                            themeID: themeID,
                            reduceMotion: reduceMotion || reduceDecorativeEffects
                        )

                        if let definition = SeasonalThemeCatalog.definition(for: themeID),
                           let eventNameKey = definition.eventNameKey,
                           let eventDescriptionKey = definition.eventDescriptionKey,
                           let schedule = definition.schedule {
                            SeasonalThemeEventDetails(
                                name: strings.settings(eventNameKey),
                                description: strings.settings(eventDescriptionKey),
                                schedule: schedule,
                                language: strings.currentLanguage
                            )
                        }

                        if availability == .upcoming {
                            Label(
                                strings.settings("settings_theme_event_upcoming_message"),
                                systemImage: "clock.badge"
                            )
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(ShieldTheme.warning)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .fixedSize(horizontal: false, vertical: true)
                        } else if availability == .archived && !isPro {
                            Label(
                                strings.settings("settings_theme_status_archived"),
                                systemImage: "lock.fill"
                            )
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(ShieldTheme.secondary(scheme))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .fixedSize(horizontal: false, vertical: true)
                        } else if themeID.isSeasonal && !isPro && availability == .active && canActivate {
                            Label(
                                strings.settings("settings_theme_event_free_message"),
                                systemImage: "calendar.badge.clock"
                            )
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(ShieldTheme.secondary(scheme))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(ShieldTheme.s4)
                }
            }
            .safeAreaInset(edge: .bottom) {
                ShieldButton(
                    label: actionTitle, icon: isSelected ? "checkmark" : (isLocked ? "lock.fill" : nil),
                    action: isLocked ? onUnlock : onActivate
                )
                .disabled(isSelected || availability == .upcoming)
                .accessibilityHint(
                    availability == .upcoming ? strings.settings("settings_theme_event_upcoming_message") : ""
                )
                .accessibilityIdentifier("settings.theme.previewAction")
                .padding(ShieldTheme.s4)
                .bottomBarFade(scheme)
            }
            .navigationTitle(strings.settings("settings_theme_preview"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(strings.common("common_close"), systemImage: "xmark", action: dismiss.callAsFunction)
                }
            }
        }
    }

    private var isLocked: Bool {
        if isSelected { return false }
        if availability == .upcoming { return false }
        return !isPro && !canActivate
    }

    private var actionTitle: String {
        if isSelected { return strings.settings("settings_theme_active") }
        if availability == .upcoming { return strings.settings("settings_theme_scheduled") }
        if isLocked { return strings.settings("settings_theme_unlock") }
        return strings.settings(themeID == .base ? "settings_theme_use_base" : "settings_theme_activate")
    }
}

private struct SeasonalThemePreviewArtwork: View {
    let assetName: String
    let accessibilityLabel: String
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Image(assetName)
            .resizable()
            .scaledToFill()
            .aspectRatio(9.0 / 16.0, contentMode: .fit)
            .frame(maxWidth: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: ShieldTheme.rXL, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: ShieldTheme.rXL, style: .continuous)
                    .strokeBorder(ShieldTheme.outline(scheme), lineWidth: ShieldTheme.edge)
            }
            .accessibilityLabel(accessibilityLabel)
    }
}

private struct SeasonalThemePreviewOverview: View {
    let themeID: SeasonalThemeID

    @Environment(\.colorScheme) private var scheme
    private var strings: LanguageManager { .shared }

    var body: some View {
        VStack(alignment: .leading, spacing: ShieldTheme.s3) {
            Text(strings.settings("settings_theme_information"))
                .font(.headline.weight(.bold))
                .foregroundStyle(ShieldTheme.primary(scheme))

            Text(themeID == .halloween2026
                 ? strings.settings("settings_theme_halloween_preview_detail")
                 : strings.settings("settings_theme_base_subtitle"))
                .font(.body)
                .foregroundStyle(ShieldTheme.secondary(scheme))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct SeasonalThemePreviewVisuals: View {
    let themeID: SeasonalThemeID
    let reduceMotion: Bool

    @Environment(\.colorScheme) private var scheme
    private var strings: LanguageManager { .shared }

    var body: some View {
        VStack(alignment: .leading, spacing: ShieldTheme.s3) {
            Text(strings.settings("settings_theme_visual_preview"))
                .font(.headline.weight(.bold))
                .foregroundStyle(ShieldTheme.primary(scheme))

            HStack(alignment: .top, spacing: ShieldTheme.s4) {
                VStack(spacing: ShieldTheme.s2) {
                    themeID.icon.image
                        .resizable()
                        .scaledToFit()
                        .frame(width: 78, height: 78)
                        .clipShape(RoundedRectangle(cornerRadius: ShieldTheme.rMD, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: ShieldTheme.rMD, style: .continuous)
                                .strokeBorder(ShieldTheme.outline(scheme), lineWidth: ShieldTheme.edge)
                        }

                    Text(strings.settings("settings_theme_icon_preview"))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(ShieldTheme.secondary(scheme))
                        .multilineTextAlignment(.center)
                }
                .frame(width: 82)

                SeasonalThemeHomeSnapshot(themeID: themeID, reduceMotion: reduceMotion)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct SeasonalThemeHomeSnapshot: View {
    let themeID: SeasonalThemeID
    let reduceMotion: Bool

    @Environment(\.colorScheme) private var scheme
    private var strings: LanguageManager { .shared }

    private var isHalloween: Bool { themeID == .halloween2026 }
    private var snapshotBackground: Color {
        isHalloween ? Color(hex: "100A14") : ShieldTheme.background(scheme)
    }
    private var snapshotCard: Color {
        isHalloween ? Color(hex: "26142E") : ShieldTheme.cardBackground(scheme)
    }
    private var snapshotAccent: Color {
        isHalloween ? Color(hex: "F97316") : ShieldTheme.accent(scheme)
    }
    private var snapshotAccentText: Color {
        isHalloween ? Color(hex: "1B0E05") : ShieldTheme.accentText
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 7) {
                themeID.icon.image
                    .resizable()
                    .scaledToFit()
                    .frame(width: 26, height: 26)
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))

                VStack(alignment: .leading, spacing: 1) {
                    Text("MaskID")
                        .font(.caption.weight(.bold))
                    Text(strings.settings("settings_theme_home_preview_subtitle"))
                        .font(.caption2)
                        .opacity(0.62)
                }
                .foregroundStyle(isHalloween ? Color(hex: "FFF7F0") : ShieldTheme.primary(scheme))

                Spacer(minLength: 0)
                Image(systemName: "slider.horizontal.3")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(isHalloween ? Color(hex: "FFD6B0") : ShieldTheme.secondary(scheme))
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 8) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(strings.settings("settings_theme_home_preview_title"))
                            .font(.subheadline.weight(.heavy))
                        Text(strings.settings("settings_theme_home_preview_detail"))
                            .font(.caption2)
                            .fixedSize(horizontal: false, vertical: true)
                            .opacity(0.72)
                    }
                    .foregroundStyle(isHalloween ? Color(hex: "FFF7F0") : ShieldTheme.primary(scheme))

                    Spacer(minLength: 0)
                    Image(systemName: isHalloween ? "moon.stars.fill" : "lock.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(snapshotAccent)
                }

                HStack(spacing: 6) {
                    Image(systemName: "viewfinder")
                    Text(strings.settings("settings_theme_home_preview_action"))
                }
                .font(.caption.weight(.bold))
                .frame(maxWidth: .infinity, minHeight: 30)
                .foregroundStyle(snapshotAccentText)
                .background(snapshotAccent, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            }
            .padding(10)
            .background(snapshotCard, in: RoundedRectangle(cornerRadius: ShieldTheme.rMD, style: .continuous))

            HStack(spacing: 5) {
                ForEach([
                    "settings_theme_home_preview_chip_one",
                    "settings_theme_home_preview_chip_two",
                    "settings_theme_home_preview_chip_three"
                ], id: \.self) { key in
                    Text(strings.settings(key))
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(isHalloween ? Color(hex: "FFD6B0") : ShieldTheme.secondary(scheme))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 5)
                        .background(snapshotCard.opacity(0.78), in: Capsule())
                }
            }
            .lineLimit(1)
        }
        .padding(10)
        .background(snapshotBackground, in: RoundedRectangle(cornerRadius: ShieldTheme.rMD, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: ShieldTheme.rMD, style: .continuous)
                .stroke(isHalloween ? Color(hex: "FFD6B0").opacity(0.16) : ShieldTheme.line(scheme), lineWidth: 0.8)
        }
        .scaleEffect(reduceMotion ? 1 : 1.002)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(strings.settings("settings_theme_home_preview_accessibility"))
    }
}

private struct SeasonalThemeEventDetails: View {
    let name: String
    let description: String
    let schedule: SeasonalThemeSchedule
    let language: AppLanguage

    @Environment(\.colorScheme) private var scheme
    private var strings: LanguageManager { .shared }

    var body: some View {
        VStack(alignment: .leading, spacing: ShieldTheme.s4) {
            Text(strings.settings("settings_theme_event_section"))
                .font(.headline.weight(.bold))
                .foregroundStyle(ShieldTheme.primary(scheme))

            VStack(alignment: .leading, spacing: ShieldTheme.s3) {
                Text(name)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(ShieldTheme.primary(scheme))

                Text(description)
                    .font(.subheadline)
                    .foregroundStyle(ShieldTheme.secondary(scheme))
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: ShieldTheme.s3) {
                    ThemeEventDateCard(
                        label: strings.settings("settings_theme_event_start"),
                        date: eventDate(isStart: true)
                    )
                    ThemeEventDateCard(
                        label: strings.settings("settings_theme_event_end"),
                        date: eventDate(isStart: false)
                    )
                }

                if let referenceTimeZoneIdentifier = schedule.referenceTimeZoneIdentifier {
                    Label {
                        Text(strings.settings("settings_theme_event_timezone"))
                        Text(referenceTimeZoneIdentifier)
                            .fontWeight(.semibold)
                    } icon: {
                        Image(systemName: "globe")
                    }
                    .font(.caption)
                    .foregroundStyle(ShieldTheme.tertiary(scheme))
                }

                Label(
                    strings.settings("settings_theme_event_device_time"),
                    systemImage: "clock"
                )
                .font(.caption)
                .foregroundStyle(ShieldTheme.tertiary(scheme))
            }
            .padding(ShieldTheme.s4)
            .shieldSettingsCard()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func eventDate(isStart: Bool) -> String {
        let clock = SeasonalThemeClock(timeZone: .autoupdatingCurrent)
        guard let bounds = schedule.bounds(using: clock) else { return "—" }
        let date = isStart ? bounds.start : bounds.end.addingTimeInterval(-1)
        let locale = Locale(identifier: language.rawValue)
        return date.formatted(
                .dateTime.day().month(.wide).year().hour().minute()
                .locale(locale)
        )
    }
}

private struct ThemeEventDateCard: View {
    let label: String
    let date: String

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(ShieldTheme.tertiary(scheme))
            Text(date)
                .font(.caption.weight(.bold))
                .foregroundStyle(ShieldTheme.primary(scheme))
                .lineLimit(2)
                .minimumScaleFactor(0.85)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(ShieldTheme.s3)
        .background(ShieldTheme.rowBackground(scheme), in: RoundedRectangle(cornerRadius: ShieldTheme.rSM, style: .continuous))
    }
}

// MARK: - Security and privacy

struct SecuritySettingsView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.colorScheme) private var scheme

    @State private var biometricEnabled = UserDefaults.standard.object(forKey: "shield.biometric") as? Bool ?? true
    @State private var strictKYCEnabled = UserDefaults.standard.bool(forKey: "shield.ocr.strictKYC")
    @State private var warnLowConfidenceEnabled = UserDefaults.standard.object(forKey: "shield.ocr.warnLowConfidence") == nil
        ? true : UserDefaults.standard.bool(forKey: "shield.ocr.warnLowConfidence")
    @State private var autoLockIndex = UserDefaults.standard.integer(forKey: "shield.autoLock")
    @State private var confidenceIndex = UserDefaults.standard.object(forKey: "shield.ocr.minConfidence") == nil
        ? 1 : UserDefaults.standard.integer(forKey: "shield.ocr.minConfidence")
    @State private var showPINSetup = false
    @State private var showPINEntry = false
    @State private var pinConfirmed = false
    @State private var showBiometricAlert = false
    @State private var pendingBiometricEnable = false
    @State private var showDeleteConfirm = false

    private let confidenceOptions = ["70%", "80%", "90%"]
    private var strings: LanguageManager { .shared }

    private var autoLockOptions: [String] {
        [
            strings.settings("settings_autolock_immediately"),
            strings.settings("settings_autolock_1_minute"),
            strings.settings("settings_autolock_5_minutes"),
            strings.settings("settings_autolock_15_minutes"),
            strings.settings("settings_autolock_never")
        ]
    }

    var body: some View {
        SettingsDetailScaffold(
            title: strings.settings("settings_security_privacy"),
            subtitle: strings.settings("settings_security_detail")
        ) {
            SettingsCardSection(title: strings.settings("settings_access_protection"), icon: "lock.fill") {
                SettingsControlRow(
                    icon: "faceid",
                    title: strings.settings("settings_face_id")
                ) {
                    Toggle("", isOn: $biometricEnabled)
                        .labelsHidden()
                        .tint(ShieldTheme.accentColor(scheme))
                        .accessibilityLabel(strings.settings("settings_face_id"))
                }
                SettingsRowDivider()
                SettingsActionRow(
                    icon: "lock.circle.fill",
                    title: PINManager.hasPIN
                        ? strings.settings("settings_change_pin")
                        : strings.settings("settings_setup_pin"),
                    subtitle: strings.settings("settings_pin_subtitle")
                ) {
                    setUpPIN()
                }
                SettingsRowDivider()
                SettingsControlRow(
                    icon: "lock.rotation",
                    title: strings.settings("settings_auto_lock")
                ) {
                    Picker(strings.settings("settings_auto_lock"), selection: $autoLockIndex) {
                        ForEach(autoLockOptions.indices, id: \.self) { index in
                            Text(autoLockOptions[index]).tag(index)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(ShieldTheme.accentColor(scheme))
                }
            }

            SettingsCardSection(title: strings.settings("settings_detection_review"), icon: "text.viewfinder") {
                toggleRow(
                    icon: "checkmark.shield.fill",
                    title: strings.settings("settings_strict_kyc"),
                    subtitle: strings.settings("settings_strict_kyc_detail"),
                    binding: $strictKYCEnabled
                )
                SettingsRowDivider()
                toggleRow(
                    icon: "exclamationmark.triangle.fill",
                    title: strings.settings("settings_low_confidence_alert"),
                    subtitle: strings.settings("settings_low_confidence_detail"),
                    binding: $warnLowConfidenceEnabled
                )
                SettingsRowDivider()
                SettingsControlRow(
                    icon: "slider.horizontal.3",
                    title: strings.settings("settings_ocr_threshold"),
                    subtitle: strings.settings("settings_ocr_threshold_detail")
                ) {
                    Picker(strings.settings("settings_ocr_threshold"), selection: $confidenceIndex) {
                        ForEach(confidenceOptions.indices, id: \.self) { index in
                            Text(confidenceOptions[index]).tag(index)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(ShieldTheme.accentColor(scheme))
                }
            }

            DocumentExpiryReminderSettingsSection()
            AnalyticsConsentSettingsSection()

            SettingsCardSection(title: strings.settings("settings_data_management"), icon: "trash.fill") {
                SettingsActionRow(
                    icon: "trash.fill",
                    color: ShieldTheme.danger,
                    title: strings.settings("settings_delete_all_documents"),
                    subtitle: strings.settings("settings_delete_all_subtitle"),
                    action: { showDeleteConfirm = true }
                )
            }
        }
        .fullScreenCover(isPresented: $showPINSetup) {
            PINSetupView(isPresented: $showPINSetup) {
                showPINSetup = false
                if pendingBiometricEnable {
                    pendingBiometricEnable = false
                    enableBiometrics()
                }
            }
            .environmentObject(appState)
        }
        .fullScreenCover(isPresented: $showPINEntry, onDismiss: {
            // One cover at a time: the new PIN is asked once the old one has left the screen.
            if pinConfirmed { showPINSetup = true } else { pendingBiometricEnable = false }
            pinConfirmed = false
        }) {
            PINEntryView(isPresented: $showPINEntry) {
                pinConfirmed = true
                showPINEntry = false
            }
                .environmentObject(appState)
        }
        .alert(strings.settings("settings_biometric_unavailable"), isPresented: $showBiometricAlert) {
            Button(strings.common("common_ok"), role: .cancel) {}
        } message: {
            Text(strings.settings("settings_biometric_unavailable_message"))
        }
        .confirmationDialog(
            strings.settings("settings_delete_all_confirm_title"),
            isPresented: $showDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button(strings.settings("settings_delete_all_button"), role: .destructive) {
                appState.withVaultAccess(isNeeded: !appState.vaultDocuments.isEmpty) {
                    appState.deleteAllDocuments()
                }
            }
            Button(strings.common("common_cancel"), role: .cancel) {}
        } message: {
            Text(strings.settings("settings_delete_all_confirm_message"))
        }
        .onAppear(perform: sanitizeSelections)
        .onChange(of: biometricEnabled) { oldValue, newValue in
            guard oldValue != newValue else { return }
            if newValue {
                guard PINManager.hasPIN else {
                    pendingBiometricEnable = true
                    biometricEnabled = false
                    setUpPIN()
                    return
                }
                enableBiometrics()
            } else if !pendingBiometricEnable {
                UserDefaults.standard.set(false, forKey: "shield.biometric")
            }
        }
        .onChange(of: autoLockIndex) { _, value in UserDefaults.standard.set(value, forKey: "shield.autoLock") }
        .onChange(of: strictKYCEnabled) { _, value in UserDefaults.standard.set(value, forKey: "shield.ocr.strictKYC") }
        .onChange(of: warnLowConfidenceEnabled) { _, value in UserDefaults.standard.set(value, forKey: "shield.ocr.warnLowConfidence") }
        .onChange(of: confidenceIndex) { _, value in UserDefaults.standard.set(value, forKey: "shield.ocr.minConfidence") }
    }

    private func toggleRow(icon: String, title: String, subtitle: String, binding: Binding<Bool>) -> some View {
        SettingsControlRow(icon: icon, title: title, subtitle: subtitle) {
            Toggle("", isOn: binding)
                .labelsHidden()
                .tint(ShieldTheme.accentColor(scheme))
                .accessibilityLabel(title)
        }
    }

    private func sanitizeSelections() {
        let validAutoLockIndex = max(0, min(autoLockIndex, autoLockOptions.count - 1))
        let validConfidenceIndex = max(0, min(confidenceIndex, confidenceOptions.count - 1))
        guard autoLockIndex != validAutoLockIndex || confidenceIndex != validConfidenceIndex else { return }
        Task { @MainActor in
            await Task.yield()
            autoLockIndex = validAutoLockIndex
            confidenceIndex = validConfidenceIndex
        }
    }

    /// A new PIN opens the lock and the Vault, so only the owner can create or change it:
    /// with Face ID or Touch ID, or else with the current PIN.
    private func setUpPIN() {
        Task {
            switch await OwnerAuthenticator.authenticate(reason: strings.vault("vault_biometric_reason")) {
            case .success, .nothingConfigured: showPINSetup = true
            case .needsPIN: showPINEntry = true
            case .cancelled: pendingBiometricEnable = false
            }
        }
    }

    private func enableBiometrics() {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            biometricEnabled = false
            UserDefaults.standard.set(false, forKey: "shield.biometric")
            showBiometricAlert = true
            return
        }

        context.evaluatePolicy(
            .deviceOwnerAuthenticationWithBiometrics,
            localizedReason: strings.settings("settings_biometric_reason")
        ) { success, _ in
            DispatchQueue.main.async {
                biometricEnabled = success
                UserDefaults.standard.set(success, forKey: "shield.biometric")
                if !success { showBiometricAlert = true }
            }
        }
    }
}

// MARK: - Cloud and export

struct CloudSettingsView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.colorScheme) private var scheme
    @StateObject private var premium = PremiumManager.shared
    @ObservedObject private var cloud = CloudSyncManager.shared
    @State private var isEnabled = UserDefaults.standard.bool(forKey: "shield.icloud.enabled")
    @State private var showPaywall = false

    private var strings: LanguageManager { .shared }

    private var syncToggleBinding: Binding<Bool> {
        Binding(
            get: { isEnabled },
            set: { newValue in
                guard newValue != isEnabled else { return }
                isEnabled = newValue
                handleSyncToggleChange(newValue)
            }
        )
    }

    private func handleSyncToggleChange(_ enabled: Bool) {
        Task { @MainActor in
            if enabled && !premium.isPro {
                isEnabled = false
                PremiumManager.recordFeatureGate(.cloudWorkflow, trigger: .settingsUpgrade)
                showPaywall = true
                return
            }
            let changed = enabled
                ? await cloud.enableAndSync(appState: appState)
                : await cloud.setSyncEnabled(false)
            if !changed {
                isEnabled = UserDefaults.standard.bool(forKey: "shield.icloud.enabled")
            }
        }
    }

    private var syncControlSubtitle: String {
        if case let .error(message) = cloud.syncStatus {
            return message
        }
        if premium.isPro {
            return strings.settings("settings_icloud_minimized_note")
        }
        return strings.settings("settings_icloud_pro_paused")
    }

    var body: some View {
        SettingsDetailScaffold(
            title: strings.settings("settings_icloud_sync"),
            subtitle: strings.settings("settings_icloud_detail")
        ) {
            SettingsCardSection(title: strings.settings("settings_sync_controls"), icon: "icloud.fill") {
                if premium.isPro || isEnabled {
                    SettingsControlRow(
                        icon: "icloud.fill",
                        title: strings.settings("settings_icloud_sync_with"),
                        subtitle: syncControlSubtitle
                    ) {
                        Toggle("", isOn: syncToggleBinding)
                            .labelsHidden()
                            .tint(ShieldTheme.accentColor(scheme))
                            .disabled(cloud.syncStatus == .syncing)
                            .accessibilityLabel(strings.settings("settings_icloud_sync_with"))
                    }
                    if isEnabled, premium.isPro {
                        SettingsRowDivider()
                        SettingsActionRow(
                            icon: "arrow.clockwise.icloud.fill",
                            title: strings.settings("settings_icloud_sync_now"),
                            subtitle: syncStatus,
                            action: syncNow
                        )
                    }
                } else {
                    SettingsActionRow(
                        icon: "sparkles",
                        color: ShieldTheme.accentColor(scheme),
                        title: strings.settings("settings_icloud_pro_only"),
                        subtitle: strings.settings("settings_icloud_pro_subtitle"),
                        action: {
                            PremiumManager.recordFeatureGate(.cloudWorkflow, trigger: .settingsUpgrade)
                            showPaywall = true
                        }
                    )
                }
            }

            SettingsArticleCallout(
                icon: "hand.raised.fill",
                title: strings.settings("settings_private_by_design"),
                bodyText: strings.settings("settings_icloud_privacy_explanation")
            )

        }
        .onAppear {
            isEnabled = UserDefaults.standard.bool(forKey: "shield.icloud.enabled")
        }
        .sheet(isPresented: $showPaywall) {
            PaywallView(isPresented: $showPaywall, trigger: .settingsUpgrade)
                .environmentObject(appState)
        }
    }

    private var syncStatus: String {
        if case .syncing = cloud.syncStatus { return strings.settings("settings_syncing") }
        if case let .error(message) = cloud.syncStatus { return message }
        if let lastSync = cloud.lastSyncFormatted {
            return strings.settings("settings_last_sync_value", lastSync)
        }
        if !cloud.isAvailable { return strings.settings("settings_icloud_unavailable") }
        return strings.settings("settings_sync_ready")
    }

    private func syncNow() {
        Task { await cloud.syncNow(appState: appState) }
    }
}

struct ExportSettingsView: View {
    @Environment(\.colorScheme) private var scheme
    @State private var formatIndex = UserDefaults.standard.integer(forKey: "shield.exportFormat")
    @State private var qualityIndex = UserDefaults.standard.integer(forKey: "shield.exportQuality")

    private var strings: LanguageManager { .shared }
    private var formats: [String] {
        [strings.settings("settings_format_pdf"), strings.settings("settings_format_image")]
    }
    private var qualities: [String] {
        [
            strings.settings("settings_quality_high"),
            strings.settings("settings_quality_medium"),
            strings.settings("settings_quality_low")
        ]
    }

    var body: some View {
        SettingsDetailScaffold(
            title: strings.settings("settings_export_preferences"),
            subtitle: strings.settings("settings_export_detail")
        ) {
            SettingsCardSection(title: strings.settings("settings_export"), icon: "square.and.arrow.up.fill") {
                SettingsControlRow(
                    icon: "doc.fill",
                    title: strings.settings("settings_default_format")
                ) {
                    Picker(strings.settings("settings_default_format"), selection: $formatIndex) {
                        ForEach(formats.indices, id: \.self) { index in Text(formats[index]).tag(index) }
                    }
                    .pickerStyle(.menu)
                    .tint(ShieldTheme.accentColor(scheme))
                }
                SettingsRowDivider()
                SettingsControlRow(
                    icon: "photo.fill",
                    title: strings.settings("settings_image_quality")
                ) {
                    Picker(strings.settings("settings_image_quality"), selection: $qualityIndex) {
                        ForEach(qualities.indices, id: \.self) { index in Text(qualities[index]).tag(index) }
                    }
                    .pickerStyle(.menu)
                    .tint(ShieldTheme.accentColor(scheme))
                }
            }

            SettingsArticleCallout(
                icon: "checkmark.shield.fill",
                title: strings.settings("settings_verified_export_title"),
                bodyText: strings.settings("settings_verified_export_body")
            )
        }
        .onAppear {
            let validFormatIndex = max(0, min(formatIndex, formats.count - 1))
            let validQualityIndex = max(0, min(qualityIndex, qualities.count - 1))
            guard formatIndex != validFormatIndex || qualityIndex != validQualityIndex else { return }
            Task { @MainActor in
                await Task.yield()
                formatIndex = validFormatIndex
                qualityIndex = validQualityIndex
            }
        }
        .onChange(of: formatIndex) { _, value in UserDefaults.standard.set(value, forKey: "shield.exportFormat") }
        .onChange(of: qualityIndex) { _, value in UserDefaults.standard.set(value, forKey: "shield.exportQuality") }
    }
}

// MARK: - About, legal, support, and FAQ

enum SettingsArticleKind {
    case information
    case privacy
    case terms
    case subscriptionTerms

    var titleKey: String {
        switch self {
        case .information: "settings_information_disclaimer"
        case .privacy: "settings_privacy_policy"
        case .terms: "settings_terms_service"
        case .subscriptionTerms: "settings_subscription_terms"
        }
    }

    var introKey: String {
        switch self {
        case .information: "settings_info_intro"
        case .privacy: "settings_privacy_intro"
        case .terms: "settings_terms_intro"
        case .subscriptionTerms: "settings_subscription_intro"
        }
    }

    var sectionKeys: [(String, String)] {
        switch self {
        case .information:
            [
                ("settings_info_protection_title", "settings_info_protection_body"),
                ("settings_info_scope_title", "settings_info_scope_body"),
                ("settings_info_detection_title", "settings_info_detection_body"),
                ("settings_info_export_title", "settings_info_export_body"),
                ("settings_info_security_title", "settings_info_security_body"),
                ("settings_info_health_title", "settings_info_health_body"),
                ("settings_info_responsibility_title", "settings_info_responsibility_body")
            ]
        case .privacy:
            [
                ("settings_privacy_controller_title", "settings_privacy_controller_body"),
                ("settings_privacy_processing_title", "settings_privacy_processing_body"),
                ("settings_privacy_storage_title", "settings_privacy_storage_body"),
                ("settings_privacy_icloud_title", "settings_privacy_icloud_body"),
                ("settings_privacy_permissions_title", "settings_privacy_permissions_body"),
                ("settings_privacy_diagnostics_title", "settings_privacy_diagnostics_body"),
                ("settings_privacy_retention_title", "settings_privacy_retention_body"),
                ("settings_privacy_rights_title", "settings_privacy_rights_body"),
                ("settings_privacy_children_title", "settings_privacy_children_body"),
                ("settings_privacy_changes_title", "settings_privacy_changes_body")
            ]
        case .terms:
            [
                ("settings_terms_acceptance_title", "settings_terms_acceptance_body"),
                ("settings_terms_license_title", "settings_terms_license_body"),
                ("settings_terms_user_content_title", "settings_terms_user_content_body"),
                ("settings_terms_permitted_title", "settings_terms_permitted_body"),
                ("settings_terms_accuracy_title", "settings_terms_accuracy_body"),
                ("settings_terms_purchases_title", "settings_terms_purchases_body"),
                ("settings_terms_ip_title", "settings_terms_ip_body"),
                ("settings_terms_liability_title", "settings_terms_liability_body"),
                ("settings_terms_termination_title", "settings_terms_termination_body"),
                ("settings_terms_law_title", "settings_terms_law_body")
            ]
        case .subscriptionTerms:
            [
                ("settings_subscription_products_title", "settings_subscription_products_body"),
                ("settings_subscription_payment_title", "settings_subscription_payment_body"),
                ("settings_subscription_renewal_title", "settings_subscription_renewal_body"),
                ("settings_subscription_trial_title", "settings_subscription_trial_body"),
                ("settings_subscription_manage_title", "settings_subscription_manage_body"),
                ("settings_subscription_restore_title", "settings_subscription_restore_body"),
                ("settings_subscription_refunds_title", "settings_subscription_refunds_body"),
                ("settings_subscription_lifetime_title", "settings_subscription_lifetime_body"),
                ("settings_subscription_changes_title", "settings_subscription_changes_body")
            ]
        }
    }

    var publicPage: ShieldPublicPage {
        switch self {
        case .information: .overview
        case .privacy: .privacy
        case .terms: .terms
        case .subscriptionTerms: .subscriptions
        }
    }
}

struct SettingsArticleView: View {
    let article: SettingsArticleKind
    private var strings: LanguageManager { .shared }

    var body: some View {
        SettingsDetailScaffold(
            title: strings.settings(article.titleKey),
            subtitle: strings.settings(article.introKey)
        ) {
            SettingsArticleCallout(
                icon: article == .privacy ? "hand.raised.fill" : "exclamationmark.shield.fill",
                title: strings.settings("settings_legal_updated_title"),
                bodyText: strings.settings("settings_legal_updated_value")
            )

            ShieldPublicPageButton(
                page: article.publicPage,
                language: LanguageManager.shared.current
            )

            ForEach(article.sectionKeys, id: \.0) { titleKey, bodyKey in
                SettingsArticleSection(
                    title: strings.settings(titleKey),
                    bodyText: strings.settings(bodyKey)
                )
            }
        }
    }
}

struct AnalyticsConsentSettingsSection: View {
    @Environment(\.colorScheme) private var scheme
    @AppStorage(FirebaseIntegration.analyticsConsentKey) private var analyticsConsent = false

    private var strings: LanguageManager { .shared }

    var body: some View {
        SettingsCardSection(
            title: strings.settings("settings_privacy_analytics_section"),
            icon: "chart.bar.xaxis"
        ) {
            SettingsControlRow(
                icon: "chart.bar.fill",
                title: strings.settings("settings_privacy_analytics_title"),
                subtitle: strings.settings("settings_privacy_analytics_body")
            ) {
                Toggle("", isOn: $analyticsConsent)
                    .labelsHidden()
                    .tint(ShieldTheme.accentColor(scheme))
                    .accessibilityLabel(strings.settings("settings_privacy_analytics_title"))
                    .accessibilityHint(strings.settings("settings_privacy_analytics_body"))
                    .accessibilityIdentifier("settings.privacy.analyticsConsent")
            }
        }
        .onChange(of: analyticsConsent) { _, granted in
            FirebaseIntegration.setAnalyticsConsent(granted)
        }
    }
}

struct DocumentExpiryReminderSettingsSection: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.colorScheme) private var scheme
    @Environment(\.openURL) private var openURL
    @AppStorage("shield.expiryRemindersEnabled") private var remindersEnabled = false
    @State private var permissionUnavailable = false
    @State private var updateTask: Task<Void, Never>?

    private var strings: LanguageManager { .shared }

    var body: some View {
        SettingsCardSection(
            title: strings.settings("settings_privacy_expiry_reminders_section"),
            icon: "bell.badge.fill"
        ) {
            SettingsControlRow(
                icon: "calendar.badge.clock",
                title: strings.settings("settings_privacy_expiry_reminders_title"),
                subtitle: strings.settings("settings_privacy_expiry_reminders_body")
            ) {
                Toggle("", isOn: $remindersEnabled)
                    .labelsHidden()
                    .tint(ShieldTheme.accentColor(scheme))
                    .accessibilityLabel(strings.settings("settings_privacy_expiry_reminders_title"))
                    .accessibilityHint(strings.settings("settings_privacy_expiry_reminders_body"))
                    .accessibilityIdentifier("settings.privacy.expiryReminders")
            }
        }
        .task {
            guard remindersEnabled else { return }
            let settings = await UNUserNotificationCenter.current().notificationSettings()
            if settings.authorizationStatus != .authorized && settings.authorizationStatus != .provisional {
                remindersEnabled = false
            }
        }
        .onChange(of: remindersEnabled) { _, enabled in
            updateTask?.cancel()
            updateTask = Task { @MainActor in
                let succeeded = await DocumentExpiryReminderManager.shared.setRemindersEnabled(
                    enabled,
                    documents: appState.vaultDocuments,
                    lang: appState.language
                )
                guard !Task.isCancelled else { return }
                if enabled && !succeeded {
                    remindersEnabled = false
                    permissionUnavailable = true
                }
            }
        }
        .alert(
            strings.settings("settings_privacy_expiry_reminders_denied_title"),
            isPresented: $permissionUnavailable
        ) {
            Button(strings.settings("settings_privacy_expiry_reminders_dismiss"), role: .cancel) {}
            Button(strings.settings("settings_privacy_expiry_reminders_open_settings")) {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    openURL(url)
                }
            }
        } message: {
            Text(strings.settings("settings_privacy_expiry_reminders_denied_body"))
        }
    }
}

struct AnalyticsConsentView: View {
    let onDecision: (Bool) -> Void

    @Environment(\.colorScheme) private var scheme

    private var strings: LanguageManager { .shared }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: ShieldTheme.s5) {
                    Image(systemName: "hand.raised.fill")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundStyle(ShieldTheme.accentColor(scheme))
                        .frame(width: 64, height: 64)
                        .background(ShieldTheme.accentDim(scheme), in: RoundedRectangle(cornerRadius: ShieldTheme.rMD))
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: ShieldTheme.s2) {
                        Text(strings.settings("settings_privacy_analytics_consent_title"))
                            .font(.title2.weight(.bold))
                            .foregroundStyle(ShieldTheme.primary(scheme))
                        Text(strings.settings("settings_privacy_analytics_consent_body"))
                            .font(.body)
                            .foregroundStyle(ShieldTheme.secondary(scheme))
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    SettingsArticleCallout(
                        icon: "lock.fill",
                        title: strings.settings("settings_privacy_analytics_consent_note_title"),
                        bodyText: strings.settings("settings_privacy_analytics_consent_note_body")
                    )

                    VStack(spacing: ShieldTheme.s3) {
                        ShieldButton(label: strings.settings("settings_privacy_analytics_allow")) { onDecision(true) }
                            .accessibilityIdentifier("analytics.consent.allow")
                        ShieldButton(
                            label: strings.settings("settings_privacy_analytics_decline"), style: .secondary
                        ) { onDecision(false) }
                            .accessibilityIdentifier("analytics.consent.decline")
                    }
                }
                .padding(ShieldTheme.s5)
            }
            .background(SeasonalThemeBackdrop())
            .navigationTitle(strings.settings("settings_privacy_analytics_navigation_title"))
            .navigationBarTitleDisplayMode(.inline)
        }
        .interactiveDismissDisabled()
    }
}

struct SettingsArticleSection: View {
    let title: String
    let bodyText: String
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(alignment: .leading, spacing: ShieldTheme.s2) {
            Text(title)
                .font(.headline.weight(.bold))
                .foregroundStyle(ShieldTheme.primary(scheme))
                .accessibilityAddTraits(.isHeader)
            Text(bodyText)
                .font(.body)
                .foregroundStyle(ShieldTheme.secondary(scheme))
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(ShieldTheme.s4)
        .shieldSettingsCard()
    }
}

struct SettingsArticleCallout: View {
    let icon: String
    let title: String
    let bodyText: String
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(alignment: .top, spacing: ShieldTheme.s3) {
            if !typeSize.isAccessibilitySize { SettingsIconBadge(icon: icon) }
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .shieldFont(16, weight: .semibold)
                    .foregroundStyle(ShieldTheme.primary(scheme))
                Text(bodyText)
                    .shieldFont(15)
                    .foregroundStyle(ShieldTheme.secondary(scheme))
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(ShieldTheme.s4)
        .shieldSettingsCard()
        .accessibilityElement(children: .combine)
    }
}

struct SupportSettingsView: View {
    let onSendFeedback: () -> Void
    let onRate: () -> Void
    private var strings: LanguageManager { .shared }

    var body: some View {
        SettingsDetailScaffold(
            title: strings.settings("settings_support"),
            subtitle: strings.settings("settings_support_intro")
        ) {
            SettingsArticleCallout(
                icon: "lifepreserver.fill",
                title: strings.settings("settings_support_before_contact_title"),
                bodyText: strings.settings("settings_support_before_contact_body")
            )

            ShieldPublicPageButton(page: .support, language: LanguageManager.shared.current)

            SettingsCardSection(title: strings.settings("settings_support_actions"), icon: "bubble.left.and.bubble.right.fill") {
                SettingsActionRow(
                    icon: "envelope.fill",
                    title: strings.settings("settings_send_feedback"),
                    subtitle: strings.settings("settings_send_feedback_subtitle"),
                    accessibilityIdentifier: "settings.action.sendFeedback",
                    action: onSendFeedback
                )
                SettingsRowDivider()
                SettingsNavigationRow(
                    route: .faq,
                    icon: "questionmark.circle.fill",
                    title: strings.settings("settings_faq"),
                    subtitle: strings.settings("settings_faq_subtitle")
                )
                SettingsRowDivider()
                SettingsActionRow(
                    icon: "star.fill",
                    title: strings.settings("settings_rate_app"),
                    subtitle: strings.settings("settings_rate_app_subtitle"),
                    accessibilityIdentifier: "settings.action.rateApp",
                    action: onRate
                )
            }

            SettingsArticleSection(
                title: strings.settings("settings_support_response_title"),
                bodyText: strings.settings("settings_support_response_body")
            )
        }
    }
}

struct FAQSettingsView: View {
    @Environment(\.colorScheme) private var scheme
    private var strings: LanguageManager { .shared }
    private let keys = Array(1...8)

    var body: some View {
        SettingsDetailScaffold(
            title: strings.settings("settings_faq"),
            subtitle: strings.settings("settings_faq_intro")
        ) {
            ShieldPublicPageButton(page: .faq, language: LanguageManager.shared.current)

            VStack(spacing: 0) {
                ForEach(keys, id: \.self) { index in
                    DisclosureGroup {
                        Text(strings.settings("settings_faq_\(index)_answer"))
                            .font(.subheadline)
                            .foregroundStyle(ShieldTheme.secondary(scheme))
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.top, ShieldTheme.s2)
                            .padding(.bottom, ShieldTheme.s3)
                    } label: {
                        Text(strings.settings("settings_faq_\(index)_question"))
                            .font(.body.weight(.semibold))
                            .foregroundStyle(ShieldTheme.primary(scheme))
                            .multilineTextAlignment(.leading)
                    }
                    .tint(ShieldTheme.accentColor(scheme))
                    .padding(ShieldTheme.s4)

                    if index < keys.count { SettingsRowDivider(inset: ShieldTheme.s4) }
                }
            }
            .shieldSettingsCard()
        }
    }
}

#if DEBUG && targetEnvironment(simulator)
struct DeveloperSettingsView: View {
    @StateObject private var premium = PremiumManager.shared
    @Environment(\.colorScheme) private var scheme
    private var strings: LanguageManager { .shared }

    var body: some View {
        SettingsDetailScaffold(
            title: strings.settings("settings_developer_tools"),
            subtitle: strings.settings("settings_developer_tools_subtitle")
        ) {
            SettingsCardSection(title: strings.settings("settings_developer"), icon: "hammer.fill") {
                SettingsControlRow(
                    icon: "sparkles",
                    color: ShieldTheme.accentColor(scheme),
                    title: strings.settings("settings_premium_override")
                ) {
                    Toggle("", isOn: Binding(
                        get: { premium.isDebugProOverride },
                        set: { premium.setDebugProOverride($0) }
                    ))
                    .labelsHidden()
                    .tint(ShieldTheme.accentColor(scheme))
                    .accessibilityLabel(strings.settings("settings_premium_override"))
                }
            }
        }
    }
}
#endif
