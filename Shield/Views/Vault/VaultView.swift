import CryptoKit
import LocalAuthentication
import Security
import SwiftUI

// MARK: - VaultView

struct VaultView: View {
  @EnvironmentObject var appState: AppState
  @Environment(\.colorScheme) var scheme
  @Environment(\.scenePhase) private var scenePhase
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @StateObject private var premium = PremiumManager.shared
  private var isUnlocked: Bool {
    get { appState.isVaultUnlocked }
    nonmutating set { appState.isVaultUnlocked = newValue }
  }
  @State private var selectedDoc: DocumentItem? = nil
  @State private var quickExportDoc: DocumentItem? = nil
  @State private var newCopyDoc: DocumentItem?
  @State private var deliveredCopiesDoc: DocumentItem?
  @State private var docToReviewAfterExport: DocumentItem? = nil
  @State private var pendingDeleteDoc: DocumentItem? = nil
  @State private var showAddToVault = false
  @State private var shouldAuthenticateOnGateAppearance = true
  @State private var lastInteractionDate = Date()
  @State private var vaultInactivityTask: Task<Void, Never>?
  @State private var unlockVerified = false
  @State private var authNeedsAttention = false

  private var vaultGateMood: MaskedCharacter.Mood {
    if unlockVerified { return .greeting }
    if appState.isAuthorizingVault { return .listening }
    if authNeedsAttention { return .attention }
    return .resting
  }

  var body: some View {
    ZStack {
      SeasonalThemeBackdrop()

      if !isUnlocked {
        lockGate
          .transition(.opacity)
      } else {
        vaultContent
          .transition(.opacity)
          .simultaneousGesture(
            DragGesture(minimumDistance: 0).onChanged { _ in
              lastInteractionDate = Date()
            }
          )
      }
    }
    .animation(reduceMotion ? nil : ShieldMotion.state, value: isUnlocked)
    .navigationTitle(isUnlocked ? LanguageManager.shared.vault("vault_title") : "")
    .navigationBarTitleDisplayMode(.inline)
    .toolbar(selectedDoc == nil ? .automatic : .hidden, for: .navigationBar)
    .toolbar {
      ToolbarItemGroup(placement: .topBarTrailing) {
        if isUnlocked {
          Button(LanguageManager.shared.vault("vault_add_to_vault"), systemImage: "plus") {
            showAddToVault = true
          }
          .disabled(!premium.canModifyProductData)
          .accessibilityIdentifier("vault.add")
          Button(LanguageManager.shared.vault("vault_lock_button"), systemImage: "lock", action: lockVault)
            .accessibilityIdentifier("vault.lock")
        }
        Button(LanguageManager.shared.common("common_tab_settings"), systemImage: "gearshape") {
          appState.activeTab = .settings
        }
        .accessibilityIdentifier("tab.3")
      }
    }
    .onDisappear {
      stopInactivityTimer()
    }
    .documentCopySheets(newCopy: $newCopyDoc, delivered: $deliveredCopiesDoc) { selectedDoc = $0 }
    .fullScreenCover(item: $selectedDoc) { doc in
      EditorView(doc: doc).environmentObject(appState)
    }
    .sheet(
      item: $quickExportDoc,
      onDismiss: {
        guard let doc = docToReviewAfterExport else { return }
        docToReviewAfterExport = nil
        selectedDoc = doc
      }
    ) { doc in
      let today = Date().formatted(
        Date.FormatStyle(date: .numeric)
          .locale(Locale(identifier: appState.language.rawValue))
      )
      let defaultWatermarkText =
        LanguageManager.shared.vault("vault_copy_for_verification", "\(today)")
      let watermark =
        doc.watermark ?? Watermark(text: defaultWatermarkText, opacity: 0.18, isRepeating: true)
      ExportSheetView(
        doc: doc,
        redactions: doc.redactions(for: 0),
        pageRedactions: Dictionary(
          uniqueKeysWithValues: doc.pageRedactions.map { ($0.pageIndex, $0.redactions) }),
        watermark: watermark,
        lang: appState.language,
        currentPage: 0,
        currentImageFileName: doc.imageFileName(for: 0),
        isPresented: Binding(
          get: { quickExportDoc != nil },
          set: { if !$0 { quickExportDoc = nil } }
        ),
        onDone: { quickExportDoc = nil },
        onReview: { _ in
          docToReviewAfterExport = doc
          quickExportDoc = nil
        }
      )
      .environmentObject(appState)
    }
    .onChange(of: isUnlocked) { _, unlocked in
      if unlocked {
        lastInteractionDate = Date()
        startInactivityTimer()
        DocumentExpiryReminderManager.shared.syncAllVaultReminders(
          documents: appState.vaultDocuments, lang: appState.language)
      } else {
        stopInactivityTimer()
        pendingDeleteDoc = nil
      }
    }
    .onChange(of: scenePhase) { _, newPhase in
      if newPhase == .background {
        appState.isVaultUnlocked = false
        shouldAuthenticateOnGateAppearance = true
        stopInactivityTimer()
      }
    }
    .onChange(of: appState.activeTab) { oldTab, newTab in
      if newTab == .vault && oldTab != .vault {
        shouldAuthenticateOnGateAppearance = false
        if !isUnlocked { authenticate() }
      }
    }
    .alert(
      LanguageManager.shared.vault("vault_delete_confirmation_title"),
      isPresented: Binding(
        get: { pendingDeleteDoc != nil },
        set: { if !$0 { pendingDeleteDoc = nil } }
      )
    ) {
      Button(LanguageManager.shared.vault("vault_delete"), role: .destructive) {
        if let document = pendingDeleteDoc {
          appState.deleteDocument(document)
        }
        pendingDeleteDoc = nil
      }
      .accessibilityIdentifier("vault.delete.confirm")

      Button(LanguageManager.shared.common("common_cancel"), role: .cancel) {
        pendingDeleteDoc = nil
      }
      .accessibilityIdentifier("vault.delete.cancel")
    } message: {
      Text(LanguageManager.shared.vault("vault_delete_confirmation_message"))
    }
  }

