import LocalAuthentication
import SwiftUI
import UIKit

// MARK: - HomeView

struct HomeView: View {
  var onScanTap: (() -> Void)? = nil
  @EnvironmentObject var appState: AppState
  @EnvironmentObject private var seasonalThemes: SeasonalThemeCoordinator
  @Environment(\.seasonalInvitationAllowed) private var seasonalInvitationAllowed
  @StateObject private var pm = PremiumManager.shared
  @ObservedObject private var cloud = CloudSyncManager.shared
  @Environment(\.colorScheme) var scheme
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.horizontalSizeClass) private var horizontalSizeClass
  @Environment(\.verticalSizeClass) private var verticalSizeClass
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

  @State private var showAllDocs = false
  @State private var allDocumentsMetric: HomeLibraryMetric = .documents
  @State private var presentedSeasonalInvitationOccurrenceID: String?
  @State private var showPaywall = false
  @State private var showICloudSettings = false
  @State private var showCloudImport = false
  @State private var requestedCloudProvider: ExternalStorageProvider?
  @State private var showBatchRedact = false
  @State private var verticalFoldWidth: CGFloat = 0
  @State private var contentWidth: CGFloat = 0
  @FocusState private var searchFocused: Bool

  // Vault auth flow from recents
  @State private var showVaultAuthForDoc: DocumentItem? = nil
  @State private var pendingDeleteDoc: DocumentItem? = nil
  @State private var newCopyDoc: DocumentItem?
  @State private var deliveredCopiesDoc: DocumentItem?
  @State private var showDeliveredCopies = false
  @ObservedObject private var deliveredCopies = DeliveredCopyStore.shared

  var body: some View {
    ZStack(alignment: .top) {
      SeasonalThemeBackdrop()

      if ShieldTheme.activeThemeID == .halloween2026 {
        SeasonalThemeHomeBackdrop()
          .ignoresSafeArea(edges: .top)
          .accessibilityHidden(true)
      }

      ScrollView(showsIndicators: false) {
        VStack(spacing: ShieldTheme.s5) {
          seasonalInvitation
          if appState.documents.isEmpty {
            welcome
            trialNote
            purposes
            if !deliveredCopies.copies.isEmpty { spaceSection }
            privacyNote
          } else {
            // Beside the sidebar, two columns only fit when names stay readable.
            let isWide = horizontalSizeClass == .regular && contentWidth >= 720
              && !dynamicTypeSize.isAccessibilitySize
            let columns = isWide
              ? AnyLayout(HStackLayout(alignment: .top, spacing: ShieldTheme.s5 + verticalFoldWidth))
              : AnyLayout(VStackLayout(spacing: ShieldTheme.s5))
            columns {
              librarySection
                .frame(maxWidth: .infinity, alignment: .top)
              VStack(spacing: ShieldTheme.s5) {
                trialNote
                purposes
                spaceSection
                privacyNote
              }
              .frame(maxWidth: .infinity, alignment: .top)
            }
          }
        }
        .padding(.top, ShieldTheme.s2)
        .frame(maxWidth: ShieldTheme.workspaceWidth)
        .frame(maxWidth: .infinity)
      }
      .background {
        DuoVerticalDivisionReader(width: $verticalFoldWidth)
      }
      .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { contentWidth = $0 }
      .contentMargins(.bottom, 24, for: .scrollContent)
      .scrollDismissesKeyboard(.interactively)
      .accessibilityIdentifier("home.scroll")
    }
    .preferredColorScheme(appState.requestedScheme)
    .safeAreaInset(edge: .bottom, spacing: 0) {
      // While searching, the room above the keyboard belongs to the results.
      if !searchFocused {
        HomeActionBar(
          onScan: openDocumentIntake,
          onPhotos: { startHomeIntake(from: .photos) },
          onFiles: { startHomeIntake(from: .files) }
        )
      }
    }
    // The editor covers this bar; the system would still offer it to VoiceOver.
    .toolbar(appState.selectedDoc == nil ? .automatic : .hidden, for: .navigationBar)
    .toolbarBackground(ShieldTheme.pageBackground(appState.preferredScheme), for: .navigationBar)
    .toolbarBackground(.visible, for: .navigationBar)
    .toolbar {
      if #available(iOS 27.1, *) {
        ToolbarItem(placement: .topBarLeading) { brand }
          .sharedBackgroundVisibility(.hidden)
          .axisBehavior(.horizontalOnly)
        ToolbarItem(placement: .topBarTrailing) { settingsButton }
          .axisBehavior(.horizontalOnly)
        ToolbarItem(placement: .topBarTrailing) { profileButton }
          .sharedBackgroundVisibility(.hidden)
          .axisBehavior(.horizontalOnly)
      } else if #available(iOS 26.0, *) {
        ToolbarItem(placement: .topBarLeading) { brand }
          .sharedBackgroundVisibility(.hidden)
        ToolbarItem(placement: .topBarTrailing) { settingsButton }
        ToolbarItem(placement: .topBarTrailing) { profileButton }
          .sharedBackgroundVisibility(.hidden)
      } else {
        ToolbarItem(placement: .topBarLeading) { brand }
        ToolbarItem(placement: .topBarTrailing) { settingsButton }
        ToolbarItem(placement: .topBarTrailing) { profileButton }
      }

      if UIDevice.current.userInterfaceIdiom == .pad, onScanTap != nil {
        ToolbarItem(placement: .topBarTrailing) {
          if #available(iOS 26.0, *) {
            Button(action: startToolbarScan) {
              Image(systemName: "camera.viewfinder")
            }
            .buttonStyle(.glassProminent)
            .accessibilityLabel(LanguageManager.shared.capture("capture_scan_document"))
            .accessibilityHint(LanguageManager.shared.capture("capture_scan_accessibility_hint"))
            .accessibilityIdentifier("tab.capture")
          } else {
            Button(action: startToolbarScan) {
              Image(systemName: "camera.viewfinder")
            }
            .buttonStyle(.borderedProminent)
            .accessibilityLabel(LanguageManager.shared.capture("capture_scan_document"))
            .accessibilityHint(LanguageManager.shared.capture("capture_scan_accessibility_hint"))
            .accessibilityIdentifier("tab.capture")
          }
        }
      }
    }
    .sheet(isPresented: $showAllDocs) {
      AllDocumentsView(metric: allDocumentsMetric).environmentObject(appState)
    }
    .sheet(isPresented: $showPaywall) {
      PaywallView(isPresented: $showPaywall, trigger: .settingsUpgrade).environmentObject(appState)
    }
    .sheet(isPresented: $showICloudSettings) {
      SettingsPageSheet(isPresented: $showICloudSettings) {
        CloudSettingsView()
      }
      .environmentObject(appState)
    }
    .sheet(isPresented: $showCloudImport) {
      ExternalStoragePickerSheet(
        isPresented: $showCloudImport,
        initialProvider: requestedCloudProvider,
        onImportURLs: { urls in
          requestedCloudProvider = nil
          appState.pendingSharedImportURLs = urls
          appState.showCapture = true
        }
      ).environmentObject(appState)
    }
    .sheet(isPresented: $showBatchRedact) {
      BatchRedactView(isPresented: $showBatchRedact)
        .environmentObject(appState)
    }
    .alert(
      pendingDeleteDoc?.isVaulted == true
        ? LanguageManager.shared.vault("vault_delete_confirmation_title")
        : LanguageManager.shared.home("home_delete_confirm_title"),
      isPresented: Binding(
        get: { pendingDeleteDoc != nil },
        set: { if !$0 { pendingDeleteDoc = nil } }
      )
    ) {
      Button(LanguageManager.shared.common("common_delete"), role: .destructive) {
        if let doc = pendingDeleteDoc {
          appState.withVaultAccess(for: doc) { appState.deleteDocument(doc) }
        }
        pendingDeleteDoc = nil
      }
      Button(LanguageManager.shared.common("common_cancel"), role: .cancel) {
        pendingDeleteDoc = nil
      }
    } message: {
      Text(
        pendingDeleteDoc?.isVaulted == true
          ? LanguageManager.shared.vault("vault_delete_confirmation_message")
          : LanguageManager.shared.home("home_delete_confirmation_message")
      )
    }
    .documentCopySheets(newCopy: $newCopyDoc, delivered: $deliveredCopiesDoc) { doc in
      if doc.isVaulted { showVaultAuthForDoc = doc } else { appState.selectedDoc = doc }
    }
    .sheet(isPresented: $showDeliveredCopies) {
      DeliveredCopiesView().environmentObject(appState)
    }
    // Vault-authenticated editor for vaulted docs opened from the recents list
    .fullScreenCover(item: $showVaultAuthForDoc) { doc in
      EditorView(doc: doc)
        .environmentObject(appState)
    }
    .onAppear {
      #if DEBUG
        if ASOScreenshotMode.isEnabled {
          showDeliveredCopies = ASOScreenshotMode.scene == "copies"
          if ASOScreenshotMode.scene == "new-copy" { newCopyDoc = appState.documents.first }
        }
      #endif
      Task { @MainActor in
        await Task.yield()
        appState.prepareLocalSearchIndexIfNeeded()
      }
    }
    .onChange(of: appState.searchQuery) { _, _ in
      Task { @MainActor in
        await Task.yield()
        appState.prepareLocalSearchIndexIfNeeded()
      }
    }
  }

  // MARK: - Toolbar

  private var brand: some View {
    HomeToolbarBrandLabel(
      scheme: appState.preferredScheme,
      isHalloween: ShieldTheme.activeThemeID == .halloween2026
    )
  }

  private var profileButton: some View {
    HomeProfileToolbarButton(
      scheme: appState.preferredScheme,
      onToggleLanguage: toggleLanguage,
      onToggleScheme: toggleColorScheme,
      onOpenSettings: openSettings
    )
  }

  private var settingsButton: some View {
    Button(action: openSettings) { Image(systemName: "gearshape") }
      .tint(ShieldTheme.primary(appState.preferredScheme))
      .accessibilityLabel(LanguageManager.shared.common("common_tab_settings"))
      .accessibilityIdentifier("tab.3")
  }

  // MARK: - Seasonal invitation

  @ViewBuilder
  private var seasonalInvitation: some View {
    if shouldShowSeasonalInvitation,
      let definition = seasonalThemes.activeScheduledThemeID.flatMap({
        SeasonalThemeCatalog.definition(for: $0)
      })
    {
      SeasonalEventInvitationCard(
        eventName: eventName(for: definition),
        onApply: { _ = seasonalThemes.acceptCurrentEventTheme() },
        onKeep: seasonalThemes.declineCurrentEventTheme,
        onDismiss: seasonalThemes.dismissCurrentEventInvitation
      )
      .padding(.horizontal, ShieldTheme.s4)
      .onAppear(perform: presentSeasonalInvitation)
      .onDisappear { presentedSeasonalInvitationOccurrenceID = nil }
    }
  }

  private var shouldShowSeasonalInvitation: Bool {
    seasonalInvitationAllowed
      && (seasonalThemes.shouldShowEventInvitation || isPresentedSeasonalInvitationForCurrentEvent)
      && appState.isOnboarded
      && appState.isAuthenticated
      && !appState.showCapture
      && appState.selectedDoc == nil
      && !searchFocused
      && !showAllDocs
      && !showPaywall
      && !showCloudImport
      && !showBatchRedact
      && showVaultAuthForDoc == nil
  }

  private var isPresentedSeasonalInvitationForCurrentEvent: Bool {
    guard seasonalThemes.eventThemePreference == .askEachEvent,
      let occurrenceID = seasonalThemes.activeEventOccurrenceID,
      presentedSeasonalInvitationOccurrenceID == occurrenceID
    else {
      return false
    }
    return seasonalThemes.eventDecisions[occurrenceID] == nil
  }

  private func presentSeasonalInvitation() {
    presentedSeasonalInvitationOccurrenceID = seasonalThemes.activeEventOccurrenceID
    seasonalThemes.markEventInvitationPresented()
  }

  private func eventName(for definition: SeasonalThemeDefinition) -> String {
    guard let key = definition.eventNameKey else {
      return definition.id.title(language: LanguageManager.shared.currentLanguage)
    }
    return LanguageManager.shared.settings(key)
  }

  // MARK: - Sections

  /// First visit: what the app does and where to start.
  private var welcome: some View {
    VStack(spacing: ShieldTheme.s3) {
      CharacterSpot(mood: .idle, size: 160) {
        MaskIDIdentityMark(size: 88, presentation: .staticMark, treatment: .compact)
      }
      Text(LanguageManager.shared.home("home_hero_title"))
        .shieldHeading(28)
        .foregroundStyle(ShieldTheme.primary(appState.preferredScheme))
        .accessibilityAddTraits(.isHeader)
      Text(LanguageManager.shared.home("home_no_documents_subtitle"))
        .shieldFont(16)
        .foregroundStyle(ShieldTheme.secondary(appState.preferredScheme))
    }
    .multilineTextAlignment(.center)
    .fixedSize(horizontal: false, vertical: true)
    .frame(maxWidth: .infinity)
    .padding(.horizontal, ShieldTheme.s5)
    .padding(.vertical, ShieldTheme.s4)
  }

  /// Search, its filters and what they find, together.
  private var librarySection: some View {
    VStack(spacing: ShieldTheme.s3) {
      searchSection
      localSearchIndexStatus
      // A short window shows what was found instead of the categories.
      if !(searchFocused && verticalSizeClass == .compact) { categoryGrid }
      recentsSection
    }
  }

  private var purposes: some View {
    HomePurposesSection(
      scheme: appState.preferredScheme,
      isPro: pm.isPro,
      onSelect: { mode in
        AppState.trackConsentGatedEvent("home_preset_selected", properties: ["mode": mode.rawValue])
        appState.pendingRedactionMode = mode
        openDocumentIntake()
      },
      onBatch: { showBatchRedact = true },
      onPaywall: { showPaywall = true }
    )
  }

  private var spaceSection: some View {
    HomeSpaceSection(
      scheme: appState.preferredScheme,
      isPro: pm.isPro,
      documents: appState.documents,
      cloudStatus: (iCloudStatusText, iCloudStatusColor),
      deliveredCount: deliveredCopies.copies.count,
      onDeliveredCopies: { showDeliveredCopies = true },
      onVault: { withAnimation { appState.activeTab = .vault } },
      onICloud: { openCloud { showICloudSettings = true } },
      onProviders: {
        withAnimation {
          requestedCloudProvider = nil
          showCloudImport = true
        }
      },
      onMetric: { metric in
        appState.activeCategoryID = DocumentCategory.all.rawValue
        appState.searchQuery = ""
        allDocumentsMetric = metric
        showAllDocs = true
      }
    )
  }

  /// The trial starts by itself, so what is left of it is always in sight.
  @ViewBuilder
  private var trialNote: some View {
    if case .temporaryFullAccess(let left, _) = pm.accessState {
      HomeRow(
        scheme: appState.preferredScheme, icon: "gift",
        title: left == 1
          ? LanguageManager.shared.home("home_trial_left_one")
          : LanguageManager.shared.home("home_trial_left_other", left),
        detail: LanguageManager.shared.home("home_trial_detail")
      ) { showPaywall = true }
      .printedCard()
      .padding(.horizontal, ShieldTheme.s4)
      .accessibilityIdentifier("home.trial")
    }
  }

  private var privacyNote: some View {
    Button(action: openSettings) {
      Label(LanguageManager.shared.home("home_processing_local_body"), systemImage: "lock.fill")
        .shieldFont(13)
        .foregroundStyle(ShieldTheme.secondary(appState.preferredScheme))
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .contentShape(.rect)
    }
    .buttonStyle(ScaleButtonStyle())
    .accessibilityHint(LanguageManager.shared.home("home_processing_local_learn_more"))
    .accessibilityIdentifier("home.onDeviceInfo")
    .padding(.horizontal, ShieldTheme.s4 + ShieldTheme.s1)
  }

  /// Cloud storage belongs to Pro; the person sees the offer instead of a dead row.
  private func openCloud(_ action: () -> Void) {
    guard pm.isPro else {
      PremiumManager.recordFeatureGate(.cloudWorkflow, trigger: .settingsUpgrade)
      showPaywall = true
      return
    }
    withAnimation { action() }
  }

  // MARK: - Search

  private var searchSection: some View {
    let current = appState.preferredScheme
    return HStack(spacing: ShieldTheme.s2) {
      Image(systemName: "magnifyingglass")
        .font(.system(size: 16, weight: .medium))
        .foregroundStyle(ShieldTheme.secondary(current))
        .accessibilityHidden(true)

      TextField(
        LanguageManager.shared.home("home_search_content_hint"), text: $appState.searchQuery
      )
      .shieldFont(16)
      .foregroundStyle(ShieldTheme.primary(current))
      .focused($searchFocused)
      .submitLabel(.search)
      .autocorrectionDisabled()
      .onSubmit {
        guard !appState.searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
          return
        }
        AppState.trackConsentGatedEvent("search_submitted", properties: ["source": "home"])
      }
      .frame(minHeight: 48)
      .contentShape(Rectangle())
      .accessibilityLabel(LanguageManager.shared.home("home_search_content_hint"))
      .accessibilityIdentifier("home.searchField")

      if !appState.searchQuery.isEmpty {
        Button {
          appState.searchQuery = ""
          searchFocused = false
        } label: {
          Image(systemName: "xmark.circle.fill")
            .font(.system(size: 16))
            .foregroundStyle(ShieldTheme.tertiary(current))
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(LanguageManager.shared.common("common_clear"))
      }

      Menu {
        Picker(LanguageManager.shared.home("home_filter_sort"), selection: $appState.sortOption) {
          ForEach(SortOption.allCases) { option in
            Label(option.label(lang: appState.language), systemImage: option.icon).tag(option)
          }
        }
        if appState.hasActiveFilter {
          Button(LanguageManager.shared.home("home_clear_filters"), systemImage: "xmark", action: clearFilters)
        }
      } label: {
        Image(systemName: "arrow.up.arrow.down")
          .font(.system(size: 16, weight: .medium))
          .foregroundStyle(ShieldTheme.accentColor(current))
          .frame(width: 44, height: 44)
          .contentShape(Rectangle())
      }
      .accessibilityLabel(LanguageManager.shared.home("home_filter_sort"))
      .accessibilityIdentifier("home.sort")
    }
    .padding(.leading, ShieldTheme.s4)
    .padding(.trailing, ShieldTheme.s1)
    .printedCard(edge: searchFocused ? ShieldTheme.accentColor(current) : nil)
    .animation(reduceMotion ? nil : ShieldMotion.press, value: searchFocused)
    .padding(.horizontal, ShieldTheme.s4)
  }

  private func clearFilters() {
    withAnimation(reduceMotion ? nil : ShieldMotion.state) {
      appState.activeCategoryID = DocumentCategory.all.rawValue
      appState.searchQuery = ""
    }
  }

  @ViewBuilder
  private var localSearchIndexStatus: some View {
    if appState.isPreparingLocalSearchOCR {
      HStack(spacing: ShieldTheme.s2) {
        ProgressView()
          .controlSize(.mini)
          .tint(ShieldTheme.accentInk)
        Text(LanguageManager.shared.home("home_search_preparing"))
          .shieldFont(13, weight: .medium)
          .foregroundStyle(ShieldTheme.secondary(appState.preferredScheme))
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(.horizontal, ShieldTheme.s5)
      .accessibilityElement(children: .combine)
      .accessibilityIdentifier("home.search.indexing")
    }
  }

  // MARK: - Categories

  @State private var showNewCategory = false

  private var categoryGrid: some View {
    ScrollView(.horizontal, showsIndicators: false) {
      HStack(spacing: ShieldTheme.s2) {
        ForEach(DocumentCategory.allCases) { cat in
          categoryChip(
            cat.label(lang: appState.language), icon: cat.icon, id: cat.rawValue,
            identifier: "home.category.\(cat.rawValue)")
        }
        ForEach(appState.customCategories) { cat in
          categoryChip(cat.name, icon: cat.icon, id: cat.id, identifier: "home.category.custom.\(cat.id)")
            .contextMenu {
              Button(role: .destructive) {
                appState.deleteCustomCategory(id: cat.id)
              } label: {
                Label(LanguageManager.shared.common("common_delete_category"), systemImage: "trash")
              }
            }
        }
        ToolChip(title: LanguageManager.shared.common("common_new"), icon: "plus") {
          showNewCategory = true
        }
        .accessibilityIdentifier("home.category.add")
      }
      .padding(.horizontal, ShieldTheme.s4)
    }
    .accessibilityIdentifier("home.categoryGrid")
    .sheet(isPresented: $showNewCategory) {
      NewCategorySheet(isPresented: $showNewCategory)
        .environmentObject(appState)
    }
  }

  private func categoryChip(_ title: String, icon: String?, id: String, identifier: String) -> some View {
    ToolChip(
      title: title, icon: icon ?? "folder",
      state: appState.activeCategoryID == id ? .selected : .normal
    ) {
      withAnimation(reduceMotion ? nil : ShieldMotion.state) { appState.activeCategoryID = id }
    }
    .accessibilityIdentifier(identifier)
  }

  // MARK: - Recents

  private var recentsSection: some View {
    let filtered = appState.filteredDocuments
    return VStack(alignment: .leading, spacing: ShieldTheme.s2) {
      HStack(alignment: .center) {
        HStack(spacing: ShieldTheme.s2) {
          Text(LanguageManager.shared.home(
            appState.searchQuery.isEmpty ? "home_recent_documents" : "home_search_results"))
            .shieldHeading(20)
            .foregroundStyle(ShieldTheme.primary(appState.preferredScheme))
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
          if !filtered.isEmpty {
            Text(filtered.count, format: .number)
              .shieldFont(12, weight: .bold)
              .monospacedDigit()
              .foregroundStyle(ShieldTheme.secondary(appState.preferredScheme))
              .padding(.horizontal, 7)
              .padding(.vertical, 2)
              .background(ShieldTheme.rowBackground(appState.preferredScheme), in: .capsule)
              .overlay {
                Capsule().strokeBorder(ShieldTheme.line(appState.preferredScheme), lineWidth: 1)
              }
              .accessibilityHidden(true)
          }
        }
        Spacer(minLength: ShieldTheme.s3)
        Button {
          allDocumentsMetric = .documents
          showAllDocs = true
        } label: {
          Text(LanguageManager.shared.home("home_see_all"))
            .shieldFont(15, weight: .semibold)
            .foregroundStyle(ShieldTheme.accentColor(appState.preferredScheme))
            .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(LanguageManager.shared.home("home_quick_library"))
        .accessibilityIdentifier("home.allDocuments")
      }

      if filtered.isEmpty {
        ShieldStateView(
          kind: .empty,
          mood: .listening,
          title: LanguageManager.shared.home("home_no_results"),
          message: LanguageManager.shared.home("home_no_results_subtitle"),
          actionLabel: LanguageManager.shared.home("home_clear_filters"),
          action: clearFilters
        )
        .frame(maxWidth: .infinity)
      } else {
        ForEach(filtered.prefix(5)) { recentDocument($0) }
      }
    }
    .padding(.horizontal, ShieldTheme.s4)
  }

  private func recentDocument(_ doc: DocumentItem) -> some View {
    DocumentRow(doc: doc, lang: appState.language, action: { open(doc) }) {
      if !doc.isVaulted {
        Button {
          appState.toggleFavorite(doc)
        } label: {
          Label(
            doc.isFavorite
              ? LanguageManager.shared.home("home_remove_favorite")
              : LanguageManager.shared.home("home_mark_favorite"),
            systemImage: doc.isFavorite ? "star.slash" : "star")
        }
      }
      Button {
        if doc.isVaulted { open(doc) } else { appState.toggleVault(doc) }
      } label: {
        Label(
          doc.isVaulted
            ? LanguageManager.shared.home("home_open_vault")
            : LanguageManager.shared.home("home_move_vault"),
          systemImage: doc.isVaulted ? "lock.open" : "lock")
      }
      DocumentCopyActions(
        onNewCopy: { appState.withVaultAccess(for: doc) { newCopyDoc = doc } },
        onDelivered: { appState.withVaultAccess(for: doc) { deliveredCopiesDoc = doc } })
      Divider()
      Button(role: .destructive) {
        pendingDeleteDoc = doc
      } label: {
        Label(LanguageManager.shared.common("common_delete"), systemImage: "trash")
      }
    }
    .accessibilityIdentifier("home.recentDocument")
  }

  private func open(_ doc: DocumentItem) {
    guard !appState.showCapture, !doc.isLocked else { return }
    if doc.isVaulted {
      appState.withVaultAccess(for: doc) { showVaultAuthForDoc = doc }
    } else {
      appState.prepareSearchNavigation(to: doc)
      appState.selectedDoc = doc
    }
  }

  // MARK: - Cloud status helpers

  private var iCloudStatusText: String {
    let enabled = UserDefaults.standard.bool(forKey: "shield.icloud.enabled")
    guard enabled else {
      return LanguageManager.shared.home("home_icloud_not_enabled")
    }
    if case .syncing = cloud.syncStatus {
      return LanguageManager.shared.settings("settings_syncing")
    }
    if case .error = cloud.syncStatus {
      return LanguageManager.shared.home("home_icloud_error_status")
    }
    if !cloud.isAvailable {
      return LanguageManager.shared.home("home_icloud_unavailable")
    }
    if let last = cloud.lastSyncFormatted {
      return LanguageManager.shared.home("home_icloud_synced_status", last)
    }
    return LanguageManager.shared.home("home_icloud_starting")
  }

  private var iCloudStatusColor: Color {
    let enabled = UserDefaults.standard.bool(forKey: "shield.icloud.enabled")
    guard enabled else { return ShieldTheme.tertiary(appState.preferredScheme) }
    if case .syncing = cloud.syncStatus { return ShieldTheme.accentColor(appState.preferredScheme) }
    if case .error = cloud.syncStatus { return ShieldTheme.warning }
    guard cloud.isAvailable else { return ShieldTheme.warning }
    if cloud.lastSyncFormatted != nil { return ShieldTheme.success }
    return ShieldTheme.secondary(appState.preferredScheme)
  }

  private func toggleLanguage() {
    withAnimation {
      appState.language = appState.language == .es ? .en : .es
    }
  }

  private func toggleColorScheme() {
    withAnimation {
      appState.setRegularAppearanceScheme(appState.preferredScheme == .dark ? .light : .dark)
    }
  }

  private func openDocumentIntake() {
    if let onScanTap {
      onScanTap()
    } else {
      appState.showCapture = true
    }
  }

  private func startHomeIntake(from source: AppState.CaptureDirectLaunchSource) {
    appState.pendingCaptureSource = source
    AppState.trackConsentGatedEvent("home_intake_selected", properties: ["source": source.rawValue])
    openDocumentIntake()
  }

  private func startToolbarScan() {
    AppState.trackConsentGatedEvent("home_intake_selected", properties: ["source": "camera"])
    onScanTap?()
  }

  private func openSettings() {
    withAnimation {
      appState.activeTab = .settings
    }
  }

}

private struct SeasonalEventInvitationCard: View {
  let eventName: String
  let onApply: () -> Void
  let onKeep: () -> Void
  let onDismiss: () -> Void

  @Environment(\.colorScheme) private var scheme
  private var strings: LanguageManager { .shared }

  var body: some View {
    VStack(alignment: .leading, spacing: ShieldTheme.s3) {
      HStack(alignment: .top, spacing: ShieldTheme.s2) {
        Image(systemName: "sparkles")
          .font(.headline.weight(.semibold))
          .foregroundStyle(ShieldTheme.accentColor(scheme))
          .accessibilityHidden(true)
        VStack(alignment: .leading, spacing: ShieldTheme.s1) {
          Text(strings.settings("settings_theme_invitation_title", eventName))
            .font(.subheadline.weight(.bold))
            .foregroundStyle(ShieldTheme.primary(scheme))
            .fixedSize(horizontal: false, vertical: true)
          Text(strings.settings("settings_theme_invitation_detail"))
            .font(.caption)
            .foregroundStyle(ShieldTheme.secondary(scheme))
            .fixedSize(horizontal: false, vertical: true)
        }
        Spacer(minLength: 0)
        Button(action: onDismiss) {
          Image(systemName: "xmark")
            .font(.caption.weight(.bold))
            .foregroundStyle(ShieldTheme.tertiary(scheme))
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(strings.settings("settings_theme_invitation_dismiss"))
      }

      HStack(spacing: ShieldTheme.s2) {
        Button(action: onApply) {
          Text(strings.settings("settings_theme_invitation_apply"))
            .font(.caption.weight(.bold))
            .lineLimit(2)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: 44)
            .foregroundStyle(ShieldTheme.accentText)
            .background(
              ShieldTheme.accent(scheme), in: RoundedRectangle(cornerRadius: ShieldTheme.rSM))
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityIdentifier("home.seasonalTheme.apply")

        Button(action: onKeep) {
          Text(strings.settings("settings_theme_invitation_keep"))
            .font(.caption.weight(.semibold))
            .lineLimit(2)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: 44)
            .foregroundStyle(ShieldTheme.primary(scheme))
            .background(
              ShieldTheme.rowBackground(scheme), in: RoundedRectangle(cornerRadius: ShieldTheme.rSM)
            )
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityIdentifier("home.seasonalTheme.keep")
      }
    }
    .padding(ShieldTheme.s4)
    .shieldSettingsCard()
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier("home.seasonalTheme.invitation")
  }
}

// MARK: - DocumentRow

/// One document in any list: what it is, what is pending, and its actions in sight.
struct DocumentRow<Actions: View>: View {
  let doc: DocumentItem
  let lang: AppLanguage
  var vaultUnlocked: Bool = false
  let action: () -> Void
  @ViewBuilder let actions: () -> Actions
  @EnvironmentObject var appState: AppState
  @Environment(\.dynamicTypeSize) private var typeSize

  private var shouldMask: Bool { doc.isVaulted && !vaultUnlocked }
  private var title: String {
    shouldMask ? LanguageManager.shared.home("home_protected_document") : doc.title
  }

  private var matchingPages: String? {
    guard !shouldMask, !appState.searchQuery.isEmpty else { return nil }
    let pages = doc.matchingOCRPageIndices(for: appState.searchQuery).map { String($0 + 1) }
    guard !pages.isEmpty else { return nil }
    return LanguageManager.shared.home("home_search_pages_found", pages.joined(separator: ", "))
  }

  private var detail: String {
    var parts = [doc.compactDateLabel(lang: lang)]
    if shouldMask {
      parts.insert(LanguageManager.shared.home("home_vaulted"), at: 0)
    } else if max(doc.redactionCount, doc.totalRedactionCount) > 0 {
      let count = max(doc.redactionCount, doc.totalRedactionCount)
      parts.append(LanguageManager.shared.home(count == 1 ? "home_masks_count_one" : "home_masks_count", count))
    }
    return parts.joined(separator: " · ")
  }

  /// Every category keeps its colour. Protected Vault documents use seal red
  /// to match the Vault footer button and hide their category.
  private var folderColor: Color {
    if shouldMask { return ShieldTheme.sealRed }
    guard let index = DocumentCategory.allCases.firstIndex(of: doc.category) else {
      return ShieldTheme.rowBackground(appState.preferredScheme)
    }
    return ShieldTheme.tab(index)
  }

  /// The one thing about this document that needs attention, if any.
  private var status: (text: String, icon: String, color: Color)? {
    let scheme = appState.preferredScheme
    if let matchingPages { return (matchingPages, "text.magnifyingglass", ShieldTheme.accentColor(scheme)) }
    if !shouldMask, !doc.batchReviewPendingPageIndices.isEmpty {
      return (LanguageManager.shared.home("home_review_pending"), "eye", ShieldTheme.warning)
    }
    guard vaultUnlocked else { return nil }
    let strings = LanguageManager.shared
    switch DocumentExpiryReminderManager.shared.status(for: doc) {
    case .expiringSoon(let days):
      return (strings.vault("vault_expires_in", days), "clock.badge.exclamationmark", ShieldTheme.warning)
    case .expired: return (strings.vault("vault_expired"), "exclamationmark.circle", ShieldTheme.danger)
    case .valid: return (strings.vault("vault_valid"), "checkmark.circle", ShieldTheme.success)
    case .notSet: return nil
    }
  }

  var body: some View {
    let scheme = appState.preferredScheme
    HStack(spacing: 0) {
      Button(action: action) {
        HStack(spacing: ShieldTheme.s3) {
          DocumentThumbnailView(
            doc: doc,
            size: CGSize(width: 82, height: 52),
            maxPixelSize: 280,
            contentMode: .fit,
            isVaultUnlocked: vaultUnlocked
          )
          .accessibilityHidden(true)

          VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 6) {
              Text(title)
                .shieldFont(16, weight: .semibold)
                .foregroundStyle(ShieldTheme.primary(scheme))
                .lineLimit(typeSize.isAccessibilitySize ? 4 : 2)
                .fixedSize(horizontal: false, vertical: true)
              if doc.isFavorite, !shouldMask {
                Image(systemName: "star.fill")
                  .font(.system(size: 12))
                  .foregroundStyle(ShieldTheme.accentColor(scheme))
              }
            }
            Text(detail)
              .shieldFont(14)
              .foregroundStyle(ShieldTheme.secondary(scheme))
              .lineLimit(typeSize.isAccessibilitySize ? 3 : 2)
              .fixedSize(horizontal: false, vertical: true)
            if let status {
              Label(status.text, systemImage: status.icon)
                .shieldFont(13, weight: .semibold)
                .foregroundStyle(status.color)
                .lineLimit(typeSize.isAccessibilitySize ? 3 : 2)
                .fixedSize(horizontal: false, vertical: true)
            }
          }
          .multilineTextAlignment(.leading)
          .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.leading, ShieldTheme.s3)
        .padding(.vertical, 10)
        .contentShape(.rect)
      }
      .buttonStyle(ScaleButtonStyle())
      .disabled(doc.isLocked)
      .accessibilityElement(children: .ignore)
      .accessibilityAddTraits(.isButton)
      .accessibilityLabel(title)
      .accessibilityValue([detail, status?.text].compactMap(\.self).joined(separator: ", "))
      .accessibilityHint(
        doc.isLocked
          ? LanguageManager.shared.vault("vault_locked_desc")
          : shouldMask ? LanguageManager.shared.vault("vault_unlock_faceid") : "")

      Menu(content: actions) {
        Image(systemName: "ellipsis")
          .font(.system(size: 17, weight: .semibold))
          .foregroundStyle(ShieldTheme.secondary(scheme))
          .frame(width: 48, height: 52)
          .contentShape(.rect)
      }
      .accessibilityLabel(LanguageManager.shared.home("home_document_actions", title))
      .accessibilityIdentifier("document.actions")
    }
    .folderCard(folderColor)
    .contentShape(.contextMenuPreview, .rect(cornerRadius: ShieldTheme.rMD))
    .contextMenu(menuItems: actions)
    .opacity(doc.isLocked ? 0.7 : 1)
  }
}

