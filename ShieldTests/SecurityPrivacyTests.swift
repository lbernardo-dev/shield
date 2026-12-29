import Foundation
import CloudKit
import CryptoKit
import Testing
@testable import Shield

@Suite("Security and privacy", .serialized)
struct SecurityPrivacyTests {
    @Test("Workspace PIN is optional when no usable biometric method is available")
    @MainActor
    func workspaceAuthenticationRequiresAUsableMethod() {
        #expect(AppSessionCoordinator.shouldStartAuthenticated(
            isOnboarded: true,
            hasPIN: false,
            biometricEnabled: false,
            biometricsAvailable: false
        ))
        #expect(AppSessionCoordinator.shouldStartAuthenticated(
            isOnboarded: true,
            hasPIN: false,
            biometricEnabled: true,
            biometricsAvailable: false
        ))
        #expect(!AppSessionCoordinator.shouldStartAuthenticated(
            isOnboarded: true,
            hasPIN: false,
            biometricEnabled: true,
            biometricsAvailable: true
        ))
        #expect(!AppSessionCoordinator.shouldStartAuthenticated(
            isOnboarded: true,
            hasPIN: true,
            biometricEnabled: false,
            biometricsAvailable: false
        ))
        #expect(!AppSessionCoordinator.shouldStartAuthenticated(
            isOnboarded: false,
            hasPIN: false,
            biometricEnabled: false,
            biometricsAvailable: false
        ))
    }

    @Test("A missing CloudKit record type is recognized without exposing an internal error")
    @MainActor
    func missingCloudKitRecordType() {
        let error = CKError(.unknownItem)
        #expect(CloudSyncManager.isMissingRecordTypeError(error))
        #expect(!CloudSyncManager.isMissingRecordTypeError(CKError(.networkUnavailable)))
    }

    @Test("Non-queryable Production CloudKit errors fall back safely without blocking sync")
    @MainActor
    func nonQueryableCloudKitErrorsAreRecognized() {
        #expect(CloudSyncManager.isNonQueryableOrMissingSchemaError(CKError(.unknownItem)))
        #expect(CloudSyncManager.isNonQueryableOrMissingSchemaError(CKError(.invalidArguments)))
        #expect(CloudSyncManager.isNonQueryableOrMissingSchemaError(CKError(.serverRejectedRequest)))
        #expect(!CloudSyncManager.isNonQueryableOrMissingSchemaError(CKError(.networkUnavailable)))
        #expect(!CloudSyncManager.isNonQueryableOrMissingSchemaError(CKError(.quotaExceeded)))
    }

    @Test("CloudKit deletion safely retries records removed by another request")
    @MainActor
    func cloudKitDeletionIsIdempotentForMissingRecords() {
        let missingRecord = CKError(.unknownItem)
        let networkFailure = CKError(.networkUnavailable)
        let missingRecordBatch = CKError(
            .partialFailure,
            userInfo: [
                CKPartialErrorsByItemIDKey: [AnyHashable("legacy-record"): missingRecord]
            ]
        )
        let mixedBatch = CKError(
            .partialFailure,
            userInfo: [
                CKPartialErrorsByItemIDKey: [
                    AnyHashable("legacy-record"): missingRecord,
                    AnyHashable("other-record"): networkFailure
                ]
            ]
        )

        #expect(CloudSyncManager.isIdempotentDeletionError(missingRecord))
        #expect(CloudSyncManager.isIdempotentDeletionError(missingRecordBatch))
        #expect(!CloudSyncManager.isIdempotentDeletionError(networkFailure))
        #expect(!CloudSyncManager.isIdempotentDeletionError(mixedBatch))
    }

    @Test("Vaulted documents are excluded from optional CloudKit sync")
    @MainActor
    func vaultedDocumentsAreNotEligibleForCloudSync() {
        let ordinaryDocument = DocumentItem(kind: .photo, title: "Working copy")
        let privateDocument = DocumentItem(kind: .photo, title: "Vault copy", isVaulted: true)

        #expect(CloudSyncManager.isEligibleForCloudSync(ordinaryDocument))
        #expect(!CloudSyncManager.isEligibleForCloudSync(privateDocument))
    }

    @Test("CloudKit sync requires opt-in and Pro access")
    @MainActor
    func cloudSyncRequiresOptInAndPro() {
        #expect(CloudSyncManager.canSynchronize(userOptedIn: true, hasProAccess: true))
        #expect(!CloudSyncManager.canSynchronize(userOptedIn: false, hasProAccess: true))
        #expect(!CloudSyncManager.canSynchronize(userOptedIn: true, hasProAccess: false))
        #expect(!CloudSyncManager.canSynchronize(userOptedIn: false, hasProAccess: false))
    }

    @Test("Secure storage encrypts at rest and separates vault keys")
    func encryptedStorageUsesSeparateKeyDomains() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("shield-security-\(UUID().uuidString)", isDirectory: true)
        let libraryURL = root
            .appendingPathComponent("images", isDirectory: true)
            .appendingPathComponent("fixture.bin")
        let vaultURL = root
            .appendingPathComponent("vault-images", isDirectory: true)
            .appendingPathComponent("fixture.bin")
        defer { try? FileManager.default.removeItem(at: root) }

        let plaintext = Data("sensitive-personal-data-123456".utf8)
        try FileManager.default.createDirectory(
            at: libraryURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try SecureFileStore.shared.write(plaintext, to: libraryURL)
        try SecureFileStore.shared.copyFile(from: libraryURL, to: vaultURL)

        let libraryCiphertext = try Data(contentsOf: libraryURL)
        let vaultCiphertext = try Data(contentsOf: vaultURL)
        #expect(libraryCiphertext != plaintext)
        #expect(vaultCiphertext != plaintext)
        #expect(!libraryCiphertext.range(of: plaintext).isSome)
        #expect(!vaultCiphertext.range(of: plaintext).isSome)
        #expect(try SecureFileStore.shared.read(from: libraryURL) == plaintext)
        #expect(try SecureFileStore.shared.read(from: vaultURL) == plaintext)

        let storedLibraryKey = try KeychainStore.read(
            service: "com.romerodev.shield.secure-store",
            account: "master-key"
        )
        let libraryKey = try #require(storedLibraryKey)
        let storedVaultKey = try KeychainStore.read(
            service: "com.romerodev.shield.secure-store",
            account: "vault-master-key"
        )
        let vaultKey = try #require(storedVaultKey)
        #expect(libraryKey.count == 32)
        #expect(vaultKey.count == 32)
        #expect(libraryKey != vaultKey)

        SecureFileStore.shared.removeFile(at: libraryURL)
        SecureFileStore.shared.removeFile(at: vaultURL)
        #expect(!FileManager.default.fileExists(atPath: libraryURL.path))
        #expect(!FileManager.default.fileExists(atPath: vaultURL.path))
    }

    @Test("PIN credentials are salted, verified and cleared")
    func pinLifecycle() throws {
        PINManager.clear()
        defer { PINManager.clear() }

        let userPersonalPIN = "928371"
        PINManager.save(pin: userPersonalPIN)
        #expect(PINManager.hasPIN)
        #expect(PINManager.verify(pin: userPersonalPIN))
        #expect(!PINManager.verify(pin: "000000"))
        #expect(!PINManager.verify(pin: "123456"))

        let storedCredential = try KeychainStore.read(
            service: "com.romerodev.shield.vault",
            account: "vault-pin"
        )
        let stored = try #require(storedCredential)
        #expect(stored != Data(userPersonalPIN.utf8))
        #expect(stored != Data(SHA256.hash(data: Data(userPersonalPIN.utf8))))

        PINManager.clear()
        #expect(!PINManager.hasPIN)
    }

    @Test("Fresh installation sanitizes orphaned dev keychain credentials")
    @MainActor
    func freshInstallPurgesOrphanedKeychainData() {
        let suiteName = "test-session-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        // Simulate stale dev PIN left in Keychain prior to fresh install
        PINManager.save(pin: "999888")
        #expect(PINManager.hasPIN)

        // Fresh install: shield.installed is false, shield.onboarded is false
        _ = AppSessionCoordinator(userDefaults: defaults)

        #expect(!PINManager.hasPIN)
        #expect(defaults.bool(forKey: "shield.installed"))
        #expect(!defaults.bool(forKey: "shield.onboarded"))
    }

    @Test("Successful unlock clears pending background timestamp and prevents re-locking on active phase")
    @MainActor
    func successfulUnlockClearsBackgroundTimestamp() {
        let defaults = UserDefaults(suiteName: "test.unlock.\(UUID().uuidString)")!
        defaults.set(true, forKey: "shield.onboarded")
        defaults.set(1, forKey: "shield.autoLock")
        PINManager.save(pin: "123456")

        let coordinator = AppSessionCoordinator(userDefaults: defaults)
        #expect(!coordinator.isAuthenticated)

        coordinator.completeSuccessfulUnlock()
        #expect(coordinator.isAuthenticated)
        #expect(defaults.object(forKey: "shield.autoLock.backgroundTimestamp") == nil)

        coordinator.handleScenePhaseChange(.active)
        #expect(coordinator.isAuthenticated)

        PINManager.clear()
    }

    @Test("Feedback mail URL preserves recipient and safely encodes localized content")
    func feedbackURLIsValid() throws {
        let url = try #require(SettingsSupportConfiguration.feedbackURL(
            recipient: "support@romerodevstudio.com",
            subject: "Comentarios sobre Shield & privacidad",
            body: "Describe aquí qué ocurrió.\nGracias."
        ))
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))

        #expect(components.scheme == "mailto")
        #expect(components.path == "support@romerodevstudio.com")
        #expect(components.queryItems?.first(where: { $0.name == "subject" })?.value == "Comentarios sobre Shield & privacidad")
        #expect(components.queryItems?.first(where: { $0.name == "body" })?.value == "Describe aquí qué ocurrió.\nGracias.")
    }

    @Test("Support and privacy contacts use the studio email without personal addresses")
    func studioSupportEmailHasNoPersonalAddress() {
        #expect(SettingsSupportConfiguration.email == "support@romerodevstudio.com")
        for language in [AppLanguage.es, .en] {
            let body = LanguageManager.shared.t("settings_privacy_controller_body", table: "SettingsInfo", language: language)
            #expect(body.contains("support@romerodevstudio.com"))
            #expect(!body.localizedCaseInsensitiveContains("@gmail.com"))
        }
    }

    @Test("Review policy keeps Free and Premium gates independent")
    func reviewPolicyCoversBothTiers() {
        let configuration = ReviewFeedbackConfiguration.maskID
        #expect(configuration.freeMinimumResults >= 3)
        #expect(configuration.freeMinimumSessions >= 3)
        #expect(configuration.freeMinimumActiveDays >= 2)
        #expect(configuration.premiumMinimumResults >= 1)
        #expect(configuration.minimumHoursAfterPurchase >= 24)
        #expect(configuration.reviewCooldown >= 120 * 24 * 60 * 60)
    }

    @Test("Only the exact verified CloudKit record names receive production Premium")
    @MainActor
    func permanentCloudKitPremiumAllowlistIsExactAndProductionOnly() {
        #expect(PremiumAccessResolver.grantsPermanentCloudKitAccess(
            verifiedUserRecordName: "_ac0fee5ea87e7f0ef40eb34f24ac8d11",
            isProductionBuild: true
        ))
        #expect(PremiumAccessResolver.grantsPermanentCloudKitAccess(
            verifiedUserRecordName: "_55d90a302b843b29baf181bb21263103",
            isProductionBuild: true
        ))
        #expect(PremiumAccessResolver.grantsPermanentCloudKitAccess(
            verifiedUserRecordName: "_fc3fec928c13827cdf6416d897523514",
            isProductionBuild: true
        ))
        #expect(!PremiumAccessResolver.grantsPermanentCloudKitAccess(
            verifiedUserRecordName: "_ac0fee5ea87e7f0ef40eb34f24ac8d10",
            isProductionBuild: true
        ))
        #expect(!PremiumAccessResolver.grantsPermanentCloudKitAccess(
            verifiedUserRecordName: nil,
            isProductionBuild: true
        ))
        #expect(!PremiumAccessResolver.grantsPermanentCloudKitAccess(
            verifiedUserRecordName: "_ac0fee5ea87e7f0ef40eb34f24ac8d11",
            isProductionBuild: false
        ))
    }

    @Test("Cached CloudKit record name helper writes and reads accurately")
    @MainActor
    func cachedCloudKitRecordNamePersistence() {
        let testID = "_fc3fec928c13827cdf6416d897523514"
        PremiumManager.writeCachedCloudKitRecordName(testID)
        #expect(PremiumManager.readCachedCloudKitRecordName() == testID)
    }

    @Test("An active real StoreKit or RevenueCat entitlement remains authoritative")
    @MainActor
    func realPurchaseAccessIsIndependentOfCloudKitIdentity() {
        #expect(PremiumAccessResolver.hasPremiumAccess(
            storeEntitlementIsActive: true,
            verifiedCloudKitUserRecordName: nil,
            isProductionBuild: false
        ))
        #expect(!PremiumAccessResolver.hasPremiumAccess(
            storeEntitlementIsActive: false,
            verifiedCloudKitUserRecordName: nil,
            isProductionBuild: true
        ))
    }

    @Test("Firebase Analytics consent is off until explicitly granted")
    func analyticsConsentDefaultsOffAndPersists() {
        let defaults = UserDefaults.standard
        let previous = defaults.object(forKey: FirebaseIntegration.analyticsConsentKey)
        defer {
            if let previous {
                defaults.set(previous, forKey: FirebaseIntegration.analyticsConsentKey)
            } else {
                defaults.removeObject(forKey: FirebaseIntegration.analyticsConsentKey)
            }
            FirebaseIntegration.setAnalyticsConsent(previous as? Bool ?? false)
        }

        defaults.removeObject(forKey: FirebaseIntegration.analyticsConsentKey)
        #expect(!FirebaseIntegration.analyticsConsent)

        FirebaseIntegration.setAnalyticsConsent(true)
        #expect(FirebaseIntegration.analyticsConsent)

        FirebaseIntegration.setAnalyticsConsent(false)
        #expect(!FirebaseIntegration.analyticsConsent)
    }

    @Test("Vaulted documents are not saved to unencrypted public thumbnail disk")
    func vaultedThumbnailRemainsEncrypted() async throws {
        let manager = ThumbnailManager.shared
        let testFileName = "vault_test_\(UUID().uuidString).jpg"
        let thumb = await manager.thumbnail(for: testFileName, isVaulted: true, maxPixelSize: 100)
        #expect(thumb == nil)
    }
}

private extension Optional {
    var isSome: Bool { self != nil }
}
