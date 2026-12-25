import Foundation
import Security

enum AccessCohort: String, Codable, Equatable {
  case newUser
  case existingFreeUser
}

/// The offer: its length, clean export cap, and product name. Logic uses these values and every
/// localized text pulls them through `{accessDays}`, `{freeExports}` and `{product}`.
struct AccessConfiguration: Equatable {
  static let productName = "MaskID Pro"
  var fullAccessDays = 3
  var freeExportsLimit = 2

  static let current = AccessConfiguration()
  static let noticeVersion = "commercial-access-2026-12-v5"

  static func fillingOffer(in text: String) -> String {
    guard text.contains("{") else { return text }
    return
      text
      .replacingOccurrences(of: "{accessDays}", with: String(current.fullAccessDays))
      .replacingOccurrences(of: "{freeExports}", with: String(current.freeExportsLimit))
      .replacingOccurrences(of: "{product}", with: productName)
  }
}

enum AccessMigrationClassifier {
  static func cohort(
    preMigrationInstallEvidence: Bool,
    wasOnboarded: Bool,
    savedDocumentCount: Int,
    previouslyProcessedDocumentCount: Int
  ) -> AccessCohort {
    preMigrationInstallEvidence || wasOnboarded || savedDocumentCount > 0
      || previouslyProcessedDocumentCount > 0
      ? .existingFreeUser
      : .newUser
  }
}

enum AccessCapability: String, CaseIterable {
  case createContent
  case modifyContent
  case importContent
  case premiumWorkflow
  case cloudWrite
  case viewOwnData
  case exportOwnData
  case deleteOwnData
  case restorePurchases
  case manageSubscription
  case support
  case legalInformation
  case appearanceSettings
}

enum AppAccessState: Equatable {
  case verifying
  case storageUnavailable
  case newUserNotice
  case existingUserNotice
  case temporaryFullAccess(expiresAt: Date, cohort: AccessCohort)
  case readOnlyRecovery(until: Date)
  case mandatoryPaywall
  case purchased

  var hasFullAccess: Bool {
    switch self {
    case .temporaryFullAccess, .purchased: true
    default: false
    }
  }

  var isReadOnly: Bool {
    switch self {
    case .verifying, .storageUnavailable, .readOnlyRecovery, .mandatoryPaywall: true
    default: false
    }
  }

  func allows(_ capability: AccessCapability) -> Bool {
    if hasFullAccess { return true }
    switch capability {
    case .viewOwnData, .exportOwnData, .deleteOwnData, .restorePurchases,
      .manageSubscription, .support, .legalInformation, .appearanceSettings:
      return true
    case .createContent, .modifyContent, .importContent, .premiumWorkflow, .cloudWrite:
      return false
    }
  }
}

struct AccessRecord: Codable, Equatable {
  static let currentSchemaVersion = 5

  var schemaVersion = currentSchemaVersion
  var cohort: AccessCohort
  var noticeAcceptedAt: Date?
  var noticeVersion: String?
  var fullAccessStartedAt: Date?
  var fullAccessExpiresAt: Date?
  var recoveryExpiresAt: Date?
  var lastTrustedAt: Date?
  var paidEntitlementObservedAt: Date?
  /// Retained purely for backward-compatible decoding of v2–v4 records.
  var feedbackExtensionGrantedAt: Date?
  var freeExportsUsed: Int = 0
  var appTransactionOriginalPurchaseDate: Date?

  init(
    schemaVersion: Int = currentSchemaVersion,
    cohort: AccessCohort,
    noticeAcceptedAt: Date?,
    noticeVersion: String?,
    fullAccessStartedAt: Date?,
    fullAccessExpiresAt: Date?,
    recoveryExpiresAt: Date?,
    lastTrustedAt: Date?,
    paidEntitlementObservedAt: Date?,
    feedbackExtensionGrantedAt: Date? = nil,
    freeExportsUsed: Int = 0,
    appTransactionOriginalPurchaseDate: Date? = nil
  ) {
    self.schemaVersion = schemaVersion
    self.cohort = cohort
    self.noticeAcceptedAt = noticeAcceptedAt
    self.noticeVersion = noticeVersion
    self.fullAccessStartedAt = fullAccessStartedAt
    self.fullAccessExpiresAt = fullAccessExpiresAt
    self.recoveryExpiresAt = recoveryExpiresAt
    self.lastTrustedAt = lastTrustedAt
    self.paidEntitlementObservedAt = paidEntitlementObservedAt
    self.feedbackExtensionGrantedAt = feedbackExtensionGrantedAt
    self.freeExportsUsed = max(0, freeExportsUsed)
    self.appTransactionOriginalPurchaseDate = appTransactionOriginalPurchaseDate
  }