  // MARK: - Lock gate

  private var lockGate: some View {
    ScrollView {
      VStack(spacing: ShieldTheme.s5) {
        VaultBoxes(isOpen: unlockVerified) {
          CharacterSpot(mood: vaultGateMood, size: 124, alwaysUnlessHidden: true) {
            Image(systemName: "lock.shield.fill")
              .font(.system(size: 56, weight: .semibold))
              .foregroundStyle(ShieldTheme.onHighlight)
              .accessibilityHidden(true)
          }
        }
        VStack(spacing: ShieldTheme.s2) {
          Text(LanguageManager.shared.vault("vault_locked_title"))
            .shieldHeading(28)
            .foregroundStyle(ShieldTheme.primary(scheme))
            .accessibilityAddTraits(.isHeader)
          Text(LanguageManager.shared.vault("vault_locked_desc"))
            .shieldFont(16)
            .foregroundStyle(ShieldTheme.secondary(scheme))
        }
        .multilineTextAlignment(.center)
        VStack(spacing: ShieldTheme.s2) {
          ShieldButton(
            label: LanguageManager.shared.vault("vault_unlock"),
            icon: "lock.open.fill",
            isLoading: appState.isAuthorizingVault,
            action: authenticate
          )
          .accessibilityIdentifier("vault.unlock")

          Button {
            Task {
              // Creating the first PIN also needs the owner: Face ID or the device passcode.
              if !PINManager.hasPIN, await !appState.authorizeVault() {
                pulseAuthAttention()
                return
              }
              if await appState.requestVaultPIN(PINManager.hasPIN ? .enter : .create) {
                await completeVaultUnlock()
              } else {
                pulseAuthAttention()
              }
            }
          } label: {
            Text(LanguageManager.shared.vault(PINManager.hasPIN ? "vault_use_pin" : "vault_setup_pin"))
              .shieldFont(16, weight: .semibold)
              .foregroundStyle(ShieldTheme.accentColor(scheme))
              .frame(maxWidth: .infinity, minHeight: 48)
              .contentShape(.rect)
          }
          .buttonStyle(ScaleButtonStyle())
        }
        .frame(maxWidth: 420)
      }
      .padding(.horizontal, ShieldTheme.s5)
      .padding(.vertical, ShieldTheme.s5)
      .frame(maxWidth: .infinity)
    }
    .scrollBounceBehavior(.basedOnSize)
    .defaultScrollAnchor(.center, for: .alignment)
    .onAppear {
      #if DEBUG
        if ASOScreenshotMode.isEnabled {
          shouldAuthenticateOnGateAppearance = false
          return
        }
      #endif
      guard appState.activeTab == .vault, shouldAuthenticateOnGateAppearance, !isUnlocked else { return }
      shouldAuthenticateOnGateAppearance = false
      authenticate()
    }
  }

