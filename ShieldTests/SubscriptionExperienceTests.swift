import Foundation
import Testing

@testable import Shield

@Suite("Subscription experience resolution")
struct SubscriptionExperienceTests {
  private func snapshot(
    id: String,
    price: Decimal,
    unit: SubscriptionDurationUnit = .year,
    duration: Int = 1,
    group: String = "shield_pro_group",
    level: Int = 1,
    introductoryOffer: Bool = false
  ) -> SubscriptionProductSnapshot {
    SubscriptionProductSnapshot(
      productIdentifier: id,
      price: price,
      displayPrice: "€\(NSDecimalNumber(decimal: price))",
      durationUnit: unit,
      durationValue: duration,
      subscriptionGroupIdentifier: group,
      subscriptionGroupLevel: level,
      hasIntroductoryOffer: introductoryOffer
    )
  }

  @Test("Accepts a localized annual Event price and computes its real discount")
  func acceptsStorefrontPrice() {
    let standard = snapshot(
      id: AnnualEventPriceValidator.standardProductID,
      price: Decimal(string: "29.99")!
    )
    let event = snapshot(
      id: AnnualEventPriceValidator.eventProductID,
      price: Decimal(string: "14.99")!
    )

    let pricing = AnnualEventPriceValidator.validate(standard: standard, event: event)

    #expect(pricing?.discountPercent == 50)
    #expect(pricing?.standardDisplayPrice == "€29.99")
    #expect(pricing?.eventDisplayPrice == "€14.99")
  }

  @Test("Recurring plans disclose the next charge, billing period, and renewal")
  @MainActor
  func renewalDisclosureMakesTheNextChargeClear() {
    let english = SubscriptionRenewalDisclosureCopy.text(
      displayPrice: "$12.99",
      renewalPeriodLabel: "/year",
      language: .en
    )
    #expect(english.contains("$12.99/year"))
    #expect(english.contains("automatically renews until canceled"))

    let spanish = SubscriptionRenewalDisclosureCopy.text(
      displayPrice: "12,99 €",
      renewalPeriodLabel: "/año",
      language: .es
    )
    #expect(spanish.contains("12,99 €/año"))
    #expect(spanish.contains("se renueva automáticamente"))
    #expect(!spanish.localizedCaseInsensitiveContains("prueba"))
  }

