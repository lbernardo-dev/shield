import SwiftUI
import UIKit

// MARK: - ContentView

struct ContentView: View {
  @EnvironmentObject var appState: AppState
  @EnvironmentObject private var seasonalThemes: SeasonalThemeCoordinator
  @Environment(\.scenePhase) private var scenePhase
  @Environment(\.colorScheme) private var scheme
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @ObservedObject private var cloud = CloudSyncManager.shared
  @ObservedObject private var premium = PremiumManager.shared
  @State private var asoOverlayPresented = true
  @State private var showSplash = LaunchSplashState.shouldPresent
  @State private var themeTransition: SeasonalThemeID?
  @State private var showAnalyticsConsent = false
  #if DEBUG
    @State private var releasePrompt = AppReleasePrompt.screenshotScene
  #else
    @State private var releasePrompt: AppReleasePrompt?
  #endif
  /// After a failed check, not before this moment.
  @State private var nextAppStoreCheck: Date = .distantPast
  /// After the first unlock the workspace stays alive under the lock, so nothing being edited is lost.
  @State private var hasOpenedWorkspace = false

  private var isASOOverlayActive: Bool {
    #if DEBUG
      guard ASOScreenshotMode.isEnabled, asoOverlayPresented else { return false }
      return ["paywall", "batch", "08-batch-processing", "08", "batch-review-queue", "profile"]
        .contains(ASOScreenshotMode.scene)
    #else
      return false
    #endif
  }

  var body: some View {
    ZStack {
      if sessionStage == .ready || (sessionStage == .locked && hasOpenedWorkspace) {
        let editorNeedsBoundaryResolution =
          premium.accessState.isReadOnly
          && appState.activeEditorDocumentID != nil
        if let issue = appState.libraryIssue {
          LibraryRecoveryView(issue: issue)
            .transition(.opacity)
        } else if premium.isPro || premium.accessState.hasFullAccess || editorNeedsBoundaryResolution {
          AuthenticatedShellView(appState: appState)
            .transition(.opacity)
            .accessibilityHidden(isASOOverlayActive)
        } else if premium.isResolvingSubscription || !premium.hasResolvedSubscription
          || premium.accessState == .verifying
        {
          ZStack {
            ShieldTheme.pageBackground(scheme).ignoresSafeArea()
            ShieldLoadingView(
              mood: .working,
              message: LanguageManager.shared.auth("access_loading_maskid")
            )
          }
          .transition(.opacity)
        } else {
          AccessGateRootView()
            .environmentObject(appState)
            .transition(.opacity)
        }
      }

      if sessionStage == .locked && !hasOpenedWorkspace {
        LockScreenView(isBlockedBySplash: showSplash)
          .transition(.opacity)
      }

      if sessionStage == .onboarding {
        OnboardingFlowView()
          .transition(.opacity)
      }

      if showSplash {
        SplashView(onFinished: dismissSplash)
          .transition(.opacity)
          .zIndex(9_000)
      }

      ReviewFeedbackBridge(
        isPresentationAllowed: sessionStage == .ready && premium.accessState.hasFullAccess
      )
      .zIndex(30_000)

      #if DEBUG
        if ASOScreenshotMode.isEnabled, ASOScreenshotMode.scene == "paywall", asoOverlayPresented {
          PaywallView(isPresented: $asoOverlayPresented, trigger: .manual)
            .environmentObject(appState)
            .zIndex(20_000)
        }

        if ASOScreenshotMode.isEnabled,
          ASOScreenshotMode.scene == "batch" || ASOScreenshotMode.scene == "08-batch-processing"
            || ASOScreenshotMode.scene == "08" || ASOScreenshotMode.scene == "batch-review-queue",
          asoOverlayPresented
        {
          BatchRedactView(isPresented: $asoOverlayPresented)
            .environmentObject(appState)
            .zIndex(20_000)
        }

        if ASOScreenshotMode.isEnabled, ASOScreenshotMode.scene == "profile", asoOverlayPresented {
          UserProfileView()
            .environmentObject(appState)
            .zIndex(20_000)
        }
      #endif
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(
      SecurityOverlay(
        content: securityOverlayContent, appState: appState, seasonalThemes: seasonalThemes,
        notice: $appState.notice)
    )
    .onChange(of: sessionStage, initial: true) { _, stage in
      if stage == .ready {
        hasOpenedWorkspace = true
        appState.consumeDeferredNavigationIfReady()
      }
      if stage == .onboarding { hasOpenedWorkspace = false }
    }
    .onChange(of: premium.accessState.hasFullAccess) { _, hasAccess in
      if hasAccess && sessionStage == .ready {
        appState.consumeDeferredNavigationIfReady()
      }
    }
    .overlay(alignment: .top) {
      if let themeTransition {
        SeasonalThemeChangeOverlay(themeID: themeTransition)
          .padding(.top, ShieldTheme.s4)
          .padding(.horizontal, ShieldTheme.s4)
          .zIndex(40_000)
          .transition(.move(edge: .top).combined(with: .opacity))
      }
    }
    .animation(
      (reduceMotion || seasonalThemes.isReducingDecorativeEffects)
        ? nil : .easeInOut(duration: 0.3), value: sessionStage
    )
    .preferredColorScheme(appState.requestedScheme)
    .environment(\.reduceDecorativeEffects, seasonalThemes.isReducingDecorativeEffects)
    .environment(
      \.seasonalInvitationAllowed,
      sessionStage == .ready && premium.accessState.hasFullAccess && !showSplash
        && !appState.showCapture && !showAnalyticsConsent && releasePrompt == nil
        && scenePhase == .active
    )
    .task(id: canPresentRelease) { await presentReleaseIfNeeded() }
    .onChange(of: scheme, initial: true) { appState.systemAppearanceChanged() }
    .onChange(of: scenePhase) { _, newPhase in
      if newPhase == .active { appState.systemAppearanceChanged() }
      handleScenePhaseChange(newPhase)
    }
    .onAppear {
      guard showSplash else { return }
      LaunchSplashState.hasBeenPresented = true
    }
    .onAppear(perform: presentAnalyticsConsentIfNeeded)
    .task {
      seasonalThemes.refresh(
        isPro: premium.isPro,
        hasResolvedEntitlement: premium.hasResolvedSubscription
      )
      appState.applySeasonalThemeAppearance(for: seasonalThemes.activeThemeID)
      syncSeasonalThemeIcon()
      seasonalThemes.setSceneActive(true)
    }
    .onChange(of: seasonalThemes.activeThemeID) { _, newTheme in
      appState.applySeasonalThemeAppearance(for: newTheme)
      syncSeasonalThemeIcon()
      withAnimation(
        (reduceMotion || seasonalThemes.isReducingDecorativeEffects) ? nil : ShieldMotion.navigation
      ) {
        themeTransition = newTheme
      }
      let displayedTheme = newTheme
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.72) {
        guard themeTransition == displayedTheme else { return }
        withAnimation(
          (reduceMotion || seasonalThemes.isReducingDecorativeEffects)
            ? nil : ShieldMotion.navigation
        ) {
          themeTransition = nil
        }
      }
    }
    .onChange(of: seasonalThemes.activeScheduledThemeID) { _, _ in
      Task { await premium.loadProducts() }
    }
    .onChange(of: premium.isPro) { _, isPro in
      seasonalThemes.refresh(
        isPro: isPro,
        hasResolvedEntitlement: premium.hasResolvedSubscription
      )
      appState.applySeasonalThemeAppearance(for: seasonalThemes.activeThemeID)
      syncSeasonalThemeIcon()
      appState.refreshWidgetSnapshot()
      if isPro, sessionStage == .ready {
        cloud.syncOnForeground(appState: appState)
      }
    }
    .onChange(of: premium.hasResolvedSubscription) { _, isResolved in
      seasonalThemes.refresh(
        isPro: premium.isPro,
        hasResolvedEntitlement: isResolved
      )
      appState.applySeasonalThemeAppearance(for: seasonalThemes.activeThemeID)
      syncSeasonalThemeIcon()
    }
    .onChange(of: showSplash) { _, isShowing in
      if !isShowing { presentAnalyticsConsentIfNeeded() }
    }
    .sheet(isPresented: $showAnalyticsConsent) {
      AnalyticsConsentView { granted in
        FirebaseIntegration.setAnalyticsConsent(granted)
        showAnalyticsConsent = false
      }
      .preferredColorScheme(appState.requestedScheme)
    }
    .sheet(item: $releasePrompt) { prompt in
      AppReleaseSheet(prompt: prompt, icon: premium.isPro ? appState.currentAppIcon : .base)
        .preferredColorScheme(appState.requestedScheme)
    }
    // Keep the capture presentation hosted by the stable app root. The
    // authenticated navigation tree is intentionally rebuilt when the
    // active tab, language, or managed theme changes; hosting this cover
    // there can swallow a tap made immediately after returning from
    // Settings even though the scan button remains hittable.
    .fullScreenCover(
      isPresented: Binding(
        get: { appState.showCapture },
        set: { appState.showCapture = $0 }
      )
    ) {
      CaptureView()
        .environmentObject(appState)
        .overlay {
          if !premium.accessState.hasFullAccess {
            CaptureAccessBoundaryOverlay()
              .environmentObject(appState)
          }
        }
    }
  }