  // MARK: - Vault content

  private var vaultContent: some View {
    ScrollView(showsIndicators: false) {
      VStack(alignment: .leading, spacing: ShieldTheme.s3) {
          expiryAlertsSection

          Group {
            if appState.vaultDocuments.isEmpty {
              ShieldStateView(
                kind: .empty,
                mood: .resting,
                title: LanguageManager.shared.vault("vault_empty_title"),
                message: LanguageManager.shared.vault("vault_empty_desc"),
                actionLabel: LanguageManager.shared.vault("vault_add_to_vault")
              ) {
                showAddToVault = true
              }
              .disabled(!premium.canModifyProductData)
              .frame(maxWidth: .infinity, minHeight: 320)
            } else {
              LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 300, maximum: 540), spacing: 12)],
                alignment: .leading,
                spacing: 12
              ) {
                ForEach(appState.vaultDocuments) { doc in
                  DocumentRow(
                    doc: doc, lang: appState.language, vaultUnlocked: true,
                    action: { selectedDoc = doc }
                  ) {
                    Button {
                      quickExportDoc = doc
                    } label: {
                      Label(
                        LanguageManager.shared.vault("vault_share_protected"),
                        systemImage: "square.and.arrow.up.badge.clock")
                    }
                    if premium.canModifyProductData {
                      DocumentCopyActions(
                        onNewCopy: { newCopyDoc = doc }, onDelivered: { deliveredCopiesDoc = doc })
                    }
                    Button {
                      appState.toggleVault(doc)
                    } label: {
                      Label(
                        LanguageManager.shared.vault("vault_move_out"), systemImage: "lock.open")
                    }
                    Button(role: .destructive) {
                      pendingDeleteDoc = doc
                    } label: {
                      Label(LanguageManager.shared.vault("vault_delete"), systemImage: "trash")
                    }
                  }
                }
              }
              Label(LanguageManager.shared.vault("vault_note"), systemImage: "lock.fill")
                .shieldFont(13)
                .foregroundStyle(ShieldTheme.secondary(scheme))
                .fixedSize(horizontal: false, vertical: true)
                .padding(ShieldTheme.s1)
            }
          }
        }
        .frame(maxWidth: 1_100)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, ShieldTheme.s4)
        .padding(.top, ShieldTheme.s2)
        .padding(.bottom, ShieldTheme.s6)
      }
    .sheet(isPresented: $showAddToVault) {
      AddToVaultSheet(isPresented: $showAddToVault)
        .environmentObject(appState)
        .preferredColorScheme(appState.requestedScheme)
    }
  }

  private var expiringDocsCount: Int {
    appState.vaultDocuments.filter { doc in
      DocumentExpiryReminderManager.shared.status(for: doc).isExpiringOrExpired
    }.count
  }

  @ViewBuilder
  private var expiryAlertsSection: some View {
    if expiringDocsCount > 0 {
      Label {
        VStack(alignment: .leading, spacing: 2) {
          Text(LanguageManager.shared.vault("vault_expiring_alert_title"))
            .shieldFont(16, weight: .semibold)
            .foregroundStyle(ShieldTheme.primary(scheme))
          Text(LanguageManager.shared.vault("vault_expiring_alert_desc"))
            .shieldFont(14)
            .foregroundStyle(ShieldTheme.secondary(scheme))
        }
        .fixedSize(horizontal: false, vertical: true)
      } icon: {
        Image(systemName: "clock.badge.exclamationmark")
          .font(.system(size: 20, weight: .medium))
          .foregroundStyle(ShieldTheme.warning)
      }
      .padding(ShieldTheme.s4)
      .frame(maxWidth: .infinity, alignment: .leading)
      .printedCard(edge: ShieldTheme.warning)
      .accessibilityElement(children: .combine)
    }
  }

  // MARK: - Auth

  private func startInactivityTimer() {
    stopInactivityTimer()
    lastInteractionDate = Date()
    vaultInactivityTask = Task { @MainActor in
      while !Task.isCancelled && appState.isVaultUnlocked {
        let lastTouch = max(lastInteractionDate, AppSessionCoordinator.lastActivity)
        let elapsed = Date().timeIntervalSince(lastTouch)
        let remaining = 60 - elapsed
        if remaining > 0.25 {
          try? await Task.sleep(for: .seconds(remaining))
          continue
        }
        guard !Task.isCancelled, appState.isVaultUnlocked else { return }
        if selectedDoc != nil || quickExportDoc != nil || showAddToVault
          || newCopyDoc != nil || deliveredCopiesDoc != nil {
          if !showAddToVault { appState.lockWorkspace() }
          try? await Task.sleep(for: .seconds(5))
        } else {
          withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) { lockVault() }
          return
        }
      }
    }
  }

  private func stopInactivityTimer() {
    vaultInactivityTask?.cancel()
    vaultInactivityTask = nil
  }

  private func lockVault() {
    selectedDoc = nil
    shouldAuthenticateOnGateAppearance = false
    stopInactivityTimer()
    withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
      appState.isVaultUnlocked = false
    }
    AppState.trackEvent("vault_locked", properties: ["method": "manual"])
  }

  private func authenticate() {
    guard !isUnlocked else { return }
    Task {
      if await appState.authorizeVault() {
        await completeVaultUnlock()
      } else {
        pulseAuthAttention()
      }
    }
  }

  private func completeVaultUnlock() async {
    authNeedsAttention = false
    let args = ProcessInfo.processInfo.arguments
    let skipCelebration = reduceMotion || args.contains("-ui-testing") || args.contains("-aso-screenshots")
    if !skipCelebration {
      unlockVerified = true
      try? await Task.sleep(for: .milliseconds(420))
    }
    unlock()
    unlockVerified = false
  }

  private func pulseAuthAttention() {
    let args = ProcessInfo.processInfo.arguments
    guard !args.contains("-ui-testing"), !args.contains("-aso-screenshots") else { return }
    authNeedsAttention = true
    Task {
      try? await Task.sleep(for: .milliseconds(1_200))
      guard !Task.isCancelled else { return }
      authNeedsAttention = false
    }
  }

  private func unlock() {
    lastInteractionDate = Date()
    withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) { appState.isVaultUnlocked = true }
    AppState.trackEvent("vault_unlocked", properties: ["method": "owner"])
  }
}