  @Test("Rejects product, duration, group, level, introductory offer, and price mismatches")
  func rejectsConfigurationMismatch() {
    let standard = snapshot(
      id: AnnualEventPriceValidator.standardProductID,
      price: Decimal(string: "29.99")!
    )
    let validEvent = snapshot(
      id: AnnualEventPriceValidator.eventProductID,
      price: Decimal(string: "14.99")!
    )

    #expect(
      AnnualEventPriceValidator.validate(
        standard: standard,
        event: snapshot(id: "wrong.product", price: Decimal(string: "14.99")!)
      ) == nil)
    #expect(
      AnnualEventPriceValidator.validate(
        standard: standard,
        event: snapshot(id: AnnualEventPriceValidator.eventProductID, price: 14.99, unit: .month)
      ) == nil)
    #expect(
      AnnualEventPriceValidator.validate(
        standard: standard,
        event: snapshot(id: AnnualEventPriceValidator.eventProductID, price: 14.99, group: "other")
      ) == nil)
    #expect(
      AnnualEventPriceValidator.validate(
        standard: standard,
        event: snapshot(id: AnnualEventPriceValidator.eventProductID, price: 14.99, level: 2)
      ) == nil)
    #expect(
      AnnualEventPriceValidator.validate(
        standard: standard,
        event: snapshot(
          id: AnnualEventPriceValidator.eventProductID,
          price: Decimal(string: "14.99")!,
          introductoryOffer: true
        )
      ) == nil)
    #expect(
      AnnualEventPriceValidator.validate(
        standard: standard,
        event: snapshot(
          id: AnnualEventPriceValidator.eventProductID, price: Decimal(string: "20.00")!)
      ) == nil)
    #expect(AnnualEventPriceValidator.validate(standard: standard, event: validEvent) != nil)
  }

  @Test("Automatically selects the Event paywall for a valid campaign in its scheduled window")
  func failsSafeToStandardPaywall() {
    let validPricing = AnnualEventPricing(
      standardPrice: 29.99,
      eventPrice: 14.99,
      standardDisplayPrice: "€29.99",
      eventDisplayPrice: "€14.99",
      discount: Decimal(string: "0.5002")!,
      discountPercent: 50
    )

    #expect(
      SubscriptionPaywallExperienceResolver.shouldUseEvent(
        eventIsActive: true,
        monetizationConfigured: true,
        userIsNotConfirmedFree: false,
        eventOfferingAvailable: true,
        expectedProductsAvailable: true,
        validatedPricing: validPricing
      ))
    #expect(
      !SubscriptionPaywallExperienceResolver.shouldUseEvent(
        eventIsActive: false,
        monetizationConfigured: true,
        userIsNotConfirmedFree: false,
        eventOfferingAvailable: true,
        expectedProductsAvailable: true,
        validatedPricing: validPricing
      ))
    #expect(
      !SubscriptionPaywallExperienceResolver.shouldUseEvent(
        eventIsActive: true,
        monetizationConfigured: true,
        userIsNotConfirmedFree: true,
        eventOfferingAvailable: true,
        expectedProductsAvailable: true,
        validatedPricing: validPricing
      ))
    #expect(
      !SubscriptionPaywallExperienceResolver.shouldUseEvent(
        eventIsActive: true,
        monetizationConfigured: true,
        userIsNotConfirmedFree: false,
        eventOfferingAvailable: true,
        expectedProductsAvailable: true,
        validatedPricing: nil
      ))
  }

  @Test("Halloween campaign follows its scheduled device-local window")
  func halloweenCampaignWindow() {
    let zone = TimeZone(identifier: "Europe/Madrid")!
    let calendar = Calendar(identifier: .gregorian)
    let before = calendar.date(
      from: DateComponents(timeZone: zone, year: 2026, month: 9, day: 30, hour: 23, minute: 59))!
    let active = calendar.date(
      from: DateComponents(timeZone: zone, year: 2026, month: 10, day: 15, hour: 12))!
    let after = calendar.date(
      from: DateComponents(timeZone: zone, year: 2026, month: 11, day: 1, hour: 0))!

    #expect(
      SeasonalThemeResolver.activeScheduledTheme(
        at: SeasonalThemeClock(now: before, timeZone: zone)
      ) == nil)
    #expect(
      SeasonalThemeResolver.activeScheduledTheme(
        at: SeasonalThemeClock(now: active, timeZone: zone)
      ) == .halloween2026)
    #expect(
      SeasonalThemeResolver.activeScheduledTheme(
        at: SeasonalThemeClock(now: after, timeZone: zone)
      ) == nil)
  }

  @Test("Uses the active event's configured discount target")
  func usesCampaignDiscountTarget() {
    let standard = snapshot(id: AnnualEventPriceValidator.standardProductID, price: 29.99)
    let event = snapshot(id: AnnualEventPriceValidator.eventProductID, price: 17.99)

    #expect(
      AnnualEventPriceValidator.validate(
        standard: standard,
        event: event,
        targetDiscountPercent: 40
      ) != nil)
    #expect(
      AnnualEventPriceValidator.validate(
        standard: standard,
        event: event,
        targetDiscountPercent: 50
      ) == nil)
  }
}

@Suite("Temporal commercial access policy")
struct AccessPolicyTests {
  private let start = Date(timeIntervalSince1970: 1_800_000_000)

  private func date(days: Int, from date: Date? = nil) -> Date {
    Calendar(identifier: .gregorian).date(byAdding: .day, value: days, to: date ?? start)!
  }