  private var canPresentRelease: Bool {
    let arguments = ProcessInfo.processInfo.arguments
    return !arguments.contains("-ui-testing")
      && !arguments.contains("-aso-screenshots")
      && scenePhase == .active
      && sessionStage == .ready
      && appState.activeTab == .library
      && appState.activeEditorDocumentID == nil
      && appState.selectedDoc == nil
      && appState.activeTab != .vault
      && !appState.showCapture
      && !showAnalyticsConsent
      && !showSplash
      && releasePrompt == nil
  }

  private func presentReleaseIfNeeded() async {
    guard canPresentRelease else { return }
    do {
      // Let the startup and consent presentations finish transitioning.
      try await Task.sleep(for: .milliseconds(600))
      if AppRelease.hasUnseenNotes() {
        releasePrompt = .whatsNew
        return
      }

      guard AppStoreUpdate.canCheck(), Date.now >= nextAppStoreCheck else { return }
      let available = try await AppStoreUpdate.availableVersion()
      try Task.checkCancellation()
      AppStoreUpdate.markChecked()
      if let available, AppStoreUpdate.canRemind(about: available) {
        releasePrompt = .update(available)
      }
    } catch {
      guard !Task.isCancelled else { return }
      nextAppStoreCheck = .now.addingTimeInterval(15 * 60)
    }
  }

  private var securityOverlayContent: SecurityOverlayContent {
    guard !showSplash else { return .none }
    if sessionStage == .locked && hasOpenedWorkspace { return .lock }
    guard sessionStage == .ready else { return .none }
    if scenePhase == .background { return .privacy }
    if scenePhase == .inactive && !appState.isAuthorizingVault && !appState.isAuthorizingWorkspace {
      return .privacy
    }
    return appState.vaultPINPrompt.map { .vaultPIN($0) } ?? .none
  }

  private var sessionStage: SessionStage {
    if !appState.isOnboarded { return .onboarding }
    if !appState.isAuthenticated { return .locked }
    return .ready
  }

  private func syncSeasonalThemeIcon() {
    // Until the plan is known, a Pro icon must not be taken away.
    guard premium.hasResolvedSubscription else { return }
    appState.applySeasonalThemeIcon(for: seasonalThemes.activeThemeID, isPro: premium.isPro)
  }