  init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    schemaVersion = try container.decode(Int.self, forKey: .schemaVersion)
    cohort = try container.decode(AccessCohort.self, forKey: .cohort)
    noticeAcceptedAt = try container.decodeIfPresent(Date.self, forKey: .noticeAcceptedAt)
    noticeVersion = try container.decodeIfPresent(String.self, forKey: .noticeVersion)
    fullAccessStartedAt = try container.decodeIfPresent(Date.self, forKey: .fullAccessStartedAt)
    fullAccessExpiresAt = try container.decodeIfPresent(Date.self, forKey: .fullAccessExpiresAt)
    recoveryExpiresAt = try container.decodeIfPresent(Date.self, forKey: .recoveryExpiresAt)
    lastTrustedAt = try container.decodeIfPresent(Date.self, forKey: .lastTrustedAt)
    paidEntitlementObservedAt = try container.decodeIfPresent(
      Date.self, forKey: .paidEntitlementObservedAt)
    feedbackExtensionGrantedAt = try container.decodeIfPresent(
      Date.self, forKey: .feedbackExtensionGrantedAt)
    freeExportsUsed = max(0, try container.decodeIfPresent(Int.self, forKey: .freeExportsUsed) ?? 0)
    appTransactionOriginalPurchaseDate = try container.decodeIfPresent(
      Date.self, forKey: .appTransactionOriginalPurchaseDate)
  }

  static func start(
    cohort: AccessCohort,
    at now: Date,
    calendar: Calendar = .current,
    configuration: AccessConfiguration = .current
  ) -> AccessRecord? {
    guard
      let fullEnd = calendar.date(
        byAdding: .day,
        value: configuration.fullAccessDays,
        to: now
      )
    else { return nil }
    return AccessRecord(
      cohort: cohort,
      noticeAcceptedAt: now,
      noticeVersion: AccessConfiguration.noticeVersion,
      fullAccessStartedAt: now,
      fullAccessExpiresAt: fullEnd,
      recoveryExpiresAt: nil,
      lastTrustedAt: now,
      paidEntitlementObservedAt: nil,
      feedbackExtensionGrantedAt: nil,
      freeExportsUsed: 0,
      appTransactionOriginalPurchaseDate: nil
    )
  }

  /// Anchors an unrecorded or fresh reinstall to Apple's signed `AppTransaction.originalPurchaseDate`
  /// so deleting and reinstalling cannot start a fresh trial period.
  static func anchoredToAppTransaction(
    originalPurchaseDate: Date,
    cohort: AccessCohort,
    at now: Date,
    calendar: Calendar = .current,
    configuration: AccessConfiguration = .current
  ) -> AccessRecord? {
    guard
      let fullEnd = calendar.date(
        byAdding: .day,
        value: configuration.fullAccessDays,
        to: originalPurchaseDate
      )
    else { return nil }
    return AccessRecord(
      cohort: cohort,
      noticeAcceptedAt: originalPurchaseDate,
      noticeVersion: AccessConfiguration.noticeVersion,
      fullAccessStartedAt: originalPurchaseDate,
      fullAccessExpiresAt: fullEnd,
      recoveryExpiresAt: nil,
      lastTrustedAt: max(now, originalPurchaseDate),
      paidEntitlementObservedAt: nil,
      feedbackExtensionGrantedAt: nil,
      freeExportsUsed: 0,
      appTransactionOriginalPurchaseDate: originalPurchaseDate
    )
  }

  static func recordingFreeExport(_ storedRecord: AccessRecord, at now: Date) -> AccessRecord {
    var updated = storedRecord
    updated.schemaVersion = currentSchemaVersion
    updated.freeExportsUsed = max(0, storedRecord.freeExportsUsed) + 1
    updated.lastTrustedAt = storedRecord.trustedNow(now)
    return updated
  }

  /// Monotonically merges two records (e.g. Keychain + iCloud KVS + AppTransaction)
  /// so uninstalling, reinstalling, or syncing another device can never reset exports or extend time.
  static func merged(_ lhs: AccessRecord, _ rhs: AccessRecord) -> AccessRecord {
    func earliest(_ a: Date?, _ b: Date?) -> Date? {
      switch (a, b) {
      case let (x?, y?): min(x, y)
      case let (x?, nil): x
      case let (nil, y?): y
      case (nil, nil): nil
      }
    }
    func latest(_ a: Date?, _ b: Date?) -> Date? {
      switch (a, b) {
      case let (x?, y?): max(x, y)
      case let (x?, nil): x
      case let (nil, y?): y
      case (nil, nil): nil
      }
    }

    let cohort: AccessCohort =
      (lhs.cohort == .existingFreeUser || rhs.cohort == .existingFreeUser)
      ? .existingFreeUser : .newUser
    let noticeAcceptedAt = earliest(lhs.noticeAcceptedAt, rhs.noticeAcceptedAt)
    let noticeVersion: String?
    if let lDate = lhs.noticeAcceptedAt, let rDate = rhs.noticeAcceptedAt {
      noticeVersion = lDate <= rDate ? (lhs.noticeVersion ?? rhs.noticeVersion) : (rhs.noticeVersion ?? lhs.noticeVersion)
    } else {
      noticeVersion = lhs.noticeVersion ?? rhs.noticeVersion
    }

    return AccessRecord(
      schemaVersion: currentSchemaVersion,
      cohort: cohort,
      noticeAcceptedAt: noticeAcceptedAt,
      noticeVersion: noticeVersion,
      fullAccessStartedAt: earliest(lhs.fullAccessStartedAt, rhs.fullAccessStartedAt),
      fullAccessExpiresAt: earliest(lhs.fullAccessExpiresAt, rhs.fullAccessExpiresAt),
      recoveryExpiresAt: nil,
      lastTrustedAt: latest(lhs.lastTrustedAt, rhs.lastTrustedAt),
      paidEntitlementObservedAt: earliest(lhs.paidEntitlementObservedAt, rhs.paidEntitlementObservedAt),
      feedbackExtensionGrantedAt: earliest(lhs.feedbackExtensionGrantedAt, rhs.feedbackExtensionGrantedAt),
      freeExportsUsed: max(lhs.freeExportsUsed, rhs.freeExportsUsed),
      appTransactionOriginalPurchaseDate: earliest(
        lhs.appTransactionOriginalPurchaseDate,
        rhs.appTransactionOriginalPurchaseDate
      )
    )
  }

  static func migrateToCurrentPolicy(
    _ storedRecord: AccessRecord,
    calendar: Calendar = .current,
    configuration: AccessConfiguration = .current
  ) -> AccessRecord? {
    guard (1...currentSchemaVersion).contains(storedRecord.schemaVersion) else {
      return nil
    }
    guard storedRecord.schemaVersion < currentSchemaVersion else { return storedRecord }

    var migrated = storedRecord
    migrated.schemaVersion = currentSchemaVersion
    migrated.recoveryExpiresAt = nil
    if storedRecord.schemaVersion == 1 {
      migrated.noticeVersion =
        migrated.noticeAcceptedAt == nil ? nil : AccessConfiguration.noticeVersion
      if migrated.paidEntitlementObservedAt == nil,
        let start = migrated.fullAccessStartedAt,
        migrated.fullAccessExpiresAt == nil
      {
        guard
          let fullEnd = calendar.date(
            byAdding: .day,
            value: configuration.fullAccessDays,
            to: start
          )
        else { return nil }
        migrated.fullAccessExpiresAt = fullEnd
      }
    }
    return migrated
  }

  static func paidAccessObserved(cohort: AccessCohort, at now: Date) -> AccessRecord {
    AccessRecord(
      cohort: cohort,
      noticeAcceptedAt: nil,
      noticeVersion: nil,
      fullAccessStartedAt: nil,
      fullAccessExpiresAt: nil,
      recoveryExpiresAt: nil,
      lastTrustedAt: now,
      paidEntitlementObservedAt: now,
      feedbackExtensionGrantedAt: nil,
      freeExportsUsed: 0,
      appTransactionOriginalPurchaseDate: nil
    )
  }

  func trustedNow(_ candidate: Date) -> Date {
    max(candidate, lastTrustedAt ?? candidate)
  }
}