// MARK: - VaultBoxes

/// A wall of deposit boxes. The big one is the person's, and its door swings open when they are recognised.
private struct VaultBoxes<Content: View>: View {
  let isOpen: Bool
  @ViewBuilder let content: Content
  @Environment(\.colorScheme) private var scheme
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.dynamicTypeSize) private var typeSize

  private let gap: CGFloat = 8
  private let height: CGFloat = 72

  var body: some View {
    VStack(spacing: gap) {
      // With very large text only the person's box stays, so the button is on screen.
      if !typeSize.isAccessibilitySize { row(1...3) }
      GeometryReader { geo in
        let unit = (geo.size.width - gap * 2) / 3
        HStack(spacing: gap) {
          ZStack {
            Color.clear.printedCard(fill: ShieldTheme.outline(scheme))
            content
              .frame(maxWidth: .infinity, maxHeight: .infinity)
              .overlay(alignment: .bottomTrailing) { lock.foregroundStyle(ShieldTheme.onHighlight) }
              .printedCard(fill: ShieldTheme.highlight)
              .rotation3DEffect(
                .degrees(isOpen && !reduceMotion ? -78 : 0), axis: (0, 1, 0), anchor: .leading, perspective: 0.5)
              .animation(.easeInOut(duration: 0.4), value: isOpen)
          }
          .frame(width: unit * 2 + gap)
          VStack(spacing: gap) {
            box(4)
            box(5)
          }
        }
      }
      .frame(height: height * 2 + gap)
      if !typeSize.isAccessibilitySize { row(6...8) }
    }
    .frame(maxWidth: 360)
  }

  private func row(_ numbers: ClosedRange<Int>) -> some View {
    HStack(spacing: gap) { ForEach(numbers, id: \.self) { box($0) } }
  }

  private func box(_ number: Int) -> some View {
    Text(verbatim: "0\(number)")
      .font(.system(size: 13, weight: .semibold, design: .monospaced))
      .foregroundStyle(ShieldTheme.secondary(scheme))
      .padding(9)
      .frame(maxWidth: .infinity, minHeight: height, maxHeight: height, alignment: .topLeading)
      .overlay(alignment: .bottomTrailing) { lock.foregroundStyle(ShieldTheme.outline(scheme)) }
      .printedCard()
      .accessibilityHidden(true)
  }

  private var lock: some View {
    Circle().stroke(lineWidth: 2).frame(width: 13, height: 13).padding(10).accessibilityHidden(true)
  }
}