// MARK: - NewCategorySheet

struct NewCategorySheet: View {
  @EnvironmentObject var appState: AppState
  @Environment(\.colorScheme) var scheme
  @Binding var isPresented: Bool
  @State private var name = ""
  @State private var selectedIcon = "folder.fill"

  private let icons = [
    "folder.fill", "star.fill", "heart.fill", "bookmark.fill",
    "tag.fill", "house.fill", "person.fill", "briefcase.fill",
    "graduationcap.fill", "car.fill", "airplane", "cross.fill",
    "dollarsign.circle.fill", "building.fill", "camera.fill", "music.note",
  ]

  private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

  var body: some View {
    NavigationStack {
      ZStack {
        SeasonalThemeBackdrop()

        ScrollView(showsIndicators: false) {
          VStack(alignment: .leading, spacing: ShieldTheme.s4) {
            TextField(LanguageManager.shared.home("home_category_name_placeholder"), text: $name)
              .shieldFont(16)
              .foregroundStyle(ShieldTheme.primary(scheme))
              .padding(ShieldTheme.s3)
              .shieldSettingsCard()

            Text(LanguageManager.shared.home("home_icon_uppercase"))
              .shieldFont(12, weight: .bold)
              .foregroundStyle(ShieldTheme.secondary(scheme))
              .textCase(.uppercase)
              .padding(.leading, ShieldTheme.s1)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 48), spacing: ShieldTheme.s2)], spacing: ShieldTheme.s2) {
              ForEach(icons, id: \.self) { icon in
                let isSelected = selectedIcon == icon
                Button { selectedIcon = icon } label: {
                  Image(systemName: icon)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(isSelected ? ShieldTheme.onHighlight : ShieldTheme.primary(scheme))
                    .frame(width: 44, height: 44)
                    .printedCard(fill: isSelected ? ShieldTheme.highlight : nil)
                }
                .buttonStyle(ScaleButtonStyle())
                .accessibilityAddTraits(isSelected ? .isSelected : [])
              }
            }

            ShieldButton(label: LanguageManager.shared.home("home_create_category")) {
              guard !trimmedName.isEmpty else { return }
              appState.addCustomCategory(UserCategory(name: trimmedName, icon: selectedIcon))
              isPresented = false
            }
            .disabled(trimmedName.isEmpty)
          }
          .padding(.horizontal, ShieldTheme.s4)
          .padding(.vertical, ShieldTheme.s4)
        }
      }
      .navigationTitle(LanguageManager.shared.home("home_new_category"))
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button(LanguageManager.shared.common("common_cancel"), systemImage: "xmark") {
            isPresented = false
          }
          .foregroundStyle(ShieldTheme.primary(scheme))
        }
      }
    }
    .preferredColorScheme(appState.requestedScheme)
    .presentationDetents([.medium, .large])
    .presentationDragIndicator(.visible)
  }
}