enum AccessPolicy {
  static func resolve(
    record: AccessRecord?,
    missingRecordCohort: AccessCohort,
    now: Date,
    hasPaidAccess: Bool,
    storageAvailable: Bool = true,
    configuration: AccessConfiguration = .current
  ) -> AppAccessState {
    if hasPaidAccess { return .purchased }
    guard storageAvailable else { return .storageUnavailable }
    guard let record else {
      return missingRecordCohort == .newUser ? .newUserNotice : .existingUserNotice
    }
    if record.paidEntitlementObservedAt != nil, record.fullAccessStartedAt == nil {
      return .mandatoryPaywall
    }
    let trustedNow = record.trustedNow(now)
    guard record.noticeAcceptedAt != nil,
      let fullStart = record.fullAccessStartedAt,
      let fullEnd = record.fullAccessExpiresAt,
      fullEnd > fullStart
    else {
      return record.cohort == .newUser ? .newUserNotice : .existingUserNotice
    }
    if record.freeExportsUsed >= configuration.freeExportsLimit {
      return .mandatoryPaywall
    }
    if trustedNow < fullEnd {
      return .temporaryFullAccess(expiresAt: fullEnd, cohort: record.cohort)
    }
    return .mandatoryPaywall
  }

  static func refreshed(_ record: AccessRecord, at now: Date) -> AccessRecord {
    var updated = record
    updated.lastTrustedAt = record.trustedNow(now)
    return updated
  }
}