  private func handleScenePhaseChange(_ newPhase: ScenePhase) {
    appState.handleScenePhaseChange(newPhase)
    seasonalThemes.setSceneActive(newPhase == .active)
    premium.refreshTemporalAccess()

    guard newPhase == .active else {
      return
    }
    appState.syncAppIconWithSystem()
    seasonalThemes.refresh(
      isPro: premium.isPro,
      hasResolvedEntitlement: premium.hasResolvedSubscription
    )
    appState.applySeasonalThemeAppearance(for: seasonalThemes.activeThemeID)
    syncSeasonalThemeIcon()

    Task { await premium.refreshCloudKitPremiumAccess() }

    guard sessionStage == .ready else { return }
    cloud.syncOnForeground(appState: appState)
    Task {
      await premium.updateProStatus()
      await premium.loadProducts()
      await SubscriptionLifecycleObserver.shared.refresh()
    }
  }

  private func dismissSplash() {
    withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.45)) {
      showSplash = false
    }
  }

  private func presentAnalyticsConsentIfNeeded() {
    let arguments = ProcessInfo.processInfo.arguments
    let forcedForTesting = arguments.contains("-show-analytics-consent")
    // Product analytics is off by default and can be enabled from Privacy
    // Settings. Never put a consent sheet in front of the first document
    // task; this forced path exists only for the consent UI test.
    guard forcedForTesting,
      !showSplash,
      sessionStage == .ready
    else {
      return
    }
    showAnalyticsConsent = true
  }
}

private struct CaptureAccessBoundaryOverlay: View {
  @EnvironmentObject private var appState: AppState
  @StateObject private var premium = PremiumManager.shared
  @Environment(\.colorScheme) private var scheme
  @State private var showPlans = false


  private var canOpenPlans: Bool {
    switch premium.accessState {
    case .readOnlyRecovery, .mandatoryPaywall, .storageUnavailable, .verifying:
      true
    case .newUserNotice, .existingUserNotice, .temporaryFullAccess, .purchased:
      false
    }
  }

  private var boundaryMessage: String {
    switch premium.accessState {
    case .newUserNotice, .existingUserNotice:
      return LanguageManager.shared.auth("access_this_capture_or_import_has_not")
    default:
      return LanguageManager.shared.auth("access_this_capture_or_import_has_not_2")
    }
  }

  var body: some View {
    VStack(spacing: ShieldTheme.s4) {
      Image(systemName: "doc.text.magnifyingglass")
        .shieldFont(34, weight: .semibold)
        .foregroundStyle(ShieldTheme.accentColor(scheme))
        .accessibilityHidden(true)
      Text(LanguageManager.shared.auth("access_temporary_access_paused"))
        .shieldHeading(24)
        .multilineTextAlignment(.center)
        .foregroundStyle(ShieldTheme.primary(scheme))
      Text(boundaryMessage)
        .shieldFont(15)
        .multilineTextAlignment(.center)
        .foregroundStyle(ShieldTheme.secondary(scheme))
        .fixedSize(horizontal: false, vertical: true)

      if canOpenPlans {
        ShieldButton(label: LanguageManager.shared.auth("access_view")) { showPlans = true }
          .accessibilityIdentifier("access.captureBoundary.plans")
      }

      ShieldButton(label: LanguageManager.shared.auth("access_return_to_my_documents"), style: .secondary) {
        appState.showCapture = false
      }
      .accessibilityIdentifier("access.captureBoundary.recovery")
    }
    .padding(ShieldTheme.s5)
    .frame(maxWidth: 560)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(ShieldTheme.pageBackground(scheme).ignoresSafeArea())
    .sheet(isPresented: $showPlans) {
      PaywallView(
        isPresented: $showPlans,
        trigger: .manual,
        isMandatoryAccess: true,
        onRecoverOwnData: { appState.showCapture = false }
      )
      .environmentObject(appState)
    }
  }
}

private struct AccessGateRootView: View {
  @EnvironmentObject private var appState: AppState
  @StateObject private var premium = PremiumManager.shared
  @State private var showRecovery = false
  @State private var showPlans = false
  @State private var selectedDocument: DocumentItem?
  @State private var documentToDelete: DocumentItem?
  @State private var showDeleteAllConfirmation = false
  @State private var showPrivacy = false
  @State private var showTerms = false
  @State private var showSubscriptionTerms = false
  @State private var showAppearance = false
  @State private var showVault = false
  @State private var accessStartFailed = false