// MARK: - AddToVaultSheet

struct AddToVaultSheet: View {
  @Binding var isPresented: Bool
  @EnvironmentObject var appState: AppState
  @Environment(\.colorScheme) var scheme
  @State private var selectedDocs: Set<String> = []

  private var eligibleDocuments: [DocumentItem] {
    appState.documents.filter { !$0.isVaulted }
  }

  var body: some View {
    NavigationStack {
      ZStack {
        SeasonalThemeBackdrop()

        if eligibleDocuments.isEmpty {
          ShieldStateView(
            kind: .success,
            mood: .clear,
            title: LanguageManager.shared.vault("vault_all_vaulted_title"),
            message: LanguageManager.shared.vault("vault_all_vaulted_desc")
          )
        } else {
          ScrollView {
            LazyVStack(spacing: 10) {
              ForEach(eligibleDocuments) { doc in
                let isSelected = selectedDocs.contains(doc.id)
                Button {
                  withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                    if isSelected {
                      selectedDocs.remove(doc.id)
                    } else {
                      selectedDocs.insert(doc.id)
                    }
                  }
                } label: {
                  VaultPickerRow(
                    doc: doc,
                    isSelected: isSelected,
                    language: appState.language,
                    scheme: scheme
                  )
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
              }
            }
            .padding(.horizontal, ShieldTheme.s5)
            .padding(.vertical, ShieldTheme.s4)
          }
        }
      }
      .navigationTitle(LanguageManager.shared.vault("vault_add_to_vault"))
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button(LanguageManager.shared.common("common_cancel")) {
            isPresented = false
          }
          .foregroundStyle(ShieldTheme.accentColor(scheme))
        }
        ToolbarItem(placement: .confirmationAction) {
          Button(LanguageManager.shared.vault("vault_move_to_vault")) {
            // A failed move is explained by AppState; whatever is left stays selected to try again.
            for id in selectedDocs {
              guard let doc = appState.documents.first(where: { $0.id == id }) else { continue }
              guard appState.toggleVault(doc) else { return }
              selectedDocs.remove(id)
            }
            isPresented = false
          }
          .disabled(selectedDocs.isEmpty)
          .fontWeight(.semibold)
        }
      }
    }
  }
}

// MARK: - VaultPickerRow

private struct VaultPickerRow: View {
  let doc: DocumentItem
  let isSelected: Bool
  let language: AppLanguage
  let scheme: ColorScheme

  var body: some View {
    HStack(spacing: ShieldTheme.s3) {
      DocumentThumbnailView(
        doc: doc, size: CGSize(width: 82, height: 52), maxPixelSize: 260, contentMode: .fit)
      VStack(alignment: .leading, spacing: 3) {
        Text(doc.title)
          .shieldFont(16, weight: .semibold)
          .foregroundStyle(isSelected ? ShieldTheme.onHighlight : ShieldTheme.primary(scheme))
          .lineLimit(2)
        Text("\(doc.category.label(lang: language)) · \(doc.compactDateLabel(lang: language))")
          .shieldFont(14)
          .foregroundStyle(isSelected ? ShieldTheme.onHighlight : ShieldTheme.secondary(scheme))
      }
      .multilineTextAlignment(.leading)
      Spacer(minLength: 0)
      Image(systemName: isSelected ? "checkmark.square" : "square")
        .font(.system(size: 24, weight: .medium))
        .foregroundStyle(isSelected ? ShieldTheme.onHighlight : ShieldTheme.tertiary(scheme))
        .contentTransition(.symbolEffect(.replace))
    }
    .padding(ShieldTheme.s3)
    .printedCard(fill: isSelected ? ShieldTheme.highlight : nil)
    .contentShape(.rect)
    .accessibilityElement(children: .combine)
  }
}

// MARK: - PINManager