enum AccessBoundarySavePolicy {
  static func canIssueLease(
    for documentID: String,
    activeEditorDocumentID: String?,
    documentIsPersisted: Bool,
    previousState: AppAccessState,
    nextState: AppAccessState,
    leaseAlreadyIssued: Bool
  ) -> Bool {
    previousState.hasFullAccess
      && !nextState.hasFullAccess
      && nextState.isReadOnly
      && activeEditorDocumentID == documentID
      && documentIsPersisted
      && !leaseAlreadyIssued
  }
}

enum AccessRecordLoadResult {
  case record(AccessRecord)
  case missing
  case unavailable(OSStatus)
}

/// 2-layer persistent storage (paired with StoreKit 2 `AppTransaction` as Layer 3):
/// Keychain (`kSecAttrAccessibleAfterFirstUnlock`) + iCloud KVS (`maskid.commercialAccess.v5`).
/// Reconciles monotonically so uninstalls, reinstalls, or device wipes cannot restart the trial.
struct AccessStateStore {
  static let service = "com.romerodev.shield.access-state"
  static let account = "commercial-access-v1"
  static let ubiquitousKey = "maskid.commercialAccess.v5"

  private let service: String
  private let account: String
  private let ubiquitousKey: String
  private let useUbiquitousStore: Bool

  init(
    service: String = Self.service,
    account: String = Self.account,
    ubiquitousKey: String = Self.ubiquitousKey,
    useUbiquitousStore: Bool = true
  ) {
    self.service = service
    self.account = account
    self.ubiquitousKey = ubiquitousKey
    self.useUbiquitousStore = useUbiquitousStore
  }

  func load() -> AccessRecordLoadResult {
    let keychainResult = loadKeychainRecord()
    let cloudRecord = useUbiquitousStore ? loadUbiquitousRecord() : nil

    switch keychainResult {
    case .unavailable(let status):
      return .unavailable(status)
    case .missing:
      guard let cloudRecord else { return .missing }
      guard let migrated = AccessRecord.migrateToCurrentPolicy(cloudRecord) else {
        return .unavailable(errSecDecode)
      }
      _ = saveKeychainRecord(migrated)
      if migrated != cloudRecord {
        saveUbiquitousRecord(migrated)
      }
      return .record(migrated)
    case .record(let storedKeychain):
      guard let migratedKeychain = AccessRecord.migrateToCurrentPolicy(storedKeychain) else {
        return .unavailable(errSecDecode)
      }
      let resolved: AccessRecord
      if let cloudRecord, let migratedCloud = AccessRecord.migrateToCurrentPolicy(cloudRecord) {
        resolved = AccessRecord.merged(migratedKeychain, migratedCloud)
      } else {
        resolved = migratedKeychain
      }

      if resolved != storedKeychain, !saveKeychainRecord(resolved) {
        return .unavailable(errSecIO)
      }
      if useUbiquitousStore, resolved != cloudRecord {
        saveUbiquitousRecord(resolved)
      }
      return .record(resolved)
    }
  }

  @discardableResult
  func save(_ record: AccessRecord) -> Bool {
    let savedKeychain = saveKeychainRecord(record)
    if useUbiquitousStore {
      saveUbiquitousRecord(record)
    }
    return savedKeychain
  }