  var body: some View {
    Group {
      switch premium.accessState {
      case .verifying:
        if showRecovery {
          recoveryScreen(until: nil, storageIssue: false, verificationIssue: true)
        } else {
          statusScreen(
            title: LanguageManager.shared.auth("access_checking_access"),
            detail: LanguageManager.shared.auth("access_we_are_checking_purchases_linked_to")
          )
        }
      case .newUserNotice where !accessStartFailed:
        // The trial has no card and no time limit: it starts by itself. Home and Settings show what is left.
        ShieldLoadingView(
          mood: .greeting,
          message: LanguageManager.shared.auth("access_opening_maskid")
        )
        .onAppear { accessStartFailed = !premium.startTemporaryAccess() }
      case .newUserNotice, .existingUserNotice:
        if showPlans {
          PaywallView(isPresented: $showPlans, trigger: .manual)
            .environmentObject(appState)
        } else {
          accessNotice
        }
      case .readOnlyRecovery(let until):
        if showPlans {
          PaywallView(
            isPresented: .constant(true),
            trigger: .manual,
            isMandatoryAccess: true,
            onRecoverOwnData: { showPlans = false }
          )
          .environmentObject(appState)
        } else {
          recoveryScreen(until: until, storageIssue: false)
        }
      case .mandatoryPaywall:
        if premium.isPro || premium.accessState.hasFullAccess {
          Color.clear
        } else if showRecovery {
          recoveryScreen(until: nil, storageIssue: false)
        } else {
          PaywallView(
            isPresented: .constant(true),
            trigger: .manual,
            isMandatoryAccess: true,
            onRecoverOwnData: { showRecovery = true }
          )
          .environmentObject(appState)
        }
      case .storageUnavailable:
        recoveryScreen(until: nil, storageIssue: true)
      case .temporaryFullAccess, .purchased:
        ShieldLoadingView(
          mood: .greeting,
          message: LanguageManager.shared.auth("access_opening_maskid")
        )
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(ShieldTheme.pageBackground(appState.preferredScheme).ignoresSafeArea())
    .preferredColorScheme(appState.requestedScheme)
    .sheet(item: $selectedDocument) { document in
      EditorView(doc: document, isReadOnly: true)
        .environmentObject(appState)
    }
    .sheet(isPresented: $showPrivacy) {
      SettingsPageSheet(isPresented: $showPrivacy) { SettingsArticleView(article: .privacy) }
        .environmentObject(appState)
    }
    .sheet(isPresented: $showTerms) {
      SettingsPageSheet(isPresented: $showTerms) { SettingsArticleView(article: .terms) }
        .environmentObject(appState)
    }
    .sheet(isPresented: $showSubscriptionTerms) {
      SettingsPageSheet(isPresented: $showSubscriptionTerms) { SettingsArticleView(article: .subscriptionTerms) }
        .environmentObject(appState)
    }
    .sheet(isPresented: $showAppearance) {
      SettingsPageSheet(isPresented: $showAppearance) {
        AppPreferencesSettingsView()
      }
      .environmentObject(appState)
    }
    .sheet(isPresented: $showVault) {
      NavigationStack {
        VaultView()
          .environmentObject(appState)
      }
    }
    .confirmationDialog(
      LanguageManager.shared.auth("access_delete_this_document"),
      isPresented: Binding(
        get: { documentToDelete != nil },
        set: { if !$0 { documentToDelete = nil } }
      ),
      titleVisibility: .visible
    ) {
      Button(LanguageManager.shared.auth("access_delete_document"), role: .destructive) {
        if let documentToDelete { appState.deleteDocument(documentToDelete) }
        documentToDelete = nil
      }
      Button(LanguageManager.shared.auth("access_cancel"), role: .cancel) { documentToDelete = nil }
    }
    .confirmationDialog(
      LanguageManager.shared.auth("access_delete_all_your_documents"),
      isPresented: $showDeleteAllConfirmation,
      titleVisibility: .visible
    ) {
      Button(LanguageManager.shared.auth("access_delete_all_data"), role: .destructive) {
        appState.withVaultAccess(isNeeded: !appState.vaultDocuments.isEmpty) {
          appState.deleteAllDocuments()
        }
      }
      Button(LanguageManager.shared.auth("access_cancel"), role: .cancel) {}
    } message: {
      Text(
        LanguageManager.shared.auth("access_this_removes_documents_saved_on_this"))
    }
    .task {
      await premium.updateProStatus()
    }
  }

  private var accessNotice: some View {
    ScrollView {
      VStack(spacing: ShieldTheme.s5) {
        CharacterSpot(mood: .greeting, size: 120) {
          MaskIDIdentityMark(size: 76, presentation: .staticMark, treatment: .compact)
            .accessibilityHidden(true)
        }
        Text(noticeTitle)
          .shieldHeading(28)
          .multilineTextAlignment(.center)
          .foregroundStyle(ShieldTheme.primary(appState.preferredScheme))
        Text(noticeBody)
          .shieldFont(16)
          .multilineTextAlignment(.center)
          .fixedSize(horizontal: false, vertical: true)
          .foregroundStyle(ShieldTheme.secondary(appState.preferredScheme))

        VStack(alignment: .leading, spacing: ShieldTheme.s4) {
          noticeTerm("doc.on.doc", noticeTermOne)
          noticeTerm("creditcard", noticeTermTwo)
          noticeTerm("lock.shield", noticeTermThree)
        }
        .padding(ShieldTheme.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .shieldSettingsCard()

        if accessStartFailed {
          Label(
            LanguageManager.shared.auth("access_the_access_start_could_not_be"),
            systemImage: "exclamationmark.triangle.fill"
          )
          .shieldFont(15)
          .foregroundStyle(ShieldTheme.warning)
          .fixedSize(horizontal: false, vertical: true)
        }

        legalActions
      }
      .frame(maxWidth: 560)
      .frame(maxWidth: .infinity)
      .padding(.horizontal, ShieldTheme.s5)
      .padding(.vertical, ShieldTheme.s5)
    }
    .scrollBounceBehavior(.basedOnSize)
    .safeAreaInset(edge: .bottom, spacing: 0) {
      VStack(spacing: ShieldTheme.s1) {
        ShieldButton(label: startButtonTitle) {
          accessStartFailed = !premium.startTemporaryAccess()
        }
        .accessibilityIdentifier("access.notice.start")
        HStack(spacing: ShieldTheme.s2) {
          accessLink("access_view_and_price", id: "access.notice.plans") { showPlans = true }
          accessLink("access_view_or_export_my_documents", id: "access.notice.recovery") { showRecovery = true }
        }
      }
      .dynamicTypeSize(...DynamicTypeSize.accessibility1)
      .frame(maxWidth: 560)
      .padding(.horizontal, ShieldTheme.s5)
      .padding(.top, ShieldTheme.s2)
      .frame(maxWidth: .infinity)
      .bottomBarFade(appState.preferredScheme)
    }
  }

  private func noticeTerm(_ icon: String, _ text: String) -> some View {
    HStack(alignment: .firstTextBaseline, spacing: ShieldTheme.s3) {
      Image(systemName: icon)
        .foregroundStyle(ShieldTheme.accentColor(appState.preferredScheme))
        .frame(width: 24)
        .accessibilityHidden(true)
      Text(text).foregroundStyle(ShieldTheme.primary(appState.preferredScheme))
    }
    .shieldFont(16, weight: .medium)
    .fixedSize(horizontal: false, vertical: true)
  }

  private func accessLink(_ key: String, id: String, action: @escaping () -> Void) -> some View {
    Button(action: action) {
      Text(LanguageManager.shared.auth(key))
        .shieldFont(15, weight: .semibold)
        .foregroundStyle(ShieldTheme.accentColor(appState.preferredScheme))
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity, minHeight: 44)
        .contentShape(.rect)
    }
    .buttonStyle(ScaleButtonStyle())
    .accessibilityIdentifier(id)
  }

  private var noticeTitle: String {
    LanguageManager.shared.auth("access_temporary_access")
  }

  private var noticeBody: String {
    LanguageManager.shared.auth("access_activate_calendar_days_of_full_access")
  }

  private var noticeTermOne: String {
    LanguageManager.shared.auth("access_free_documents_term")
  }

  private var noticeTermTwo: String {
    LanguageManager.shared.auth("access_no_automatic_renewal_or_charge_when")
  }

  private var noticeTermThree: String {
    LanguageManager.shared.auth("access_your_documents_are_preserved_previous_purchases")
  }

  private var startButtonTitle: String {
    LanguageManager.shared.auth("access_start_days")
  }

  private func statusScreen(title: String, detail: String) -> some View {
    VStack(spacing: ShieldTheme.s4) {
      ShieldLoadingView(mood: .working, message: title, detail: detail, characterSize: 120)
      accessLink("access_view_or_export_my_documents", id: "access.status.recovery") { showRecovery = true }
      accessLink("access_restore_purchases", id: "access.status.restore") {
        Task { appState.notice = await premium.restore() }
      }
      legalActions
    }
    .padding(ShieldTheme.s5)
    .frame(maxWidth: 560)
  }

  private func recoveryScreen(
    until: Date?,
    storageIssue: Bool,
    verificationIssue: Bool = false
  ) -> some View {
    NavigationStack {
      ScrollView {
        VStack(alignment: .leading, spacing: ShieldTheme.s3) {
          Text(
            recoveryMessage(until: until, storageIssue: storageIssue, verificationIssue: verificationIssue)
          )
          .shieldFont(16)
          .foregroundStyle(ShieldTheme.secondary(appState.preferredScheme))
          .fixedSize(horizontal: false, vertical: true)
          .padding(.bottom, ShieldTheme.s2)

          if recoveryDocuments.isEmpty {
            ShieldStateView(
              kind: .empty,
              mood: .resting,
              title: LanguageManager.shared.auth(
                appState.vaultDocuments.isEmpty ? "access_no_saved_documents" : "access_your_documents_are_in_vault"),
              message: LanguageManager.shared.auth(
                appState.vaultDocuments.isEmpty
                  ? "access_local_documents_remain_preserved_unless_you" : "access_unlock_vault_to_view_and_export")
            )
            .frame(maxWidth: .infinity)
          } else {
            ForEach(recoveryDocuments) { document in
              DocumentRow(
                doc: document, lang: appState.language, vaultUnlocked: false,
                action: { selectedDocument = document }
              ) {
                Button(LanguageManager.shared.auth("access_view_and_export"), systemImage: "square.and.arrow.up") {
                  selectedDocument = document
                }
                Button(
                  LanguageManager.shared.auth("access_delete_document"), systemImage: "trash", role: .destructive
                ) {
                  documentToDelete = document
                }
              }
              .accessibilityIdentifier("access.recovery.open.\(document.id)")
            }
          }
        }
        .frame(maxWidth: 700, alignment: .leading)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, ShieldTheme.s4)
        .padding(.bottom, ShieldTheme.s4)
      }
      .background(ShieldTheme.pageBackground(appState.preferredScheme).ignoresSafeArea())
      .navigationTitle(LanguageManager.shared.auth("access_recover_your_data"))
      .toolbar {
        ToolbarItem(placement: .topBarTrailing) { recoveryMenu }
      }
      .safeAreaInset(edge: .bottom, spacing: 0) { recoveryActions(storageIssue: storageIssue) }
    }
  }

  @ViewBuilder
  private func recoveryActions(storageIssue: Bool) -> some View {
    VStack(spacing: ShieldTheme.s2) {
      if case .readOnlyRecovery = premium.accessState, !storageIssue {
        ShieldButton(label: LanguageManager.shared.auth("access_see")) { showPlans = true }
      }
      if case .mandatoryPaywall = premium.accessState, showRecovery {
        ShieldButton(label: LanguageManager.shared.auth("access_back_to")) { showRecovery = false }
      }
      if canReturnToNotice {
        ShieldButton(label: LanguageManager.shared.auth("access_back_to_access_options")) { showRecovery = false }
      }
      if !appState.vaultDocuments.isEmpty {
        ShieldButton(
          label: LanguageManager.shared.auth("access_unlock_vault", "\(appState.vaultDocuments.count)"),
          icon: "lock.shield", style: .secondary
        ) { showVault = true }
        .accessibilityIdentifier("access.recovery.vault")
      }
    }
    .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    .frame(maxWidth: 560)
    .padding(.horizontal, ShieldTheme.s4)
    .padding(.vertical, ShieldTheme.s2)
    .frame(maxWidth: .infinity)
    .bottomBarFade(appState.preferredScheme)
  }

  private var recoveryMenu: some View {
    Menu {
      Button(LanguageManager.shared.auth("access_restore_purchases"), systemImage: "arrow.clockwise") {
        Task { appState.notice = await premium.restore() }
      }
      .disabled(premium.isRestoring)
      if premium.hasManageableSubscription {
        Button(LanguageManager.shared.auth("access_manage_subscription"), systemImage: "creditcard") {
          Task { await SubscriptionLifecycleObserver.shared.showManageSubscriptions() }
        }
      }
      Button(LanguageManager.shared.auth("access_appearance"), systemImage: "paintbrush") { showAppearance = true }
      Section {
        Button(LanguageManager.shared.auth("access_privacy"), systemImage: "hand.raised") { showPrivacy = true }
        Button(LanguageManager.shared.auth("access_terms"), systemImage: "doc.text") { showTerms = true }
        Button(LanguageManager.shared.auth("access_purchase_terms"), systemImage: "doc.text") {
          showSubscriptionTerms = true
        }
        supportLink
      }
      if !appState.documents.isEmpty {
        Section {
          Button(
            LanguageManager.shared.auth("access_delete_all_documents"), systemImage: "trash", role: .destructive
          ) { showDeleteAllConfirmation = true }
        }
      }
    } label: {
      Label(LanguageManager.shared.common("common_more"), systemImage: "ellipsis")
    }
    .tint(ShieldTheme.primary(appState.preferredScheme))
    .accessibilityIdentifier("access.recovery.menu")
  }

  private func recoveryMessage(
    until: Date?,
    storageIssue: Bool,
    verificationIssue: Bool
  ) -> String {
    if verificationIssue {
      return LanguageManager.shared.auth("access_purchase_verification_is_unavailable_right_now")
    }
    if storageIssue {
      return LanguageManager.shared.auth("access_the_local_access_record_could_not")
    }
    if let until {
      let date = until.formatted(
        Date.FormatStyle(date: .long, time: .shortened)
          .locale(Locale(identifier: appState.language.rawValue))
      )
      return LanguageManager.shared.auth("access_maskid_is_in_read_only_mode", "\(date)")
    }
    return LanguageManager.shared.auth("access_commercial_access_has_ended_you_can")
  }

  private var recoveryDocuments: [DocumentItem] {
    appState.documents.filter { !$0.isVaulted }
  }

  private var supportLink: some View {
    Link(destination: ShieldPublicPage.support.localizedURL(for: appState.language)) {
      Label(LanguageManager.shared.settings("settings_support"), systemImage: "lifepreserver")
    }
    .frame(minHeight: 44)
  }

  private var legalActions: some View {
    ViewThatFits(in: .horizontal) {
      HStack(spacing: ShieldTheme.s3) { legalButtons }
      VStack(spacing: 0) { legalButtons }
    }
    .labelStyle(.titleOnly)
    .shieldFont(13, weight: .medium)
    .buttonStyle(.plain)
    .foregroundStyle(ShieldTheme.secondary(appState.preferredScheme))
  }

  @ViewBuilder
  private var legalButtons: some View {
    Button(LanguageManager.shared.auth("access_privacy")) { showPrivacy = true }
      .frame(minHeight: 44)
    Button(LanguageManager.shared.auth("access_terms")) { showTerms = true }
      .frame(minHeight: 44)
    Button(LanguageManager.shared.auth("access_purchase_terms")) { showSubscriptionTerms = true }
      .frame(minHeight: 44)
    supportLink
  }

  private var canReturnToNotice: Bool {
    switch premium.accessState {
    case .verifying, .newUserNotice, .existingUserNotice:
      true
    default:
      false
    }
  }
}

struct PrivacySnapshotShield: View {
  @Environment(\.colorScheme) private var scheme