nonisolated enum PINManager {
  private static let service = "com.romerodev.shield.vault"
  private static let account = "vault-pin"
  private static let lockoutAccount = "vault-pin-lockout"
  private static let lockoutBaseSeconds = 30
  private static let lockoutStartAttempt = 3
  private static let maxBackoffExponent = 6
  private static let derivationIterations = 60_000

  private struct PINRecord: Codable {
    let version: Int
    let salt: Data
    let digest: Data
    let iterations: Int
  }

  private struct LockoutRecord: Codable {
    var failedAttempts: Int
    var lockoutUntil: TimeInterval
  }

  static var hasPIN: Bool {
    (try? KeychainStore.read(service: service, account: account)) != nil
  }

  static var isLockedOut: Bool {
    lockoutRemainingSeconds() > 0
  }

  /// False when the Keychain did not keep it: there is no PIN then.
  @discardableResult
  static func save(pin: String) -> Bool {
    guard pin.count == 6 else { return false }
    var salt = Data(count: 16)
    let status = salt.withUnsafeMutableBytes {
      SecRandomCopyBytes(kSecRandomDefault, 16, $0.baseAddress!)
    }
    guard status == errSecSuccess else { return false }
    let record = PINRecord(
      version: 2,
      salt: salt,
      digest: derive(pin: pin, salt: salt, iterations: derivationIterations),
      iterations: derivationIterations
    )
    do {
      try KeychainStore.save(
        JSONEncoder().encode(record),
        service: service,
        account: account,
        accessible: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
      )
    } catch {
      return false
    }
    resetLockout()
    return true
  }

  static func verify(pin: String) -> Bool {
    guard !isLockedOut else { return false }
    guard let stored = try? KeychainStore.read(service: service, account: account) else {
      return false
    }
    let isValid: Bool
    if let record = try? JSONDecoder().decode(PINRecord.self, from: stored),
      record.version == 2,
      record.iterations >= 10_000
    {
      let candidate = derive(pin: pin, salt: record.salt, iterations: record.iterations)
      isValid = constantTimeEqual(candidate, record.digest)
    } else if let data = pin.data(using: .utf8) {
      // One-time migration from the legacy unsalted SHA-256 record.
      isValid = constantTimeEqual(Data(SHA256.hash(data: data)), stored)
      if isValid { save(pin: pin) }
    } else {
      isValid = false
    }
    if isValid {
      resetLockout()
    } else {
      registerFailure()
    }
    return isValid
  }

  static func clear() {
    KeychainStore.delete(service: service, account: account)
    KeychainStore.delete(service: service, account: lockoutAccount)
    resetLockout()
  }

  static func lockoutRemainingSeconds() -> Int {
    let until = loadLockout().lockoutUntil
    guard until > 0 else { return 0 }
    let remaining = Int(ceil(until - Date().timeIntervalSince1970))
    if remaining <= 0 {
      resetLockout()
      return 0
    }
    return remaining
  }

  private static func registerFailure() {
    var record = loadLockout()
    record.failedAttempts += 1

    guard record.failedAttempts >= lockoutStartAttempt else {
      record.lockoutUntil = 0
      saveLockout(record)
      return
    }

    let exponent = min(record.failedAttempts - lockoutStartAttempt, maxBackoffExponent)
    let delay = lockoutBaseSeconds * Int(pow(2.0, Double(exponent)))
    record.lockoutUntil = Date().addingTimeInterval(TimeInterval(delay)).timeIntervalSince1970
    saveLockout(record)
  }

  private static func resetLockout() {
    KeychainStore.delete(service: service, account: lockoutAccount)
    UserDefaults.standard.removeObject(forKey: "shield.pin.failedAttempts")
    UserDefaults.standard.removeObject(forKey: "shield.pin.lockoutUntil")
  }

  private static func loadLockout() -> LockoutRecord {
    guard let data = try? KeychainStore.read(service: service, account: lockoutAccount),
      let record = try? JSONDecoder().decode(LockoutRecord.self, from: data)
    else {
      return LockoutRecord(failedAttempts: 0, lockoutUntil: 0)
    }
    return record
  }

  private static func saveLockout(_ record: LockoutRecord) {
    guard let data = try? JSONEncoder().encode(record) else { return }
    try? KeychainStore.save(
      data,
      service: service,
      account: lockoutAccount,
      accessible: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
    )
  }

  private static func derive(pin: String, salt: Data, iterations: Int) -> Data {
    let key = SymmetricKey(data: salt)
    var digest = Data(HMAC<SHA256>.authenticationCode(for: Data(pin.utf8) + salt, using: key))
    for _ in 1..<iterations {
      digest = Data(HMAC<SHA256>.authenticationCode(for: digest, using: key))
    }
    return digest
  }

  private static func constantTimeEqual(_ lhs: Data, _ rhs: Data) -> Bool {
    guard lhs.count == rhs.count else { return false }
    var difference: UInt8 = 0
    for (left, right) in zip(lhs, rhs) {
      difference |= left ^ right
    }
    return difference == 0
  }
}

