import SwiftUI
import AppEngagementKit

private struct SettingsAlert: Identifiable {
    let id = UUID()
    let title: String
    let message: String
}

// MARK: - SettingsView

struct SettingsView: View {
    var onClose: (() -> Void)? = nil
    @EnvironmentObject private var appState: AppState
    @Environment(\.colorScheme) private var scheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.openURL) private var openURL
    @StateObject private var premium = PremiumManager.shared

    @State private var showPaywall = false
    @State private var showWhatsNew = false
    @State private var activeAlert: SettingsAlert?
    @State private var navigationPath = NavigationPath()
    @State private var isConsumingThemeDeepLink = false

    private var strings: LanguageManager { .shared }

    var body: some View {
        NavigationStack(path: $navigationPath) {
            ZStack {
                SeasonalThemeBackdrop()

                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: ShieldTheme.s5) {
                        SettingsSummaryCard(
                            accessState: premium.accessState,
                            isPro: premium.isPro,
                            isRestoring: premium.isRestoring,
                            onUnlockPro: { showPaywall = true },
                            onRestore: restorePurchases,
                            onManageSubscription: premium.hasManageableSubscription ? { openManageSubscription() } : nil
                        )
                        .accessibilityIdentifier("settings.summary")

                        SettingsCardSection(
                            title: strings.settings("settings_section_personalization"),
                            icon: "slider.horizontal.3"
                        ) {
                            SettingsNavigationRow(
                                route: .themes,
                                icon: "wand.and.stars",
                                title: strings.settings("settings_themes_title"),
                                subtitle: strings.settings("settings_themes_subtitle")
                            )
                            SettingsRowDivider()
                            SettingsNavigationRow(
                                route: .appPreferences,
                                icon: "paintbrush",
                                title: strings.settings("settings_app_preferences"),
                                subtitle: strings.settings("settings_app_preferences_subtitle")
                            )
                        }

                        SettingsCardSection(
                            title: strings.settings("settings_section_workspace"),
                            icon: "lock.shield"
                        ) {
                            SettingsNavigationRow(
                                route: .ocrSettings,
                                icon: "text.viewfinder",
                                title: strings.settings("settings_ocr_engine_title"),
                                subtitle: strings.settings("settings_ocr_engine_subtitle")
                            )
                            SettingsRowDivider()
                            SettingsNavigationRow(
                                route: .security,
                                icon: "lock.shield",
                                title: strings.settings("settings_security_privacy"),
                                subtitle: strings.settings("settings_security_privacy_subtitle")
                            )
                            SettingsRowDivider()
                            SettingsNavigationRow(
                                route: .cloud,
                                icon: "icloud",
                                title: strings.settings("settings_icloud_sync"),
                                subtitle: strings.settings("settings_icloud_subtitle")
                            )
                            SettingsRowDivider()
                            SettingsNavigationRow(
                                route: .export,
                                icon: "square.and.arrow.up",
                                title: strings.settings("settings_export_preferences"),
                                subtitle: strings.settings("settings_export_preferences_subtitle")
                            )
                        }

                        SettingsCardSection(
                            title: strings.settings("settings_section_help"),
                            icon: "questionmark.circle"
                        ) {
                            SettingsNavigationRow(
                                route: .faq,
                                icon: "questionmark.circle",
                                title: strings.settings("settings_faq")
                            )
                            SettingsRowDivider()
                            SettingsNavigationRow(
                                route: .support,
                                icon: "lifepreserver",
                                title: strings.settings("settings_support")
                            )
                            SettingsRowDivider()
                            SettingsActionRow(
                                icon: "envelope",
                                title: strings.settings("settings_send_feedback"),
                                accessibilityIdentifier: "settings.action.sendFeedback",
                                action: sendFeedback
                            )
                            SettingsRowDivider()
                            if let userID = premium.supportCode {
                                SettingsUserIDRow(userID: userID)
                                SettingsRowDivider()
                            }
                            SettingsActionRow(
                                icon: "star",
                                title: strings.settings("settings_rate_app"),
                                accessibilityIdentifier: "settings.action.rateApp",
                                action: requestRating
                            )
                            SettingsRowDivider()
                            SettingsActionRow(
                                icon: "sparkles",
                                title: strings.settings("settings_whats_new"),
                                subtitle: AppRelease.installedVersion.map {
                                    strings.settings("settings_version_value", $0)
                                },
                                accessibilityIdentifier: "settings.action.whatsNew"
                            ) { showWhatsNew = true }
                        }

                        SettingsCardSection(
                            title: strings.settings("settings_about"),
                            icon: "info.circle"
                        ) {
                            SettingsNavigationRow(
                                route: .studio,
                                icon: "square.grid.2x2",
                                title: strings.settings("settings_studio"),
                                subtitle: strings.settings("settings_studio_subtitle")
                            )
                            SettingsRowDivider()
                            SettingsNavigationRow(
                                route: .information,
                                icon: "info.circle",
                                title: strings.settings("settings_information_disclaimer")
                            )
                            SettingsRowDivider()
                            SettingsNavigationRow(
                                route: .privacy,
                                icon: "hand.raised",
                                title: strings.settings("settings_privacy_policy")
                            )
                            SettingsRowDivider()
                            SettingsNavigationRow(
                                route: .terms,
                                icon: "doc.text",
                                title: strings.settings("settings_terms_service")
                            )
                            SettingsRowDivider()
                            SettingsNavigationRow(
                                route: .subscriptionTerms,
                                icon: "creditcard",
                                title: strings.settings("settings_subscription_terms")
                            )
                        }

                        #if DEBUG && targetEnvironment(simulator)
                        SettingsCardSection(
                            title: strings.settings("settings_developer"),
                            icon: "hammer"
                        ) {
                            SettingsNavigationRow(
                                route: .developer,
                                icon: "hammer",
                                title: strings.settings("settings_developer_tools")
                            )
                        }

                        #endif

                        SettingsFooter()
                            .padding(.top, ShieldTheme.s2)
                    }
                    .frame(maxWidth: ShieldTheme.readableWidth)
                    .padding(.horizontal, ShieldTheme.s4)
                    .padding(.bottom, ShieldTheme.s6)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                settingsToolbar
            }
            .toolbarBackground(ShieldTheme.pageBackground(scheme), for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .navigationDestination(for: SettingsRoute.self) { route in
                destination(for: route)
            }
            .onAppear(perform: consumeThemeDeepLink)
            #if DEBUG && targetEnvironment(simulator)
            .onAppear {
                // Opens one page for screenshots and tests: -settings-route cloud
                if let name = UserDefaults.standard.string(forKey: "settings-route"),
                   let route = SettingsRoute.allCases.first(where: { "\($0)" == name }) {
                    navigationPath.append(route)
                }
            }
            #endif
            .onChange(of: appState.pendingThemeDeepLink) { _, target in
                if target == nil {
                    isConsumingThemeDeepLink = false
                } else {
                    consumeThemeDeepLink()
                }
            }
        }
        .toolbarVisibility(
            horizontalSizeClass == .compact ? .hidden : .automatic,
            for: .tabBar
        )
        .feedbackSheet(manual: true)
        .sheet(isPresented: $showPaywall) {
            PaywallView(isPresented: $showPaywall, trigger: .settingsUpgrade)
                .environmentObject(appState)
        }
        .sheet(isPresented: $showWhatsNew) {
            AppReleaseSheet(prompt: .whatsNew)
        }
        .alert(item: $activeAlert) { alert in
            Alert(
                title: Text(alert.title),
                message: Text(alert.message),
                dismissButton: .default(Text(strings.common("common_ok")))
            )
        }
        .onChange(of: premium.purchaseError) { _, error in
            guard let error else { return }
            activeAlert = SettingsAlert(
                title: strings.settings("settings_subscription_tools"),
                message: error
            )
        }
    }

    @ToolbarContentBuilder
    private var settingsToolbar: some ToolbarContent {
        ToolbarItem(placement: .principal) {
            Text(strings.settings("settings_title"))
                .font(.headline.weight(.semibold))
                .foregroundStyle(.primary)
                .accessibilityIdentifier("settings.header.title")
                .accessibilityAddTraits(.isHeader)
        }

        if #available(iOS 27.1, *), horizontalSizeClass == .regular {
            ToolbarItem(placement: .topBarPinnedTrailing) {
                SettingsCloseButton(action: closeSettings)
            }
        } else {
            ToolbarItem(placement: .topBarTrailing) {
                SettingsCloseButton(action: closeSettings)
            }
        }
    }

    private func openManageSubscription() {
        Task { await SubscriptionLifecycleObserver.shared.showManageSubscriptions() }
    }

    private func closeSettings() {
        if let onClose {
            onClose()
        } else {
            withAnimation(.easeInOut(duration: 0.15)) {
                appState.activeTab = .library
            }
        }
    }

    private func restorePurchases() {
        Task {
            let problem = await premium.restore()
            activeAlert = SettingsAlert(
                title: strings.settings("settings_subscription_tools"),
                message: problem ?? strings.settings("settings_subscription_restore_success")
            )
        }
    }

    @ViewBuilder
    private func destination(for route: SettingsRoute) -> some View {
        switch route {
        case .ocrSettings:
            OCREngineSettingsView()
        case .appPreferences:
            AppPreferencesSettingsView()
                .environmentObject(appState)
        case .themes:
            SeasonalThemeGalleryView()
                .environmentObject(appState)
        case .security:
            SecuritySettingsView()
                .environmentObject(appState)
        case .cloud:
            CloudSettingsView()
                .environmentObject(appState)
        case .export:
            ExportSettingsView()
        case .studio:
            StudioAppsView()
        case .information:
            SettingsArticleView(article: .information)
        case .privacy:
            SettingsArticleView(article: .privacy)
        case .terms:
            SettingsArticleView(article: .terms)
        case .subscriptionTerms:
            SettingsArticleView(article: .subscriptionTerms)
        case .support:
            SupportSettingsView(onSendFeedback: sendFeedback, onRate: requestRating)
        case .faq:
            FAQSettingsView()
        #if DEBUG && targetEnvironment(simulator)
        case .developer:
            DeveloperSettingsView()
        #endif
        }
    }

    private func sendFeedback() {
        ReviewFeedbackCoordinator.shared.presentManualFeedback()
    }

    private func requestRating() {
        openURL(AppReviewManager.shared.writeReviewURL) { accepted in
            if !accepted {
                activeAlert = SettingsAlert(
                    title: strings.settings("settings_rating_unavailable_title"),
                    message: strings.settings("settings_rating_unavailable_message")
                )
            }
        }
    }

    private func consumeThemeDeepLink() {
        guard appState.pendingThemeDeepLink != nil, !isConsumingThemeDeepLink else { return }
        isConsumingThemeDeepLink = true
        Task { @MainActor in
            await Task.yield()
            guard appState.pendingThemeDeepLink != nil else {
                isConsumingThemeDeepLink = false
                return
            }
            navigationPath = NavigationPath()
            navigationPath.append(SettingsRoute.themes)
            isConsumingThemeDeepLink = false
        }
    }
}