  var body: some View {
    ZStack {
      SeasonalThemeBackdrop()

      VStack(spacing: ShieldTheme.s4) {
        CharacterSpot(mood: .resting, size: 176, alwaysUnlessHidden: true) {
          MaskIDIdentityMark(
            size: 96,
            presentation: .staticMark,
            treatment: .compact
          )
        }

        VStack(spacing: 8) {
          Text(LanguageManager.shared.common("common_app_name"))
            .shieldHeading(24)
            .foregroundStyle(ShieldTheme.primary(scheme))

          Text(LanguageManager.shared.auth("lock_protection_active"))
            .shieldFont(13, weight: .semibold)
            .foregroundStyle(ShieldTheme.onHighlight)
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .printedCard(fill: ShieldTheme.highlight)
        }
      }
    }
    .accessibilityHidden(true)
  }
}

private enum SessionStage {
  case onboarding
  case locked
  case ready
}

private struct AuthenticatedShellView: View {
  @ObservedObject var appState: AppState
  @Environment(\.horizontalSizeClass) private var horizontalSizeClass
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var splitColumnVisibility: NavigationSplitViewVisibility = .all

  private var isEditing: Bool {
    appState.activeTab != .settings && !appState.showCapture && appState.selectedDoc != nil
  }

  var body: some View {
    ZStack {
      Group {
        if #available(iOS 26.0, *) {
          // One navigation for every width. Swapping it when the window
          // changes size or the device folds would rebuild each screen and
          // lose the place, the open sheet and whatever was being typed.
          adaptiveTabNavigation
        } else if horizontalSizeClass == .regular {
          regularNavigation
        } else if appState.activeTab == .settings {
          // Legacy navigation has a custom footer; settings is presented
          // outside that shell so it cannot cover the final settings rows.
          SettingsView()
            .transition(.move(edge: .trailing))
            .zIndex(20)
        } else {
          legacyCompactNavigation
        }
      }
      // The editor covers this content, so VoiceOver must not reach it.
      .accessibilityHidden(isEditing)

      if isEditing, let doc = appState.selectedDoc
      {
        // The library may hold a newer copy than the one that was tapped.
        EditorView(
          doc: appState.documents.first { $0.id == doc.id && $0.modifiedAt > doc.modifiedAt } ?? doc
        )
          .id(doc.id)
          .accessibilityElement(children: .contain)
          .accessibilityAddTraits(.isModal)
          .transition(.move(edge: .trailing))
          .zIndex(60)
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .animation(reduceMotion ? nil : .easeInOut(duration: 0.28), value: appState.showCapture)
    .animation(
      reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.88),
      value: appState.selectedDoc?.id
    )
    .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: appState.activeTab)
  }