// MARK: - PINSetupView

struct PINSetupView: View {
  @Binding var isPresented: Bool
  var onSuccess: () -> Void

  @State private var pin = ""
  @State private var firstPin: String?
  @State private var errorMsg: String?

  var body: some View {
    PINScreen(
      title: LanguageManager.shared.vault(firstPin == nil ? "vault_pin_setup_choose" : "vault_pin_setup_confirm"),
      detail: LanguageManager.shared.vault("vault_pin_setup_help"),
      error: errorMsg,
      pin: $pin,
      onCancel: { isPresented = false },
      onComplete: advance
    )
    .onChange(of: pin) { _, value in
      if !value.isEmpty { errorMsg = nil }
    }
  }

  private func advance() {
    guard let chosen = firstPin else {
      firstPin = pin
      pin = ""
      return
    }
    let candidate = pin
    firstPin = nil
    pin = ""
    if candidate != chosen {
      errorMsg = LanguageManager.shared.vault("vault_pin_mismatch")
      return
    }
    Task {
      let saved = await Task.detached(priority: .userInitiated) {
        PINManager.save(pin: candidate)
      }.value
      if saved {
        AppState.trackEvent("vault_unlocked", properties: ["method": "pin_setup"])
        onSuccess()
      } else {
        errorMsg = LanguageManager.shared.vault("vault_pin_save_failed")
      }
    }
  }
}

// MARK: - PINEntryView

struct PINEntryView: View {
  @Binding var isPresented: Bool
  var onSuccess: () -> Void

  @State private var pin = ""
  @State private var isIncorrect = false
  @State private var lockoutRemaining = PINManager.lockoutRemainingSeconds()

  private var error: String? {
    if lockoutRemaining > 0 {
      return LanguageManager.shared.vault("vault_pin_too_many_attempts", lockoutRemaining)
    }
    return isIncorrect ? LanguageManager.shared.vault("vault_pin_incorrect") : nil
  }

  var body: some View {
    PINScreen(
      title: LanguageManager.shared.vault("vault_pin_entry_prompt"),
      error: error,
      isDisabled: lockoutRemaining > 0,
      pin: $pin,
      onCancel: { isPresented = false },
      onComplete: verify
    )
    .onChange(of: pin) { _, value in
      if !value.isEmpty { isIncorrect = false }
    }
    .task(id: lockoutRemaining > 0) {
      while lockoutRemaining > 0, !Task.isCancelled {
        try? await Task.sleep(for: .seconds(1))
        lockoutRemaining = PINManager.lockoutRemainingSeconds()
        if lockoutRemaining == 0 { isIncorrect = false }
      }
    }
  }

  private func verify() {
    let candidate = pin
    pin = ""
    Task {
      let ok = await Task.detached(priority: .userInitiated) {
        PINManager.verify(pin: candidate)
      }.value
      if ok {
        AppState.trackEvent("vault_unlocked", properties: ["method": "pin_entry"])
        onSuccess()
      } else {
        isIncorrect = true
        lockoutRemaining = PINManager.lockoutRemainingSeconds()
      }
    }
  }
}

// MARK: - PINScreen

/// The one screen to type a PIN, for creating and for entering it.
private struct PINScreen: View {
  let title: String
  var detail: String? = nil
  let error: String?
  var isDisabled = false
  @Binding var pin: String
  let onCancel: () -> Void
  let onComplete: () -> Void
  @EnvironmentObject private var appState: AppState
  @Environment(\.colorScheme) private var scheme
  @Environment(\.dynamicTypeSize) private var typeSize

