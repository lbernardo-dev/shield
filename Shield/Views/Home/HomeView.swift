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
  @State private var showCloudImport = false
  @State private var requestedCloudProvider: ExternalStorageProvider?
  @State private var showBatchRedact = false
  @State private var verticalFoldWidth: CGFloat = 0
  @State private var contentWidth: CGFloat = 0
  @FocusState private var searchFocused: Bool

  // Vault auth flow from recents
  @State private var showVaultAuthForDoc: DocumentItem? = nil
  @State private var showVaultAutoLock = false
  @State private var vaultAutoLockDoc: DocumentItem? = nil
  @State private var pendingDeleteDoc: DocumentItem? = nil

  var body: some View {
    ZStack(alignment: .top) {
      SeasonalThemeBackdrop()

      if ShieldTheme.activeThemeID == .halloween2026 {
        SeasonalThemeHomeBackdrop()
          .ignoresSafeArea(edges: .top)
          .accessibilityHidden(true)
      }

      ScrollViewReader { proxy in
        ScrollView(showsIndicators: false) {
          Group {
            Color.clear
              .frame(height: 1)
              .id("home.top")
            VStack(spacing: ShieldTheme.s5) {
              seasonalInvitation
              if appState.documents.isEmpty {
                welcome
                purposes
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
                    purposes
                    spaceSection
                    privacyNote
                  }
                  .frame(maxWidth: .infinity, alignment: .top)
                }
              }
            }
            .padding(.top, ShieldTheme.s2)
            .frame(maxWidth: .infinity)
          }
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
        .onAppear {
          Task { @MainActor in
            await Task.yield()
            proxy.scrollTo("home.top", anchor: .top)
          }
        }
      }
    }
    .colorScheme(appState.preferredScheme)
    .safeAreaInset(edge: .bottom, spacing: 0) {
      // While searching, the room above the keyboard belongs to the results.
      if !searchFocused {
        HomeActionBar(
          onScan: { startHomeIntake(from: .camera) },
          onPhotos: { startHomeIntake(from: .photos) },
          onFiles: { startHomeIntake(from: .files) }
        )
      }
    }
    // The editor covers this bar; the system would still offer it to VoiceOver.
    .toolbar(appState.selectedDoc == nil ? .automatic : .hidden, for: .navigationBar)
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
    .sheet(isPresented: $showCloudImport) {
      ExternalStoragePickerSheet(
        isPresented: $showCloudImport,
        initialProvider: requestedCloudProvider
      ) { url in
        requestedCloudProvider = nil
        appState.pendingSharedImportURLs = [url]
        appState.showCapture = true
      }.environmentObject(appState)
    }
    .sheet(isPresented: $showBatchRedact) {
      BatchRedactView(isPresented: $showBatchRedact)
        .environmentObject(appState)
    }
    .alert(
      LanguageManager.shared.vault("vault_delete_confirmation_title"),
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
      Text(LanguageManager.shared.vault("vault_delete_confirmation_message"))
    }
    // Vault-authenticated editor for vaulted docs opened from the recents list
    .fullScreenCover(item: $showVaultAuthForDoc) { doc in
      EditorView(doc: doc)
        .environmentObject(appState)
        .onDisappear {
          if doc.isVaulted {
            vaultAutoLockDoc = doc
            showVaultAutoLock = true
          }
        }
    }
    // Auto-lock countdown overlay (covers the whole Home)
    .overlay {
      if showVaultAutoLock, let doc = vaultAutoLockDoc {
        VaultAutoLockOverlay(
          doc: doc,
          lang: appState.language,
          scheme: appState.preferredScheme,
          onKeepEditing: {
            showVaultAutoLock = false
            vaultAutoLockDoc = nil
            showVaultAuthForDoc = doc
          },
          onLockNow: {
            showVaultAutoLock = false
            vaultAutoLockDoc = nil
          },
          onTimerExpired: {
            showVaultAutoLock = false
            vaultAutoLockDoc = nil
          }
        )
        .zIndex(100)
      }
    }
    .onAppear {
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
      && !showVaultAutoLock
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
        .shieldFont(28, weight: .heavy)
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
      onVault: { withAnimation { appState.activeTab = .vault } },
      onICloud: { openCloud { appState.activeTab = .settings } },
      onProviders: {
        openCloud {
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
    .background(ShieldTheme.cardBackground(current), in: .rect(cornerRadius: 16))
    .overlay {
      RoundedRectangle(cornerRadius: 16)
        .strokeBorder(
          searchFocused ? ShieldTheme.accentColor(current) : ShieldTheme.line(current),
          lineWidth: searchFocused ? 1.5 : 1)
    }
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
    VStack(alignment: .leading, spacing: ShieldTheme.s2) {
      HStack(alignment: .firstTextBaseline) {
        Text(LanguageManager.shared.home(
          appState.searchQuery.isEmpty ? "home_recent_documents" : "home_search_results"))
          .shieldFont(20, weight: .bold)
          .foregroundStyle(ShieldTheme.primary(appState.preferredScheme))
          .fixedSize(horizontal: false, vertical: true)
          .accessibilityAddTraits(.isHeader)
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

      if appState.filteredDocuments.isEmpty {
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
        ForEach(appState.filteredDocuments.prefix(5)) { recentDocument($0) }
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
    if cloud.isAvailable {
      if let last = cloud.lastSyncFormatted {
        return LanguageManager.shared.home("home_icloud_synced_status", last)
      }
      return LanguageManager.shared.home("home_icloud_ready")
    }
    return LanguageManager.shared.home("home_icloud_unavailable")
  }

  private var iCloudStatusColor: Color {
    let enabled = UserDefaults.standard.bool(forKey: "shield.icloud.enabled")
    guard enabled else { return ShieldTheme.tertiary(scheme) }
    return cloud.isAvailable ? ShieldTheme.success : ShieldTheme.warning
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
    appState.pendingCaptureSource = .camera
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
            .frame(width: 36, height: 36)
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
      parts.append(LanguageManager.shared.home("home_masks_count", max(doc.redactionCount, doc.totalRedactionCount)))
    }
    return parts.joined(separator: " · ")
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
            size: CGSize(width: 72, height: 52),
            maxPixelSize: 260,
            isVaultUnlocked: vaultUnlocked
          )
          .accessibilityHidden(true)

          VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 6) {
              Text(title)
                .shieldFont(16, weight: .semibold)
                .foregroundStyle(ShieldTheme.primary(scheme))
                .lineLimit(typeSize.isAccessibilitySize ? 3 : 2)
              if doc.isFavorite, !shouldMask {
                Image(systemName: "star.fill")
                  .font(.system(size: 12))
                  .foregroundStyle(ShieldTheme.accentColor(scheme))
              }
            }
            Text(detail)
              .shieldFont(14)
              .foregroundStyle(ShieldTheme.secondary(scheme))
              .lineLimit(typeSize.isAccessibilitySize ? 3 : 1)
            if let status {
              Label(status.text, systemImage: status.icon)
                .shieldFont(13, weight: .semibold)
                .foregroundStyle(status.color)
                .lineLimit(typeSize.isAccessibilitySize ? 3 : 1)
            }
          }
          .multilineTextAlignment(.leading)
          .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.leading, ShieldTheme.s3)
        .padding(.vertical, ShieldTheme.s3)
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
    .background(ShieldTheme.cardBackground(scheme), in: .rect(cornerRadius: 18))
    .overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(ShieldTheme.line(scheme)) }
    .contentShape(.contextMenuPreview, .rect(cornerRadius: 18))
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

  var body: some View {
    VStack(spacing: 0) {
      HStack {
        Text(LanguageManager.shared.home("home_new_category"))
          .shieldFont(18, weight: .bold)
          .foregroundColor(ShieldTheme.primary(scheme))
        Spacer()
        Button {
          isPresented = false
        } label: {
          Image(systemName: "xmark")
            .shieldFont(14, weight: .medium)
            .foregroundColor(ShieldTheme.tertiary(scheme))
            .frame(width: 30, height: 30)
            .background(ShieldTheme.rowBackground(scheme))
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
      }
      .padding()

      VStack(spacing: 16) {
        TextField(LanguageManager.shared.home("home_category_name_placeholder"), text: $name)
          .shieldFont(16)
          .foregroundColor(ShieldTheme.primary(scheme))
          .padding(12)
          .background(ShieldTheme.rowBackground(scheme))
          .clipShape(RoundedRectangle(cornerRadius: 10))
          .overlay(
            RoundedRectangle(cornerRadius: 10).stroke(ShieldTheme.line(scheme), lineWidth: 0.5))

        Text(LanguageManager.shared.home("home_icon_uppercase"))
          .shieldFont(12, weight: .bold)
          .foregroundColor(ShieldTheme.tertiary(scheme))
          .textCase(.uppercase)
          .frame(maxWidth: .infinity, alignment: .leading)

        LazyVGrid(columns: [GridItem(.adaptive(minimum: 44), spacing: 10)], spacing: 10) {
          ForEach(icons, id: \.self) { icon in
            Button {
              selectedIcon = icon
            } label: {
              Image(systemName: icon)
                .shieldFont(18)
                .foregroundColor(selectedIcon == icon ? .black : ShieldTheme.primary(scheme))
                .frame(width: 40, height: 40)
                .background(
                  selectedIcon == icon ? ShieldTheme.accent : ShieldTheme.rowBackground(scheme)
                )
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .buttonStyle(ScaleButtonStyle())
          }
        }

        Button {
          guard !name.trimmingCharacters(in: .whitespaces).isEmpty else { return }
          let cat = UserCategory(
            name: name.trimmingCharacters(in: .whitespaces), icon: selectedIcon)
          appState.addCustomCategory(cat)
          isPresented = false
        } label: {
          Text(LanguageManager.shared.home("home_create_category"))
            .shieldFont(16, weight: .bold)
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(name.isEmpty ? ShieldTheme.rowBackground(scheme) : ShieldTheme.accent)
            .foregroundColor(name.isEmpty ? ShieldTheme.tertiary(scheme) : ShieldTheme.accentText)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(ScaleButtonStyle())
        .disabled(name.isEmpty)
      }
      .padding(.horizontal, 16)

      Spacer()
    }
    .background(ShieldTheme.cardBackground(scheme).ignoresSafeArea())
    .presentationDetents([.medium])
    .presentationDragIndicator(.visible)
  }
}

// MARK: - VaultAutoLockOverlay

struct VaultAutoLockOverlay: View {
  @EnvironmentObject var appState: AppState
  let doc: DocumentItem
  let lang: AppLanguage
  let scheme: ColorScheme
  let onKeepEditing: () -> Void
  let onLockNow: () -> Void
  let onTimerExpired: () -> Void

  private static let countdownSeconds = 60

  @State private var remaining = VaultAutoLockOverlay.countdownSeconds
  @State private var timer: Timer? = nil

  var body: some View {
    ZStack {
      // Backdrop
      Color.black.opacity(0.72)
        .ignoresSafeArea()
        .transition(.opacity)

      // Card
      VStack(spacing: 24) {
        // Icon
        MaskIDIdentityMark(
          size: 80,
          presentation: .animatedLoop,
          treatment: .feature
        )

        VStack(spacing: 8) {
          Text(LanguageManager.shared.home("home_vault_mode"))
            .shieldFont(20, weight: .heavy)
            .foregroundColor(ShieldTheme.primary(scheme))

          Text(LanguageManager.shared.home("home_vault_auto_lock_msg"))
            .shieldFont(14)
            .foregroundColor(ShieldTheme.secondary(scheme))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 8)
        }

        // Countdown ring
        ZStack {
          Circle()
            .stroke(ShieldTheme.rowBackground(scheme), lineWidth: 5)
            .frame(width: 80, height: 80)
          Circle()
            .trim(from: 0, to: CGFloat(remaining) / CGFloat(VaultAutoLockOverlay.countdownSeconds))
            .stroke(ShieldTheme.accent, style: StrokeStyle(lineWidth: 5, lineCap: .round))
            .frame(width: 80, height: 80)
            .rotationEffect(.degrees(-90))
            .animation(.linear(duration: 1), value: remaining)
          Text("\(remaining)")
            .shieldFont(28, weight: .bold, design: .monospaced)
            .foregroundColor(ShieldTheme.primary(scheme))
        }

        // Actions
        VStack(spacing: 10) {
          Button {
            stopTimer()
            onLockNow()
          } label: {
            Label(LanguageManager.shared.home("home_lock_now"), systemImage: "lock.fill")
              .shieldFont(15, weight: .bold)
              .frame(maxWidth: .infinity)
              .frame(height: 48)
              .background(ShieldTheme.accent)
              .foregroundColor(ShieldTheme.accentText)
              .clipShape(RoundedRectangle(cornerRadius: 12))
          }
          .buttonStyle(ScaleButtonStyle())

          Button {
            stopTimer()
            onKeepEditing()
          } label: {
            Text(LanguageManager.shared.home("home_keep_editing"))
              .shieldFont(15, weight: .semibold)
              .frame(maxWidth: .infinity)
              .frame(height: 48)
              .background(ShieldTheme.rowBackground(scheme))
              .foregroundColor(ShieldTheme.primary(scheme))
              .clipShape(RoundedRectangle(cornerRadius: 12))
          }
          .buttonStyle(ScaleButtonStyle())
        }
      }
      .padding(28)
      .background(
        RoundedRectangle(cornerRadius: 24)
          .fill(ShieldTheme.cardBackground(scheme))
          .shadow(color: .black.opacity(0.4), radius: 24, y: 8)
      )
      .padding(.horizontal, 32)
    }
    .onAppear { startTimer() }
    .onDisappear { stopTimer() }
  }

  private func startTimer() {
    remaining = VaultAutoLockOverlay.countdownSeconds
    timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
      DispatchQueue.main.async {
        if remaining > 0 {
          remaining -= 1
        } else {
          stopTimer()
          onTimerExpired()
        }
      }
    }
  }

  private func stopTimer() {
    timer?.invalidate()
    timer = nil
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
          .foregroundColor(ShieldTheme.accentInk)
        }
      }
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
    ScrollView(showsIndicators: false) {
      VStack(alignment: .leading, spacing: 20) {
        // Mode picker
        VStack(alignment: .leading, spacing: 8) {
          Text(LanguageManager.shared.home("home_batch_redaction_mode"))
            .shieldFont(11, weight: .bold)
            .foregroundColor(ShieldTheme.tertiary(scheme))
            .tracking(0.5)

          LazyVGrid(columns: [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 260 : 150))], spacing: 8) {
            ForEach(RedactionMode.allCases, id: \.self) { mode in
              let isSelected = selectedMode == mode
              let isLocked = mode.requiresPro && !pm.isPro
              Button {
                if isLocked {
                  PremiumManager.recordFeatureGate(.professionalModes, trigger: .featureLocked)
                } else {
                  selectedMode = mode
                }
              } label: {
                HStack(spacing: 8) {
                  Image(systemName: isLocked ? "lock.fill" : mode.icon)
                    .shieldFont(15, weight: .semibold)
                    .foregroundStyle(isSelected ? ShieldTheme.accentColor(scheme) : ShieldTheme.secondary(scheme))
                  VStack(alignment: .leading, spacing: 1) {
                    Text(mode.label(lang: appState.language))
                      .shieldFont(15, weight: .semibold)
                    Text(mode.subtitle(lang: appState.language))
                      .shieldFont(13)
                  }
                  Spacer(minLength: 0)
                }
                .foregroundStyle(isSelected ? ShieldTheme.primary(scheme) : ShieldTheme.secondary(scheme))
                .multilineTextAlignment(.leading)
                .padding(12)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .background(isSelected ? ShieldTheme.accentDim(scheme) : ShieldTheme.cardBackground(scheme))
                .overlay(
                  RoundedRectangle(cornerRadius: 10)
                    .stroke(
                      isSelected ? ShieldTheme.accentColor(scheme) : ShieldTheme.line(scheme),
                      lineWidth: isSelected ? 1.5 : 0.5)
                )
                .clipShape(RoundedRectangle(cornerRadius: 10))
              }
              .buttonStyle(ScaleButtonStyle())
            }
          }
        }

        // Document picker
        VStack(alignment: .leading, spacing: 8) {
          HStack {
            Text(LanguageManager.shared.home("home_batch_documents_count", selectedIDs.count))
              .shieldFont(13, weight: .bold)
              .foregroundColor(ShieldTheme.tertiary(scheme))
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
              .foregroundColor(ShieldTheme.accentInk)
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
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                  .shieldFont(18, weight: .semibold)
                  .foregroundStyle(isSelected ? ShieldTheme.accentInk : ShieldTheme.tertiary(scheme))
                  .frame(width: 24, height: 24)
                VStack(alignment: .leading, spacing: 2) {
                  Text(doc.title)
                    .shieldFont(15, weight: .semibold)
                    .foregroundStyle(ShieldTheme.primary(scheme))
                    .lineLimit(2)
                    .padding(.vertical, 1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                  Text(
                    "\(doc.pageCount) \(LanguageManager.shared.common(doc.pageCount == 1 ? "common_page_singular" : "common_pages_count")) · \(doc.dateLabelLocalized(lang: appState.language))"
                  )
                  .shieldFont(13)
                  .foregroundStyle(ShieldTheme.tertiary(scheme))
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
              }
              .padding(12)
              .background(isSelected ? ShieldTheme.accentDim : ShieldTheme.cardBackground(scheme))
              .overlay(
                RoundedRectangle(cornerRadius: 10)
                  .stroke(
                    isSelected ? ShieldTheme.accent.opacity(0.6) : ShieldTheme.line(scheme),
                    lineWidth: 0.5)
              )
              .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .buttonStyle(ScaleButtonStyle())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(
              "\(doc.title), \(doc.pageCount) \(LanguageManager.shared.common(doc.pageCount == 1 ? "common_page_singular" : "common_pages_count"))"
            )
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : [.isButton])
          }
        }

        // Apply button
        Button {
          applyBatch()
        } label: {
          HStack(spacing: 8) {
            if isProcessing {
              ProgressView().tint(.black).scaleEffect(0.9)
              Text(
                LanguageManager.shared.home("home_batch_processing", processed, selectedIDs.count)
              )
              .shieldFont(15, weight: .bold)
            } else {
              Image(systemName: "square.stack.3d.up.fill")
                .shieldFont(15, weight: .semibold)
              Text(LanguageManager.shared.home("home_batch_apply_button", selectedIDs.count))
                .shieldFont(15, weight: .bold)
            }
          }
          .frame(maxWidth: .infinity)
          .frame(height: 52)
          .background(selectedIDs.isEmpty ? ShieldTheme.rowBackground(scheme) : ShieldTheme.accent)
          .foregroundColor(selectedIDs.isEmpty ? ShieldTheme.tertiary(scheme) : .black)
          .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(ScaleButtonStyle())
        .disabled(selectedIDs.isEmpty || isProcessing)

        Text(LanguageManager.shared.home("home_batch_description"))
          .shieldFont(11)
          .foregroundColor(ShieldTheme.tertiary(scheme))
          .fixedSize(horizontal: false, vertical: true)
      }
      .padding(.horizontal, 16)
      .padding(.vertical, 20)
    }
  }

  private var doneState: some View {
    VStack(spacing: 20) {
      Spacer()
      ZStack {
        RoundedRectangle(cornerRadius: 24)
          .fill(ShieldTheme.warning.opacity(0.16))
          .frame(width: 90, height: 90)
        Image(systemName: failed == 0 ? "doc.text.magnifyingglass" : "exclamationmark")
          .shieldFont(44, weight: .semibold)
          .foregroundColor(ShieldTheme.warning)
      }
      VStack(spacing: 6) {
        Text(
          LanguageManager.shared.home(
            failed == 0 ? "home_batch_complete_title" : "home_batch_partial_title")
        )
        .shieldFont(22, weight: .bold)
        .foregroundColor(ShieldTheme.primary(scheme))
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
      Text(
        LanguageManager.shared.home(
          "home_batch_page_summary",
          pagesWithSuggestions,
          pagesWithoutSuggestions
        )
      )
      .shieldFont(12, weight: .medium)
      .foregroundColor(ShieldTheme.secondary(scheme))
      .multilineTextAlignment(.center)
      .fixedSize(horizontal: false, vertical: true)

      reviewQueue

      Spacer()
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
          .foregroundColor(ShieldTheme.accentInk)
      }
      .buttonStyle(.plain)
      Button {
        isPresented = false
      } label: {
        Text(LanguageManager.shared.common("common_done"))
          .shieldFont(16, weight: .bold)
          .frame(maxWidth: .infinity)
          .frame(height: 52)
          .background(ShieldTheme.accent)
          .foregroundColor(ShieldTheme.accentText)
          .clipShape(RoundedRectangle(cornerRadius: ShieldTheme.rMD))
      }
      .buttonStyle(ScaleButtonStyle())
      .padding(.horizontal, 20)
      .padding(.bottom, 40)
    }
  }

  private var reviewQueue: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 8) {
        Text(LanguageManager.shared.home("home_batch_review_queue_title"))
          .shieldFont(12, weight: .bold)
          .foregroundColor(ShieldTheme.secondary(scheme))
        ForEach(
          appState.documents.filter {
            !$0.isVaulted && !$0.batchReviewPendingPageIndices.isEmpty
          }
        ) { document in
          let documentID = document.id
          HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
              Text(document.title)
                .shieldFont(13, weight: .semibold)
                .foregroundColor(ShieldTheme.primary(scheme))
                .lineLimit(1)
              Text(
                LanguageManager.shared.home(
                  "home_batch_pages_pending",
                  document.batchReviewPendingPageIndices.count
                )
              )
              .shieldFont(11)
              .foregroundColor(ShieldTheme.warning)
            }
            Spacer(minLength: 4)
            Button {
              pendingReviewDocumentID = documentID
              isPresented = false
            } label: {
              Text(LanguageManager.shared.home("home_batch_review_open"))
                .shieldFont(11, weight: .semibold)
                .frame(minHeight: 44)
            }
            .buttonStyle(.plain)
            .foregroundColor(ShieldTheme.accentInk)
            .accessibilityIdentifier("home.batch.reviewDocument.\(documentID)")
          }
          .padding(.horizontal, 12)
          .background(ShieldTheme.cardBackground(scheme), in: RoundedRectangle(cornerRadius: 12))
        }
      }
    }
    .frame(maxHeight: 220)
    .accessibilityIdentifier("home.batch.reviewQueue")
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