  private func openCapture() {
    guard !appState.showCapture else { return }

    // Tab and toolbar actions can arrive during UIKit's navigation update,
    // especially on iPad's sidebar-adaptable TabView. Defer the root-hosted
    // cover until that update has settled or SwiftUI may drop the request.
    Task { @MainActor in
      await Task.yield()
      guard !appState.showCapture else { return }

      // Clear an editor selection before presenting intake so its
      // transition cannot obscure the capture surface.
      if appState.selectedDoc != nil {
        appState.selectedDoc = nil
        await Task.yield()
      }

      guard !appState.showCapture else { return }
      appState.showCapture = true
    }
  }

  @ViewBuilder
  private var legacyCompactNavigation: some View {
    NavigationStack { tabContent }
      .safeAreaInset(edge: .bottom, spacing: 0) {
        if appState.activeTab != .settings {
          ShieldTabBar(
            selected: $appState.activeTab,
            lang: appState.language
          )
        }
      }
  }

  @ViewBuilder
  private var regularNavigation: some View {
    NavigationSplitView(columnVisibility: $splitColumnVisibility) {
      List {
        ForEach(AppTab.navigationCases) { tab in
          Button {
            selectNativeTab(tab)
          } label: {
            Label(tab.label(lang: appState.language), systemImage: tab.icon)
              .frame(maxWidth: .infinity, alignment: .leading)
          }
          .buttonStyle(.plain)
          .listRowBackground(
            appState.activeTab == tab
              ? ShieldTheme.accentDim(appState.preferredScheme)
              : Color.clear
          )
          .accessibilityValue(
            appState.activeTab == tab
              ? LanguageManager.shared.common("common_selected")
              : ""
          )
          .accessibilityAddTraits(appState.activeTab == tab ? .isSelected : [])
          .accessibilityLabel(tab.label(lang: appState.language))
          .accessibilityIdentifier("tab.\(tab.rawValue)")
        }
      }
      .listStyle(.sidebar)
      .scrollContentBackground(.hidden)
      .background(ShieldTheme.cardBackground(appState.preferredScheme))
      .navigationSplitViewColumnWidth(min: 220, ideal: 260)
      .accessibilityIdentifier("navigation.sidebar")
    } detail: {
      if appState.activeTab == .settings {
        SettingsView(onClose: { selectNativeTab(.library) })
      } else {
        NavigationStack {
          tabContent(for: appState.activeTab)
        }
        .id(appState.activeTab)
        .toolbarBackground(appState.activeTab == .library ? .automatic : .hidden, for: .navigationBar)
      }
    }
    .navigationSplitViewStyle(.balanced)
  }