  var body: some View {
    NavigationStack {
      GeometryReader { proxy in
        // Side by side where there is no height for the keypad under the text.
        let isWide = proxy.size.width > proxy.size.height && proxy.size.height < 600
        let layout = isWide
          ? AnyLayout(HStackLayout(spacing: ShieldTheme.s6))
          : AnyLayout(VStackLayout(spacing: ShieldTheme.s6))
        ScrollView {
          layout {
            header(isWide: isWide).frame(maxWidth: .infinity)
            PINNumpad(
              onDigit: enter, onDelete: { if !pin.isEmpty { pin.removeLast() } }, isDisabled: isDisabled
            )
          }
          .frame(maxWidth: 640)
          .padding(ShieldTheme.s5)
          .frame(maxWidth: .infinity, minHeight: proxy.size.height)
        }
        .scrollBounceBehavior(.basedOnSize)
      }
      .background(SeasonalThemeBackdrop())
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button(LanguageManager.shared.common("common_cancel"), systemImage: "xmark", action: onCancel)
            .accessibilityIdentifier("pin.cancel")
        }
      }
    }
    .preferredColorScheme(appState.requestedScheme)
    .onChange(of: error) { _, message in
      if let message { AccessibilityNotification.Announcement(message).post() }
    }
  }

  private func header(isWide: Bool) -> some View {
    VStack(spacing: ShieldTheme.s4) {
      if !typeSize.isAccessibilitySize {
        CharacterSpot(
          mood: error != nil ? .attention : (!pin.isEmpty ? .working : .listening),
          size: isWide ? 92 : 104,
          alwaysUnlessHidden: true
        ) {
          Image(systemName: "lock.shield.fill")
            .font(.system(size: 40, weight: .semibold))
            .foregroundStyle(ShieldTheme.accentColor(scheme))
            .accessibilityHidden(true)
        }
      }
      VStack(spacing: ShieldTheme.s2) {
        Text(title)
          .shieldHeading(24)
          .foregroundStyle(ShieldTheme.primary(scheme))
          .accessibilityAddTraits(.isHeader)
        if let detail {
          Text(detail)
            .shieldFont(15)
            .foregroundStyle(ShieldTheme.secondary(scheme))
        }
      }
      HStack(spacing: ShieldTheme.s4) {
        ForEach(0..<6, id: \.self) { index in
          Circle()
            .fill(index < pin.count ? ShieldTheme.accentColor(scheme) : .clear)
            .overlay { Circle().stroke(ShieldTheme.accentColor(scheme), lineWidth: 1.5) }
            .frame(width: 14, height: 14)
        }
      }
      .frame(minWidth: 44, minHeight: 44)
      .background(Color.primary.opacity(0.001))
      .contentShape(.rect)
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(LanguageManager.shared.vault("vault_pin_progress", pin.count))
      // Keeps its line so the keypad does not jump; at accessibility sizes there is no room to spare.
      if error != nil || !typeSize.isAccessibilitySize {
        Text(error ?? " ")
          .shieldFont(15, weight: .medium)
          .foregroundStyle(ShieldTheme.danger)
          .accessibilityHidden(error == nil)
      }
    }
    .multilineTextAlignment(.center)
    .fixedSize(horizontal: false, vertical: true)
  }

  private func enter(_ digit: String) {
    guard !isDisabled, pin.count < 6 else { return }
    pin += digit
    guard pin.count == 6 else { return }
    // Lets the last dot show before moving on.
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
      if pin.count == 6 { onComplete() }
    }
  }
}

// MARK: - PINNumpad

struct PINNumpad: View {
  var onDigit: (String) -> Void
  var onDelete: () -> Void
  var isDisabled: Bool = false
  @Environment(\.colorScheme) var scheme

  private let keySize: CGFloat = 68

  var body: some View {
    Grid(horizontalSpacing: 16, verticalSpacing: 12) {
      ForEach([["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"]], id: \.self) { row in
        GridRow {
          ForEach(row, id: \.self) { digit($0) }
        }
      }
      GridRow {
        Color.clear.frame(width: keySize, height: keySize).accessibilityHidden(true)
        digit("0")
        Button(action: onDelete) {
          Image(systemName: "delete.left")
            .font(.system(size: 22, weight: .medium))
            .frame(width: keySize, height: keySize)
            .contentShape(.rect)
        }
        .accessibilityLabel(LanguageManager.shared.vault("vault_pin_delete_digit"))
      }
    }
    .foregroundStyle(ShieldTheme.primary(scheme))
    .buttonStyle(ScaleButtonStyle())
    .disabled(isDisabled)
    .opacity(isDisabled ? 0.45 : 1)
  }

  private func digit(_ value: String) -> some View {
    Button { onDigit(value) } label: {
      Text(value)
        .shieldHeading(26)
        .frame(width: keySize, height: keySize)
        .printedCard()
    }
  }
}
