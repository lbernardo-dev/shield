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

  @Test("Fresh installations must see the notice before the trial starts")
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
        hasPaidAccess: false
      ) == .newUserNotice)
    #expect(state(AccessRecord(cohort: .existingFreeUser)) == .existingUserNotice)
    #expect(state(trial()) == .temporaryFullAccess(documentsLeft: 3, cohort: .newUser))
  }

  private func trial(_ documents: Set<String> = []) -> AccessRecord {
    AccessRecord(cohort: .newUser, noticeAcceptedAt: start, protectedDocumentIDs: documents)
  }

  private func state(
    _ record: AccessRecord?, paid: Bool = false, storage: Bool = true
  ) -> AppAccessState {
    AccessPolicy.resolve(
      record: record, missingRecordCohort: .newUser, hasPaidAccess: paid, storageAvailable: storage)
  }

  @Test("The trial ends after three different documents, never by time")
  func trialCountsDocuments() {
    #expect(AccessConfiguration.current.freeDocumentsLimit == 3)
    #expect(state(trial(["a", "b"])) == .temporaryFullAccess(documentsLeft: 1, cohort: .newUser))
    #expect(state(trial(["a", "b", "c"])) == .mandatoryPaywall)
    var repeated = trial(["a"])
    repeated.protectedDocumentIDs.insert("a")
    #expect(state(repeated) == .temporaryFullAccess(documentsLeft: 2, cohort: .newUser))
  }

  @Test("Merging devices adds their documents and never gives any back")
  func mergeAddsDocuments() {
    var other = trial(["b", "c"])
    other.cohort = .existingFreeUser
    let merged = AccessRecord.merged(trial(["a", "b"]), other)
    #expect(merged.protectedDocumentIDs == ["a", "b", "c"])
    #expect(merged.cohort == .existingFreeUser)
    #expect(AccessRecord.merged(merged, trial()) == merged)
  }

  @Test("Every stored day-based trial restarts once, whatever its dates or exports", arguments: 1...5)
  func oldTrialsRestart(version: Int) throws {
    // Dates as 1.2.0 stored them after moving the start back to the first download.
    let stored = Data(
      """
      {"schemaVersion":\(version),"cohort":"newUser","noticeAcceptedAt":0,"noticeVersion":"old",
      "fullAccessStartedAt":0,"fullAccessExpiresAt":259200,"lastTrustedAt":900000,
      "freeExportsUsed":2,"appTransactionOriginalPurchaseDate":0}
      """.utf8)
    let old = try JSONDecoder().decode(AccessRecord.self, from: stored)
    let migrated = try #require(AccessRecord.migrateToCurrentPolicy(old))
    #expect(state(migrated) == .newUserNotice)

    var started = migrated
    started.noticeAcceptedAt = start
    started.protectedDocumentIDs = ["a"]
    let reloaded = try JSONDecoder().decode(
      AccessRecord.self, from: JSONEncoder().encode(started))
    #expect(AccessRecord.migrateToCurrentPolicy(reloaded) == started)
  }

  @Test("Paid access wins over everything; when a gift ends, the unused trial is still there")
  func paidEntitlementsTakePrecedence() {
    #expect(state(nil, paid: true, storage: false) == .purchased)
    #expect(state(trial(["a", "b", "c"]), paid: true) == .purchased)
    #expect(state(nil, storage: false) == .storageUnavailable)
    #expect(state(trial(["a"])) == .temporaryFullAccess(documentsLeft: 2, cohort: .newUser))
  }

  @Test("Mandatory-paywall mode keeps personal data actions but blocks product writes")
  func readOnlyCapabilityMatrix() {
    let ended = state(trial(["a", "b", "c"]))
    #expect(ended.allows(.viewOwnData))
    #expect(ended.allows(.exportOwnData))
    #expect(ended.allows(.deleteOwnData))
    #expect(ended.allows(.restorePurchases))
    #expect(ended.allows(.legalInformation))
    #expect(!ended.allows(.createContent))
    #expect(!ended.allows(.modifyContent))
    #expect(!ended.allows(.importContent))
    #expect(!ended.allows(.cloudWrite))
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
    #expect(trial.contains("\(AccessConfiguration.current.freeDocumentsLimit)"))
    #expect(trial.contains(AccessConfiguration.productName))
  }

  @Test("Editor boundary save lease is one-shot and limited to the active persisted document")
  func accessBoundarySaveLeaseEligibility() {
    let full = AppAccessState.temporaryFullAccess(documentsLeft: 1, cohort: .newUser)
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