  /// Let SwiftUI choose the native tab representation on iPad/regular widths.
  /// On iPhone, a persistent Liquid Glass footer keeps all three tabs mounted
  /// with stable identity (preserving Vault lifecycle state) and renders the
  /// prominent Vault action completely red-tinted.
  @available(iOS 26.0, *)
  @ViewBuilder
  private var adaptiveTabNavigation: some View {
    if UIDevice.current.userInterfaceIdiom == .phone {
      compactGlassTabNavigation
    } else {
      nativeTabView
        .toolbarVisibility(
          horizontalSizeClass == .compact && appState.activeTab == .settings
            ? .hidden
            : .automatic,
          for: .tabBar
        )
    }
  }

  @available(iOS 26.0, *)
  private var compactGlassTabNavigation: some View {
    VStack(spacing: 0) {
      ZStack {
        NavigationStack {
          HomeView(onScanTap: openCapture)
        }
        .opacity(appState.activeTab == .library ? 1 : 0)
        .allowsHitTesting(appState.activeTab == .library)
        .accessibilityHidden(appState.activeTab != .library)
        .zIndex(appState.activeTab == .library ? 1 : 0)

        NavigationStack {
          StyleGalleryView()
            .toolbarBackground(.hidden, for: .navigationBar)
        }
        .opacity(appState.activeTab == .gallery ? 1 : 0)
        .allowsHitTesting(appState.activeTab == .gallery)
        .accessibilityHidden(appState.activeTab != .gallery)
        .zIndex(appState.activeTab == .gallery ? 1 : 0)

        NavigationStack {
          VaultView()
            .toolbarBackground(.hidden, for: .navigationBar)
        }
        .opacity(appState.activeTab == .vault ? 1 : 0)
        .allowsHitTesting(appState.activeTab == .vault)
        .accessibilityHidden(appState.activeTab != .vault)
        .zIndex(appState.activeTab == .vault ? 1 : 0)
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .clipped()

      compactFloatingFooter
    }
    .background(ShieldTheme.pageBackground(appState.preferredScheme).ignoresSafeArea())
    .sheet(
      isPresented: Binding(
        get: { appState.activeTab == .settings },
        set: { if !$0 { appState.activeTab = .library } }
      )
    ) {
      SettingsView(onClose: {
        appState.activeTab = .library
      })
      .environmentObject(appState)
      .preferredColorScheme(appState.requestedScheme)
    }
  }

  @available(iOS 26.0, *)
  private var compactFloatingFooter: some View {
    let scheme = appState.preferredScheme
    let vaultActive = appState.activeTab == .vault
    return GlassEffectContainer(spacing: 12) {
      HStack(spacing: 12) {
        HStack(spacing: 4) {
          compactGlassTabButton(.library, scheme: scheme)
          compactGlassTabButton(.gallery, scheme: scheme)
        }
        .padding(3)
        .frame(maxWidth: .infinity)
        .glassEffect(.regular.interactive(), in: .capsule)

        Button {
          selectNativeTab(.vault)
        } label: {
          Image(systemName: vaultActive ? AppTab.vault.filledIcon : AppTab.vault.icon)
            .font(.system(size: 20, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: 54, height: 54)
            .background(
              ShieldTheme.sealRed.opacity(vaultActive ? 1.0 : 0.94),
              in: .circle
            )
            .overlay {
              Circle()
                .strokeBorder(
                  vaultActive ? Color.white.opacity(0.85) : Color.white.opacity(0.32),
                  lineWidth: vaultActive ? 2 : 1
                )
            }
            .contentTransition(.symbolEffect(.replace))
            .scaleEffect(vaultActive && !reduceMotion ? 1.04 : 1.0)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.tint(ShieldTheme.sealRed).interactive(), in: .circle)
        .shadow(
          color: ShieldTheme.sealRed.opacity(vaultActive ? 0.44 : 0.30),
          radius: vaultActive ? 10 : 7,
          y: 3
        )
        .accessibilityLabel(AppTab.vault.label(lang: appState.language))
        .accessibilityValue(vaultActive ? LanguageManager.shared.common("common_selected") : "")
        .accessibilityAddTraits(vaultActive ? .isSelected : [])
        .accessibilityShowsLargeContentViewer {
          Label(AppTab.vault.label(lang: appState.language), systemImage: AppTab.vault.icon)
        }
        .accessibilityIdentifier("tab.\(AppTab.vault.rawValue)")
      }
      .frame(maxWidth: 420)
      .padding(.horizontal, 20)
      .padding(.top, 4)
      .padding(.bottom, 2)
      .frame(maxWidth: .infinity)
    }
    .bottomBarFade(scheme)
    .animation(reduceMotion ? nil : ShieldMotion.press, value: appState.activeTab)
  }

  @available(iOS 26.0, *)
  private func compactGlassTabButton(_ tab: AppTab, scheme: ColorScheme) -> some View {
    let isActive = appState.activeTab == tab
    let activeInk = ShieldTheme.accentColor(scheme)
    let inactiveInk = ShieldTheme.primary(scheme).opacity(scheme == .dark ? 0.88 : 0.78)
    return Button {
      selectNativeTab(tab)
    } label: {
      VStack(spacing: 1.5) {
        Image(systemName: isActive ? tab.filledIcon : tab.icon)
          .font(.system(size: 17, weight: isActive ? .semibold : .regular))
          .contentTransition(.symbolEffect(.replace))
        if !dynamicTypeSize.isAccessibilitySize {
          Text(tab.label(lang: appState.language))
            .shieldFont(10.5, weight: isActive ? .bold : .semibold)
            .lineLimit(1)
        }
      }
      .foregroundStyle(isActive ? activeInk : inactiveInk)
      .frame(maxWidth: .infinity, minHeight: 46)
      .background {
        if isActive {
          Capsule()
            .fill(Color.primary.opacity(scheme == .dark ? 0.16 : 0.09))
        }
      }
      .contentShape(.capsule)
    }
    .buttonStyle(.plain)
    .accessibilityLabel(tab.label(lang: appState.language))
    .accessibilityValue(isActive ? LanguageManager.shared.common("common_selected") : "")
    .accessibilityAddTraits(isActive ? .isSelected : [])
    .accessibilityShowsLargeContentViewer {
      Label(tab.label(lang: appState.language), systemImage: tab.icon)
    }
    .accessibilityIdentifier("tab.\(tab.rawValue)")
  }

  @available(iOS 26.0, *)
  private var nativeTabView: some View {
    TabView(
      selection: Binding(
        get: { appState.activeTab },
        set: { newTab in
          guard newTab != appState.activeTab else { return }
          withAnimation(reduceMotion ? nil : ShieldMotion.press) {
            appState.activeTab = newTab
          }
        }
      )
    ) {
      Tab(value: AppTab.library) {
        NavigationStack {
          HomeView(onScanTap: openCapture)
        }
      } label: {
        Label(AppTab.library.label(lang: appState.language), systemImage: AppTab.library.icon)
          .accessibilityIdentifier("tab.\(AppTab.library.rawValue)")
      }

      Tab(value: AppTab.gallery) {
        NavigationStack {
          StyleGalleryView()
            .toolbarBackground(.hidden, for: .navigationBar)
        }
      } label: {
        Label(AppTab.gallery.label(lang: appState.language), systemImage: AppTab.gallery.icon)
          .accessibilityIdentifier("tab.\(AppTab.gallery.rawValue)")
      }

      if #available(iOS 27.0, *) {
        Tab(value: AppTab.vault, role: .prominent) {
          NavigationStack {
            VaultView()
              .toolbarBackground(.hidden, for: .navigationBar)
          }
        } label: {
          Label(AppTab.vault.label(lang: appState.language), systemImage: AppTab.vault.icon)
            .accessibilityIdentifier("tab.\(AppTab.vault.rawValue)")
        }
      } else {
        Tab(value: AppTab.vault) {
          NavigationStack {
            VaultView()
              .toolbarBackground(.hidden, for: .navigationBar)
          }
        } label: {
          Label(AppTab.vault.label(lang: appState.language), systemImage: AppTab.vault.icon)
            .accessibilityIdentifier("tab.\(AppTab.vault.rawValue)")
        }
      }
    }
    .tabViewStyle(.sidebarAdaptable)
    .tint(ShieldTheme.accentColor(appState.preferredScheme))
    // Three places fit on the bar; an open sidebar would cover the documents on a tall iPad.
    .defaultAdaptableTabBarPlacement(.tabBar)
    .sheet(
      isPresented: Binding(
        get: { appState.activeTab == .settings },
        set: { if !$0 { appState.activeTab = .library } }
      )
    ) {
      SettingsView(onClose: {
        appState.activeTab = .library
      })
      .environmentObject(appState)
      .preferredColorScheme(appState.requestedScheme)
    }
  }

  private func selectNativeTab(_ tab: AppTab) {
    withAnimation(reduceMotion ? nil : ShieldMotion.press) {
      appState.activeTab = tab
    }
  }

  @ViewBuilder
  private var tabContent: some View {
    tabContent(for: appState.activeTab)
  }

  @ViewBuilder
  private func tabContent(for tab: AppTab) -> some View {
    switch tab {
    case .library:
      HomeView(onScanTap: openCapture)
    case .gallery:
      StyleGalleryView()
    case .vault:
      VaultView()
    case .settings:
      SettingsView()
    case .capture:
      Color.clear
    }
  }
}

private enum LaunchSplashState {
  /// Prevents root view reconstruction from replaying the launch overlay.
  static var hasBeenPresented = false

  /// UI tests and ASO screenshot capture exercise underlying screens and must not wait on decorative launch motion.
  static var shouldPresent: Bool {
    !hasBeenPresented
      && !ProcessInfo.processInfo.arguments.contains("-ui-testing")
      && !ProcessInfo.processInfo.arguments.contains("-aso-screenshots")
  }
}

// MARK: - Preview

#Preview {
  ContentView()
    .environmentObject(AppState())
    .environmentObject(SeasonalThemeCoordinator.shared)
}