// MARK: - Routing and configuration

enum SettingsRoute: Hashable, CaseIterable {
    case ocrSettings
    case appPreferences
    case themes
    case security
    case cloud
    case export
    case studio
    case information
    case privacy
    case terms
    case subscriptionTerms
    case support
    case faq
    #if DEBUG && targetEnvironment(simulator)
    case developer
    #endif

    var accessibilityIdentifier: String {
        switch self {
        case .ocrSettings: "settings.route.ocrSettings"
        case .appPreferences: "settings.route.appPreferences"
        case .themes: "settings.route.themes"
        case .security: "settings.route.security"
        case .cloud: "settings.route.cloud"
        case .export: "settings.route.export"
        case .studio: "settings.route.studio"
        case .information: "settings.route.information"
        case .privacy: "settings.route.privacy"
        case .terms: "settings.route.terms"
        case .subscriptionTerms: "settings.route.subscriptionTerms"
        case .support: "settings.route.support"
        case .faq: "settings.route.faq"
        #if DEBUG && targetEnvironment(simulator)
        case .developer: "settings.route.developer"
        #endif
        }
    }

}

enum SettingsSupportConfiguration {
    static let email: String? = AppEngagementConfig.maskID.feedbackRecipient

    static func feedbackURL(recipient: String, subject: String, body: String) -> URL? {
        var components = URLComponents()
        components.scheme = "mailto"
        components.path = recipient
        components.queryItems = [
            URLQueryItem(name: "subject", value: subject),
            URLQueryItem(name: "body", value: body)
        ]
        return components.url
    }
}

#Preview {
    SettingsView()
        .environmentObject(AppState())
        .environmentObject(SeasonalThemeCoordinator.shared)
}