  @Test("Fresh installations must see the notice before the 3-day clock starts")
  func freshInstallRequiresNotice() {
    #expect(
      AccessMigrationClassifier.cohort(
        preMigrationInstallEvidence: false,
        wasOnboarded: false,
        savedDocumentCount: 0,
        previouslyProcessedDocumentCount: 0
      ) == .newUser)
    #expect(
      AccessMigrationClassifier.cohort(
        preMigrationInstallEvidence: true,
        wasOnboarded: false,
        savedDocumentCount: 0,
        previouslyProcessedDocumentCount: 0
      ) == .existingFreeUser)
    #expect(
      AccessMigrationClassifier.cohort(
        preMigrationInstallEvidence: false,
        wasOnboarded: false,
        savedDocumentCount: 1,
        previouslyProcessedDocumentCount: 0
      ) == .existingFreeUser)
    #expect(
      AccessPolicy.resolve(
        record: nil,
        missingRecordCohort: .newUser,
        now: start,
        hasPaidAccess: false
      ) == .newUserNotice)
    let accepted = AccessRecord.start(cohort: .newUser, at: start)
    #expect(accepted?.fullAccessStartedAt == start)
    #expect(accepted?.noticeAcceptedAt == start)
    #expect(accepted?.noticeVersion == AccessConfiguration.noticeVersion)
    #expect(accepted?.fullAccessExpiresAt == date(days: 3))
    #expect(accepted?.freeExportsUsed == 0)
  }

  @Test("Existing Free installs receive the 3-day / 2-export hybrid trial and no recovery extension")
  func existingFreeMigrationWindow() {
    let record = AccessRecord.start(cohort: .existingFreeUser, at: start)!
    #expect(record.fullAccessExpiresAt == date(days: 3))
    #expect(record.recoveryExpiresAt == nil)
    #expect(
      AccessPolicy.resolve(
        record: record,
        missingRecordCohort: .existingFreeUser,
        now: date(days: 2),
        hasPaidAccess: false
      ).hasFullAccess)
    #expect(
      AccessPolicy.resolve(
        record: record,
        missingRecordCohort: .existingFreeUser,
        now: date(days: 3),
        hasPaidAccess: false
      ) == .mandatoryPaywall)

    var legacyRecord = record
    legacyRecord.schemaVersion = 1
    legacyRecord.fullAccessExpiresAt = nil
    legacyRecord.recoveryExpiresAt = date(days: 60)
    let migratedRecord = AccessRecord.migrateToCurrentPolicy(legacyRecord)!
    #expect(migratedRecord.fullAccessStartedAt == start)
    #expect(migratedRecord.fullAccessExpiresAt == date(days: 3))
    #expect(migratedRecord.recoveryExpiresAt == nil)
  }

  @Test("New-user access expires after 3 days or 2 clean exports, whichever comes first")
  func newUserExpiry() {
    let record = AccessRecord.start(cohort: .newUser, at: start)!
    #expect(
      AccessPolicy.resolve(
        record: record,
        missingRecordCohort: .newUser,
        now: date(days: 2),
        hasPaidAccess: false
      ).hasFullAccess)
    #expect(
      AccessPolicy.resolve(
        record: record,
        missingRecordCohort: .newUser,
        now: date(days: 3),
        hasPaidAccess: false
      ) == .mandatoryPaywall)

    let afterOneExport = AccessRecord.recordingFreeExport(record, at: start)
    #expect(afterOneExport.freeExportsUsed == 1)
    #expect(
      AccessPolicy.resolve(
        record: afterOneExport,
        missingRecordCohort: .newUser,
        now: start,
        hasPaidAccess: false
      ).hasFullAccess)

    let afterTwoExports = AccessRecord.recordingFreeExport(afterOneExport, at: start)
    #expect(afterTwoExports.freeExportsUsed == 2)
    #expect(
      AccessPolicy.resolve(
        record: afterTwoExports,
        missingRecordCohort: .newUser,
        now: start,
        hasPaidAccess: false
      ) == .mandatoryPaywall)
  }

  @Test("Monotonic merge prevents reinstalling or syncing from granting extra time or resetting exports")
  func monotonicMergeAndAppTransactionAnchor() {
    let olderStart = date(days: -5)
    let anchored = AccessRecord.anchoredToAppTransaction(
      originalPurchaseDate: olderStart,
      cohort: .newUser,
      at: start
    )!
    #expect(anchored.fullAccessStartedAt == olderStart)
    #expect(anchored.fullAccessExpiresAt == date(days: -2))
    #expect(anchored.appTransactionOriginalPurchaseDate == olderStart)

    var deviceA = AccessRecord.start(cohort: .newUser, at: start)!
    deviceA = AccessRecord.recordingFreeExport(deviceA, at: start)
    deviceA = AccessRecord.recordingFreeExport(deviceA, at: start)

    let deviceB = AccessRecord.start(cohort: .existingFreeUser, at: date(days: 2))!
    let merged = AccessRecord.merged(deviceA, deviceB)
    #expect(merged.cohort == .existingFreeUser)
    #expect(merged.freeExportsUsed == 2)
    #expect(merged.fullAccessStartedAt == start)
    #expect(merged.fullAccessExpiresAt == date(days: 3))
    #expect(merged.lastTrustedAt == date(days: 2))
  }

  @Test("Paid purchases take precedence over expired access and storage errors")
  func paidEntitlementsTakePrecedence() {
    #expect(
      AccessPolicy.resolve(
        record: nil,
        missingRecordCohort: .existingFreeUser,
        now: start,
        hasPaidAccess: true,
        storageAvailable: false
      ) == .purchased)
    let previouslyPaid = AccessRecord.paidAccessObserved(cohort: .existingFreeUser, at: start)
    #expect(
      AccessPolicy.resolve(
        record: previouslyPaid,
        missingRecordCohort: .existingFreeUser,
        now: date(days: 1),
        hasPaidAccess: false
      ) == .mandatoryPaywall)
  }

  @Test("Recovery and mandatory-paywall modes keep personal data actions but block product writes")
  func readOnlyCapabilityMatrix() {
    let record = AccessRecord.start(cohort: .existingFreeUser, at: start)!
    let recovery = AccessPolicy.resolve(
      record: record,
      missingRecordCohort: .existingFreeUser,
      now: date(days: 30),
      hasPaidAccess: false
    )
    #expect(recovery.allows(.viewOwnData))
    #expect(recovery.allows(.exportOwnData))
    #expect(recovery.allows(.deleteOwnData))
    #expect(recovery.allows(.restorePurchases))
    #expect(recovery.allows(.legalInformation))
    #expect(!recovery.allows(.createContent))
    #expect(!recovery.allows(.modifyContent))
    #expect(!recovery.allows(.importContent))
    #expect(!recovery.allows(.cloudWrite))
  }

  @Test("Clock rollback cannot move the policy before its last stored trusted time")
  func clockRollbackClampsToLastTrustedValue() {
    var record = AccessRecord.start(cohort: .newUser, at: start)!
    record.lastTrustedAt = date(days: 2)
    #expect(record.trustedNow(date(days: 1)) == date(days: 2))
    #expect(
      AccessPolicy.resolve(
        record: record,
        missingRecordCohort: .newUser,
        now: date(days: 1),
        hasPaidAccess: false
      ) == .temporaryFullAccess(expiresAt: date(days: 3), cohort: .newUser))
  }

  @Test("Unaccepted notice cannot expose full access even if a malformed record has dates")
  func acceptanceIsRequiredForFullAccess() {
    var record = AccessRecord.start(cohort: .existingFreeUser, at: start)!
    record.noticeAcceptedAt = nil
    #expect(
      AccessPolicy.resolve(
        record: record,
        missingRecordCohort: .existingFreeUser,
        now: start,
        hasPaidAccess: false
      ) == .existingUserNotice)
  }

  @Test("Legacy v4 records keep their previously granted expiry without extending or shortening")
  func legacyV4PreservesStoredExpiry() {
    var record = AccessRecord.start(cohort: .newUser, at: start)!
    record.schemaVersion = 4
    record.fullAccessExpiresAt = date(days: 15)
    let migrated = AccessRecord.migrateToCurrentPolicy(record)!
    #expect(migrated.schemaVersion == AccessRecord.currentSchemaVersion)
    #expect(migrated.fullAccessExpiresAt == date(days: 15))
    #expect(migrated.freeExportsUsed == 0)
  }

  @Test("Every text takes the offer from the single source", arguments: ["en", "es"])
  func offerTextsUseTheSingleSource(language: String) throws {
    let folder = try #require(Bundle.main.url(forResource: language, withExtension: "lproj"))
    let tables = try FileManager.default.contentsOfDirectory(
      at: folder, includingPropertiesForKeys: nil
    ).filter { $0.pathExtension == "strings" }
    #expect(!tables.isEmpty)
    let days = try Regex(#"\b\d+[ -](calendar |more )?(days?|días?)\b|Lifetime|Premium"#)
    for table in tables {
      let texts = try #require(NSDictionary(contentsOf: table) as? [String: String])
      for (key, text) in texts where !key.hasPrefix("release_117_") && !key.hasPrefix("release_118_")
        && (key.contains("access") || key.contains("trial")
        || key.contains("paywall") || key.contains("subscription") || key.contains("pro_")) {
        #expect(!text.contains(days), "\(table.lastPathComponent) \(key): \(text)")
        #expect(!AccessConfiguration.fillingOffer(in: text).contains("{"), "\(key)")
      }
    }
    let appLanguage = try #require(AppLanguage(rawValue: language))
    let trial = LanguageManager.shared.t(
      "settings_subscription_trial_body", table: "SettingsInfo", language: appLanguage)
    #expect(trial.contains("\(AccessConfiguration.current.fullAccessDays)"))
    #expect(trial.contains("\(AccessConfiguration.current.freeExportsLimit)"))
    #expect(trial.contains(AccessConfiguration.productName))
  }

  @Test("Access periods use the central configuration defaults and can be changed centrally")
  func configurableAccessPeriods() {
    let defaults = AccessConfiguration.current
    #expect(defaults.fullAccessDays == 3)
    #expect(defaults.freeExportsLimit == 2)

    let futurePolicy = AccessConfiguration(fullAccessDays: 14, freeExportsLimit: 5)
    let newRecord = AccessRecord.start(
      cohort: .newUser,
      at: start,
      configuration: futurePolicy
    )
    let existingRecord = AccessRecord.start(
      cohort: .existingFreeUser,
      at: start,
      configuration: futurePolicy
    )
    #expect(newRecord?.fullAccessExpiresAt == date(days: 14))
    #expect(existingRecord?.fullAccessExpiresAt == date(days: 14))
    #expect(existingRecord?.recoveryExpiresAt == nil)
  }

  @Test("Calendar-day periods remain at local noon across the Madrid daylight-saving boundary")
  func calendarDaysAcrossDaylightSaving() {
    var madrid = Calendar(identifier: .gregorian)
    madrid.timeZone = TimeZone(identifier: "Europe/Madrid")!
    let localStart = madrid.date(
      from: DateComponents(
        year: 2026,
        month: 3,
        day: 28,
        hour: 12
      ))!
    let record = AccessRecord.start(
      cohort: .newUser,
      at: localStart,
      calendar: madrid
    )!
    let expectedLocalExpiry = madrid.date(
      from: DateComponents(
        year: 2026,
        month: 3,
        day: 31,
        hour: 12
      ))!
    #expect(record.fullAccessExpiresAt == expectedLocalExpiry)
    #expect(record.fullAccessExpiresAt!.timeIntervalSince(localStart) == 3 * 24 * 60 * 60 - 60 * 60)
  }

  @Test("Editor boundary save lease is one-shot and limited to the active persisted document")
  func accessBoundarySaveLeaseEligibility() {
    let full = AppAccessState.temporaryFullAccess(expiresAt: date(days: 3), cohort: .newUser)
    let readonly = AppAccessState.mandatoryPaywall
    #expect(
      AccessBoundarySavePolicy.canIssueLease(
        for: "doc-1",
        activeEditorDocumentID: "doc-1",
        documentIsPersisted: true,
        previousState: full,
        nextState: readonly,
        leaseAlreadyIssued: false
      ))
    #expect(
      !AccessBoundarySavePolicy.canIssueLease(
        for: "doc-1",
        activeEditorDocumentID: "doc-2",
        documentIsPersisted: true,
        previousState: full,
        nextState: readonly,
        leaseAlreadyIssued: false
      ))
    #expect(
      !AccessBoundarySavePolicy.canIssueLease(
        for: "unsaved-doc",
        activeEditorDocumentID: "unsaved-doc",
        documentIsPersisted: false,
        previousState: full,
        nextState: readonly,
        leaseAlreadyIssued: false
      ))
    #expect(
      !AccessBoundarySavePolicy.canIssueLease(
        for: "doc-1",
        activeEditorDocumentID: "doc-1",
        documentIsPersisted: true,
        previousState: full,
        nextState: .purchased,
        leaseAlreadyIssued: false
      ))
    #expect(
      !AccessBoundarySavePolicy.canIssueLease(
        for: "doc-1",
        activeEditorDocumentID: "doc-1",
        documentIsPersisted: true,
        previousState: full,
        nextState: readonly,
        leaseAlreadyIssued: true
      ))
  }
}