// MARK: - BatchRedactView

struct BatchRedactView: View {
  @Environment(\.dynamicTypeSize) private var typeSize
  @EnvironmentObject var appState: AppState
  @StateObject private var pm = PremiumManager.shared
  @Environment(\.colorScheme) var scheme
  @Binding var isPresented: Bool

  @State private var selectedIDs: Set<String> = []
  @State private var selectedMode: RedactionMode = .rental
  @State private var isProcessing = false
  @State private var processed = 0
  @State private var failed = 0
  @State private var pagesWithSuggestions = 0
  @State private var pagesWithoutSuggestions = 0
  @State private var showDone = false
  @State private var pendingReviewDocumentID: String?

  private var selectableDocs: [DocumentItem] {
    appState.documents.filter { !$0.isVaulted }
  }

  var body: some View {
    NavigationStack {
      VStack(spacing: 0) {
        if showDone {
          doneState
        } else {
          form
        }
      }
      .navigationTitle(LanguageManager.shared.home("home_batch_pro"))
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button(LanguageManager.shared.capture("capture_cancel")) {
            isPresented = false
          }
          .foregroundStyle(ShieldTheme.accentColor(scheme))
        }
      }
      .background(SeasonalThemeBackdrop())
    }
    .preferredColorScheme(appState.requestedScheme)
    .onAppear {
      let pendingDocuments = appState.documents.filter {
        !$0.isVaulted && !$0.batchReviewPendingPageIndices.isEmpty
      }
      if !pendingDocuments.isEmpty {
        selectedIDs = Set(pendingDocuments.map(\.id))
        processed = pendingDocuments.count
        pagesWithSuggestions = pendingDocuments.reduce(0) {
          $0 + $1.batchSuggestionPageIndices.count
        }
        pagesWithoutSuggestions = pendingDocuments.reduce(0) {
          $0 + max(0, $1.pageCount - $1.batchSuggestionPageIndices.count)
        }
        showDone = true
        return
      }
      #if DEBUG
        if ASOScreenshotMode.isEnabled {
          selectedIDs = Set(selectableDocs.prefix(3).map { $0.id })
        }
      #endif
    }
    .onDisappear {
      guard let pendingReviewDocumentID else { return }
      Task { @MainActor in
        await Task.yield()
        guard let document = appState.documents.first(where: { $0.id == pendingReviewDocumentID })
        else {
          return
        }
        appState.selectedDoc = document
      }
    }
  }

  private var form: some View {
    let modes = RedactionMode.allCases
    let pairCount = modes.count.isMultiple(of: 2) ? modes.count : modes.count - 1
    let pairedModes = Array(modes.prefix(pairCount))
    let oddMode = modes.count.isMultiple(of: 2) ? nil : modes.last
    return ScrollView(showsIndicators: false) {
      VStack(alignment: .leading, spacing: 14) {
        // Mode picker
        VStack(alignment: .leading, spacing: 8) {
          Text(LanguageManager.shared.home("home_batch_redaction_mode"))
            .shieldFont(11, weight: .bold)
            .foregroundStyle(ShieldTheme.tertiary(scheme))
            .tracking(0.5)

          LazyVGrid(columns: [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 260 : 150))], spacing: 8) {
            ForEach(pairedModes, id: \.self) { mode in
              batchModeCard(mode)
            }
          }
          if let oddMode {
            batchModeCard(oddMode)
          }
        }

        // Document picker
        VStack(alignment: .leading, spacing: 8) {
          HStack {
            Text(LanguageManager.shared.home("home_batch_documents_count", selectedIDs.count))
              .shieldFont(13, weight: .bold)
              .foregroundStyle(ShieldTheme.tertiary(scheme))
              .tracking(0.5)
            Spacer()
            Button {
              if selectedIDs.count == selectableDocs.count {
                selectedIDs = []
              } else {
                selectedIDs = Set(selectableDocs.map { $0.id })
              }
            } label: {
              Text(
                selectedIDs.count == selectableDocs.count
                  ? LanguageManager.shared.common("common_deselect_all")
                  : LanguageManager.shared.common("common_select_all")
              )
              .shieldFont(14, weight: .semibold)
              .foregroundStyle(ShieldTheme.accentColor(scheme))
              .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
              .contentShape(Rectangle())
            }
          }

          ForEach(selectableDocs) { doc in
            let isSelected = selectedIDs.contains(doc.id)
            Button {
              if isSelected { selectedIDs.remove(doc.id) } else { selectedIDs.insert(doc.id) }
            } label: {
              HStack(spacing: 12) {
                TicketStub(number: ticketNumber(doc))
                VStack(alignment: .leading, spacing: 2) {
                  Text(doc.title)
                    .shieldHeading(16)
                    .padding(.vertical, 1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                  Text(
                    "\(doc.pageCount) \(LanguageManager.shared.common(doc.pageCount == 1 ? "common_page_singular" : "common_pages_count")) · \(doc.dateLabelLocalized(lang: appState.language))"
                  )
                  .shieldFont(13)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: isSelected ? "checkmark.square" : "square")
                  .font(.system(size: 24, weight: .medium))
                  .contentTransition(.symbolEffect(.replace))
              }
              .foregroundStyle(isSelected ? ShieldTheme.onHighlight : ShieldTheme.primary(scheme))
              .padding(12)
              .printedCard(fill: isSelected ? ShieldTheme.highlight : nil)
            }
            .buttonStyle(ScaleButtonStyle())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(
              "\(doc.title), \(doc.pageCount) \(LanguageManager.shared.common(doc.pageCount == 1 ? "common_page_singular" : "common_pages_count"))"
            )
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : [.isButton])
          }
        }

        Text(LanguageManager.shared.home("home_batch_description"))
          .shieldFont(12)
          .foregroundStyle(ShieldTheme.secondary(scheme))
          .fixedSize(horizontal: false, vertical: true)
      }
      .padding(.horizontal, 16)
      .padding(.vertical, 12)
    }
    .safeAreaInset(edge: .bottom, spacing: 0) {
      ShieldStickyFooter {
        ShieldButton(
          label: isProcessing
            ? LanguageManager.shared.home("home_batch_processing", processed, selectedIDs.count)
            : LanguageManager.shared.home("home_batch_apply_button", selectedIDs.count),
          icon: isProcessing ? nil : "square.stack.3d.up.fill",
          isLoading: isProcessing,
          action: applyBatch
        )
        .disabled(selectedIDs.isEmpty || isProcessing)
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity)
      }
    }
  }

  private func batchModeCard(_ mode: RedactionMode) -> some View {
    let isSelected = selectedMode == mode
    let isLocked = mode.requiresPro && !pm.isPro
    return Button {
      if isLocked {
        PremiumManager.recordFeatureGate(.professionalModes, trigger: .featureLocked)
      } else {
        selectedMode = mode
      }
    } label: {
      HStack(spacing: 8) {
        Image(systemName: isLocked ? "lock.fill" : mode.icon)
          .shieldFont(15, weight: .semibold)
        VStack(alignment: .leading, spacing: 1) {
          Text(mode.label(lang: appState.language))
            .shieldHeading(15)
          Text(mode.subtitle(lang: appState.language))
            .shieldFont(13)
        }
        Spacer(minLength: 0)
      }
      .foregroundStyle(isSelected ? ShieldTheme.onHighlight : ShieldTheme.primary(scheme))
      .multilineTextAlignment(.leading)
      .padding(12)
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
      .printedCard(fill: isSelected ? ShieldTheme.highlight : nil)
    }
    .buttonStyle(ScaleButtonStyle())
    .accessibilityAddTraits(isSelected ? .isSelected : [])
  }

  /// The turn of a chosen document, like the ticket at a counter.
  private func ticketNumber(_ doc: DocumentItem) -> Int? {
    selectableDocs.filter { selectedIDs.contains($0.id) }.firstIndex { $0.id == doc.id }.map { $0 + 1 }
  }

  private var doneState: some View {
    ScrollView {
      VStack(spacing: 20) {
        Image(systemName: failed == 0 ? "doc.text.magnifyingglass" : "exclamationmark")
        .font(.system(size: 40, weight: .semibold))
        .foregroundStyle(ShieldTheme.onHighlight)
        .frame(width: 88, height: 88)
        .printedCard(fill: ShieldTheme.highlight)
        .accessibilityHidden(true)
        VStack(spacing: 6) {
          Text(
            LanguageManager.shared.home(
              failed == 0 ? "home_batch_complete_title" : "home_batch_partial_title")
          )
          .shieldHeading(22)
          .foregroundColor(ShieldTheme.primary(scheme))
          .multilineTextAlignment(.center)
          Text(LanguageManager.shared.home("home_batch_complete_desc", processed))
          .shieldFont(14)
          .foregroundColor(ShieldTheme.secondary(scheme))
          .multilineTextAlignment(.center)
          if failed > 0 {
            Text(LanguageManager.shared.home("home_batch_failed_count", failed))
            .shieldFont(13, weight: .semibold)
            .foregroundColor(ShieldTheme.danger)
            .multilineTextAlignment(.center)
          }
        }
        .padding(.horizontal, 20)
        Text(
          LanguageManager.shared.home(
            "home_batch_page_summary",
            pagesWithSuggestions,
            pagesWithoutSuggestions
          )
        )
        .padding(.horizontal, 20)
        .shieldFont(13, weight: .medium)
        .foregroundColor(ShieldTheme.secondary(scheme))
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)

        reviewQueue
        .padding(.horizontal, 20)
      }
      .frame(maxWidth: 640)
      .padding(.vertical, 24)
      .frame(maxWidth: .infinity)
    }
    .defaultScrollAnchor(.center, for: .alignment)
    .accessibilityIdentifier("home.batch.reviewQueue")
    .safeAreaInset(edge: .bottom, spacing: 0) {
      VStack(spacing: 8) {
        Button {
          selectedIDs = []
          processed = 0
          failed = 0
          pagesWithSuggestions = 0
          pagesWithoutSuggestions = 0
          withAnimation { showDone = false }
        } label: {
          Text(LanguageManager.shared.home("home_batch_new"))
          .shieldFont(15, weight: .semibold)
          .frame(maxWidth: .infinity)
          .frame(minHeight: 44)
          .foregroundStyle(ShieldTheme.accentColor(scheme))
        }
        .buttonStyle(.plain)
        ShieldButton(label: LanguageManager.shared.common("common_done")) {
          isPresented = false
        }
      }
      .frame(maxWidth: 640)
      .padding(.horizontal, 20)
      .padding(.vertical, 12)
      .frame(maxWidth: .infinity)
      .background(ShieldTheme.background(scheme))
    }
  }

  private var reviewQueue: some View {
    VStack(alignment: .leading, spacing: 8) {
      Text(LanguageManager.shared.home("home_batch_review_queue_title"))
      .shieldFont(12, weight: .bold)
      .foregroundColor(ShieldTheme.secondary(scheme))
      ForEach(
        Array(appState.documents.filter {
            !$0.isVaulted && !$0.batchReviewPendingPageIndices.isEmpty
          }.enumerated()), id: \.element.id
      ) { index, document in
        let documentID = document.id
        HStack(spacing: 12) {
          TicketStub(number: index + 1)
          VStack(alignment: .leading, spacing: 3) {
            Text(document.title)
            .shieldHeading(16)
            .foregroundColor(ShieldTheme.primary(scheme))
            .lineLimit(2)
            Text(
              LanguageManager.shared.home(
                "home_batch_pages_pending",
                document.batchReviewPendingPageIndices.count
              )
            )
            .shieldFont(13)
            .foregroundColor(ShieldTheme.warning)
          }
          Spacer(minLength: 4)
          Button {
            pendingReviewDocumentID = documentID
            isPresented = false
          } label: {
            Text(LanguageManager.shared.home("home_batch_review_open"))
            .shieldFont(15, weight: .semibold)
            .frame(minWidth: 44, minHeight: 44)
          }
          .buttonStyle(.plain)
          .foregroundColor(ShieldTheme.accentInk)
          .accessibilityIdentifier("home.batch.reviewDocument.\(documentID)")
        }
        .padding(12)
        .printedCard()
      }
    }
  }

  private func applyBatch() {
    guard pm.isPro else {
      PremiumManager.recordFeatureGate(.batchProcessing, trigger: .settingsUpgrade)
      isPresented = false
      return
    }
    guard !selectedIDs.isEmpty else { return }
    isProcessing = true
    processed = 0
    failed = 0
    pagesWithSuggestions = 0
    pagesWithoutSuggestions = 0

    Task {
      for docID in selectedIDs.sorted() {
        guard var doc = appState.documents.first(where: { $0.id == docID }) else {
          await MainActor.run { failed += 1 }
          continue
        }

        let plan = BatchRedactionPlanner.plan(for: doc, mode: selectedMode)
        for page in plan.pageRedactions {
          doc.setRedactions(page.redactions, for: page.pageIndex)
        }
        doc.batchReviewPendingPageIndices = Array(0..<max(doc.pageCount, 1))
        doc.batchSuggestionPageIndices = plan.pageRedactions.map(\.pageIndex).sorted()
        await MainActor.run {
          let saved = appState.updateDocument(doc)
          if saved {
            processed += 1
            pagesWithSuggestions += plan.pagesWithSuggestions
            pagesWithoutSuggestions += plan.pagesWithoutSuggestions
          } else {
            failed += 1
          }
        }
      }

      AppState.trackEvent(
        "batch_applied",
        properties: [
          "mode": selectedMode.rawValue,
          "docs": String(processed),
          "failed": String(failed),
        ])

      await MainActor.run {
        isProcessing = false
        withAnimation { showDone = true }
      }
    }
  }
}

// MARK: - TicketStub

/// The torn end of a counter ticket: the turn, then a dashed cut.
private struct TicketStub: View {
  /// Nil while the document has no turn.
  let number: Int?
  @Environment(\.dynamicTypeSize) private var typeSize

  // With very large text the title needs all the width.
  @ViewBuilder var body: some View {
    if !typeSize.isAccessibilitySize { stub }
  }

  private var stub: some View {
    HStack(spacing: 12) {
      Text(number.map { $0.formatted() } ?? "")
        .shieldHeading(24)
        .monospacedDigit()
        .contentTransition(.numericText())
        .frame(minWidth: 28)
      Line()
        .stroke(style: StrokeStyle(lineWidth: 2, dash: [5, 4]))
        .frame(width: 2)
    }
    .frame(minHeight: 40)
    .accessibilityHidden(true)
  }

  private struct Line: Shape {
    func path(in rect: CGRect) -> Path {
      Path { path in
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
      }
    }
  }
}