  private func loadKeychainRecord() -> AccessRecordLoadResult {
    let query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecAttrAccount as String: account,
      kSecReturnData as String: true,
      kSecMatchLimit as String: kSecMatchLimitOne,
    ]
    var result: CFTypeRef?
    let status = SecItemCopyMatching(query as CFDictionary, &result)
    if status == errSecItemNotFound { return .missing }
    guard status == errSecSuccess,
      let data = result as? Data,
      let storedRecord = try? JSONDecoder().decode(AccessRecord.self, from: data)
    else { return .unavailable(status == errSecSuccess ? errSecDecode : status) }
    return .record(storedRecord)
  }

  @discardableResult
  private func saveKeychainRecord(_ record: AccessRecord) -> Bool {
    guard let data = try? JSONEncoder().encode(record) else { return false }
    let key: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecAttrAccount as String: account,
    ]
    let update: [String: Any] = [
      kSecValueData as String: data,
      kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock,
    ]
    let status = SecItemUpdate(key as CFDictionary, update as CFDictionary)
    if status == errSecSuccess { return true }
    guard status == errSecItemNotFound else { return false }
    var add = key
    add[kSecValueData as String] = data
    add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
    return SecItemAdd(add as CFDictionary, nil) == errSecSuccess
  }

  private func loadUbiquitousRecord() -> AccessRecord? {
    guard let data = NSUbiquitousKeyValueStore.default.data(forKey: ubiquitousKey) else {
      return nil
    }
    return try? JSONDecoder().decode(AccessRecord.self, from: data)
  }

  private func saveUbiquitousRecord(_ record: AccessRecord) {
    guard let data = try? JSONEncoder().encode(record) else { return }
    NSUbiquitousKeyValueStore.default.set(data, forKey: ubiquitousKey)
    NSUbiquitousKeyValueStore.default.synchronize()
  }
}

enum SubscriptionDurationUnit: Equatable {
  case day
  case week
  case month
  case year
  case other
}

struct SubscriptionProductSnapshot: Equatable {
  let productIdentifier: String
  let price: Decimal
  let displayPrice: String
  let durationUnit: SubscriptionDurationUnit
  let durationValue: Int
  let subscriptionGroupIdentifier: String
  let subscriptionGroupLevel: Int
  let hasIntroductoryOffer: Bool
}

struct AnnualEventPricing: Equatable {
  let standardPrice: Decimal
  let eventPrice: Decimal
  let standardDisplayPrice: String
  let eventDisplayPrice: String
  let discount: Decimal
  let discountPercent: Int
}

enum AnnualEventPriceValidator {
  static let standardProductID = ShieldProduct.annual.rawValue
  static let eventProductID = ShieldProduct.annualEvent.rawValue
  static let maximumTargetDeviation = Decimal(string: "0.05")!

  static func validate(
    standard: SubscriptionProductSnapshot,
    event: SubscriptionProductSnapshot,
    expectedEventProductIdentifier: String = eventProductID,
    targetDiscountPercent: Int = 50
  ) -> AnnualEventPricing? {
    guard standard.productIdentifier == standardProductID,
      event.productIdentifier == expectedEventProductIdentifier,
      (1...99).contains(targetDiscountPercent),
      standard.price > 0,
      event.price > 0,
      event.price < standard.price,
      !standard.displayPrice.isEmpty,
      !event.displayPrice.isEmpty,
      standard.durationUnit == .year,
      standard.durationValue == 1,
      event.durationUnit == .year,
      event.durationValue == 1,
      !standard.subscriptionGroupIdentifier.isEmpty,
      standard.subscriptionGroupIdentifier == event.subscriptionGroupIdentifier,
      standard.subscriptionGroupLevel == event.subscriptionGroupLevel,
      !event.hasIntroductoryOffer
    else {
      return nil
    }

    let discount = (standard.price - event.price) / standard.price
    let targetDiscount = Decimal(targetDiscountPercent) / 100
    let deviation =
      discount >= targetDiscount
      ? discount - targetDiscount
      : targetDiscount - discount
    guard deviation <= maximumTargetDeviation else { return nil }

    let percent = Int(
      NSDecimalNumber(decimal: discount * Decimal(100)).doubleValue.rounded()
    )
    return AnnualEventPricing(
      standardPrice: standard.price,
      eventPrice: event.price,
      standardDisplayPrice: standard.displayPrice,
      eventDisplayPrice: event.displayPrice,
      discount: discount,
      discountPercent: percent
    )
  }
}

enum SubscriptionPaywallExperienceResolver {
  static func shouldUseEvent(
    eventIsActive: Bool,
    monetizationConfigured: Bool,
    userIsNotConfirmedFree: Bool,
    eventOfferingAvailable: Bool,
    expectedProductsAvailable: Bool,
    validatedPricing: AnnualEventPricing?
  ) -> Bool {
    eventIsActive
      && monetizationConfigured
      && !userIsNotConfirmedFree
      && eventOfferingAvailable
      && expectedProductsAvailable
      && validatedPricing != nil
  }
}
