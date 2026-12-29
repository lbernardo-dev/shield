import Foundation
import Security

enum AccessCohort: String, Codable, Equatable {
  case newUser
  case existingFreeUser
}

/// The offer: how many different documents the free trial protects, and the product name. Logic
/// uses these values and every localized text pulls them through `{freeDocuments}` and `{product}`.
struct AccessConfiguration: Equatable {
  static let productName = "MaskID Pro"
  var freeDocumentsLimit = 3

  static let current = AccessConfiguration()
  static let noticeVersion = "commercial-access-2026-12-v6"

  static func fillingOffer(in text: String) -> String {
    guard text.contains("{") else { return text }
    return
      text
      .replacingOccurrences(of: "{freeDocuments}", with: String(current.freeDocumentsLimit))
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
  case temporaryFullAccess(documentsLeft: Int, cohort: AccessCohort)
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

/// The trial counts different protected documents, never days: exporting the same one again is free.
struct AccessRecord: Codable, Equatable {
  static let currentSchemaVersion = 6

  var schemaVersion = currentSchemaVersion
  var cohort: AccessCohort
  var noticeAcceptedAt: Date?
  var noticeVersion: String?
  /// Only a permanent unlock is noted here. A temporary grant must be able to end.
  var paidEntitlementObservedAt: Date?
  var protectedDocumentIDs: Set<String> = []

  init(
    cohort: AccessCohort,
    noticeAcceptedAt: Date? = nil,
    paidEntitlementObservedAt: Date? = nil,
    protectedDocumentIDs: Set<String> = []
  ) {
    self.cohort = cohort
    self.noticeAcceptedAt = noticeAcceptedAt
    self.noticeVersion = noticeAcceptedAt == nil ? nil : AccessConfiguration.noticeVersion
    self.paidEntitlementObservedAt = paidEntitlementObservedAt
    self.protectedDocumentIDs = protectedDocumentIDs
  }

  init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    schemaVersion = try container.decode(Int.self, forKey: .schemaVersion)
    cohort = try container.decode(AccessCohort.self, forKey: .cohort)
    noticeAcceptedAt = try container.decodeIfPresent(Date.self, forKey: .noticeAcceptedAt)
    noticeVersion = try container.decodeIfPresent(String.self, forKey: .noticeVersion)
    paidEntitlementObservedAt = try container.decodeIfPresent(
      Date.self, forKey: .paidEntitlementObservedAt)
    protectedDocumentIDs =
      try container.decodeIfPresent(Set<String>.self, forKey: .protectedDocumentIDs) ?? []
  }

  /// Merges two records (Keychain + iCloud KVS) so reinstalling or syncing another device can
  /// never give documents back.
  static func merged(_ lhs: AccessRecord, _ rhs: AccessRecord) -> AccessRecord {
    func earliest(_ a: Date?, _ b: Date?) -> Date? { [a, b].compactMap { $0 }.min() }
    return AccessRecord(
      cohort: lhs.cohort == .existingFreeUser ? lhs.cohort : rhs.cohort,
      noticeAcceptedAt: earliest(lhs.noticeAcceptedAt, rhs.noticeAcceptedAt),
      paidEntitlementObservedAt: earliest(
        lhs.paidEntitlementObservedAt, rhs.paidEntitlementObservedAt),
      protectedDocumentIDs: lhs.protectedDocumentIDs.union(rhs.protectedDocumentIDs)
    )
  }

  /// Records up to v5 counted days, and some lost their trial to a wrong start date. Everyone who
  /// has not bought starts the document trial once, from the notice.
  static func migrateToCurrentPolicy(_ storedRecord: AccessRecord) -> AccessRecord? {
    guard (1...currentSchemaVersion).contains(storedRecord.schemaVersion) else { return nil }
    guard storedRecord.schemaVersion < currentSchemaVersion else { return storedRecord }
    return AccessRecord(
      cohort: storedRecord.cohort,
      paidEntitlementObservedAt: storedRecord.paidEntitlementObservedAt
    )
  }
}

enum AccessPolicy {
  static func resolve(
    record: AccessRecord?,
    missingRecordCohort: AccessCohort,
    hasPaidAccess: Bool,
    storageAvailable: Bool = true,
    configuration: AccessConfiguration = .current
  ) -> AppAccessState {
    if hasPaidAccess { return .purchased }
    guard storageAvailable else { return .storageUnavailable }
    guard let record, record.noticeAcceptedAt != nil else {
      return (record?.cohort ?? missingRecordCohort) == .newUser
        ? .newUserNotice : .existingUserNotice
    }
    let documentsLeft = configuration.freeDocumentsLimit - record.protectedDocumentIDs.count
    return documentsLeft > 0
      ? .temporaryFullAccess(documentsLeft: documentsLeft, cohort: record.cohort)
      : .mandatoryPaywall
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

/// Keychain (`kSecAttrAccessibleAfterFirstUnlock`, survives a reinstall) + iCloud KVS (survives a
/// new device). The KVS key changes with the schema so older versions cannot overwrite it.
struct AccessStateStore {
  static let service = "com.romerodev.shield.access-state"
  static let account = "commercial-access-v1"
  static let ubiquitousKey = "maskid.commercialAccess.v6"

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
