import CloudKit
import Foundation

enum CloudKitContainerFactory {
    static func make(identifier: String) -> CKContainer? {
        #if targetEnvironment(simulator)
        // Local simulator builds do not receive the app's iCloud entitlements.
        // CKContainer(identifier:) traps when CloudKit cannot find the requested
        // container in the process entitlements, so keep CloudKit unavailable
        // in simulator runs instead of crashing the app.
        return nil
        #else
        return CKContainer(identifier: identifier)
        #endif
    }
}

struct CloudAssetPayload: Codable {
    enum Kind: String, Codable {
        case image
        case source
    }

    let kind: Kind
    let fileName: String
    let data: Data
}

private struct CloudDocumentPackage: Codable {
    let document: DocumentItem
    let assets: [CloudAssetPayload]
}

/// Why a document must not be in iCloud. Each reason is kept as a record without a package, in
/// the record type and with the fields already deployed, so older versions simply skip it.
enum CloudRemovalReason: String, Codable, CaseIterable {
    case deleted
    case movedToVault

    func recordName(for id: String) -> String { "shield-doc-v2-\(rawValue)-\(id)" }
}

/// Decides what a sync does by comparing dates only, before anything is downloaded.
struct CloudSyncPlan: Equatable {
    var downloads: [String] = []
    var uploads: [String] = []
    var localDeletions: [String] = []
    var remoteDeletions: [String] = []
    var obsoleteMarkers: [String] = []

    struct Local {
        let id: String
        let modifiedAt: Date
        let isVaulted: Bool
    }

    /// CloudKit keeps milliseconds; `Date` is finer.
    private static let precision: TimeInterval = 0.01

    static func make(
        local: [Local], remote: [String: Date], deleted: [String: Date], vaulted: Set<String>
    ) -> CloudSyncPlan {
        var plan = CloudSyncPlan()
        let localByID = Dictionary(local.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        for id in Set(localByID.keys).union(remote.keys).sorted() {
            let mine = localByID[id]
            let theirs = remote[id]
            if mine?.isVaulted == true {
                if theirs != nil { plan.remoteDeletions.append(id) }
                continue
            }
            if let deletion = deleted[id] {
                let newest = max(mine?.modifiedAt ?? .distantPast, theirs ?? .distantPast)
                guard newest > deletion.addingTimeInterval(precision) else {
                    if mine != nil { plan.localDeletions.append(id) }
                    if theirs != nil { plan.remoteDeletions.append(id) }
                    continue
                }
                // Edited after being deleted elsewhere: the newer work wins.
                plan.obsoleteMarkers.append(id)
            }
            if vaulted.contains(id) {
                // Protected in another device's Vault: this copy stays here and is not uploaded.
                if theirs != nil { plan.remoteDeletions.append(id) }
                continue
            }
            switch (mine, theirs) {
            case (nil, _?): plan.downloads.append(id)
            case (_?, nil): plan.uploads.append(id)
            case let (mine?, theirs?):
                let difference = mine.modifiedAt.timeIntervalSince(theirs)
                if difference > precision { plan.uploads.append(id) }
                if difference < -precision { plan.downloads.append(id) }
            case (nil, nil): break
            }
        }
        return plan
    }
}

@MainActor
final class CloudSyncManager: ObservableObject {
    static let shared = CloudSyncManager()
    static let cloudKitContainerIdentifier = "iCloud.com.romerodev.shield"
    static let libraryZoneID = CKRecordZone.ID(
        zoneName: "MaskIDLibraryZone",
        ownerName: CKCurrentUserDefaultName
    )

    @Published private(set) var syncStatus: SyncStatus = .idle
    @Published private(set) var lastSyncDate: Date?
    @Published private(set) var isAvailable = false

    enum SyncStatus: Equatable {
        case idle
        case syncing
        case success
        case error(String)
    }

    private struct RemoteLibrary {
        var records: [String: CKRecord] = [:]
        var dates: [String: Date] = [:]
        var deleted: [String: Date] = [:]
        var vaulted: Set<String> = []
    }

    private let recordType = "ShieldDocumentV2"
    private let legacyRecordType = "ShieldDocument"
    private let pendingDeletionKey = "shield.icloud.pendingDeletionIDs"
    private let zoneReadyKey = "shield.icloud.libraryZoneReady.v1"
    private var isDisablingSync = false

    private var isSyncEnabled: Bool {
        UserDefaults.standard.bool(forKey: "shield.icloud.enabled")
    }

    private var ckContainer: CKContainer? {
        guard isSyncEnabled else { return nil }
        return CloudKitContainerFactory.make(identifier: Self.cloudKitContainerIdentifier)
    }

    private init() {
        if isSyncEnabled {
            Task { await checkAvailabilityAsync() }
        }
    }

    func checkAvailability() {
        Task { await checkAvailabilityAsync() }
    }

    private func checkAvailabilityAsync() async {
        guard let container = ckContainer else {
            isAvailable = false
            return
        }
        do {
            isAvailable = try await container.accountStatus() == .available
        } catch {
            isAvailable = false
        }
    }

    @discardableResult
    func setSyncEnabled(_ enabled: Bool) async -> Bool {
        if enabled {
            guard PremiumManager.shared.isPro else {
                syncStatus = .error(LanguageManager.shared.settings("settings_icloud_pro_only"))
                return false
            }
            UserDefaults.standard.set(true, forKey: "shield.icloud.enabled")
            await checkAvailabilityAsync()
            guard PremiumManager.shared.isPro else {
                UserDefaults.standard.set(false, forKey: "shield.icloud.enabled")
                syncStatus = .error(LanguageManager.shared.settings("settings_icloud_pro_only"))
                return false
            }
            if !isAvailable {
                UserDefaults.standard.set(false, forKey: "shield.icloud.enabled")
                syncStatus = .error(LanguageManager.shared.settings("settings_icloud_unavailable"))
                return false
            }
            return true
        }

        guard isSyncEnabled else { return true }
        isDisablingSync = true
        defer { isDisablingSync = false }
        // Stop new reconciliation before deleting records so an in-flight
        // upload can detect the opt-out when it returns from CloudKit.
        UserDefaults.standard.set(false, forKey: "shield.icloud.enabled")
        do {
            try await deleteAllRemoteDocuments()
            UserDefaults.standard.removeObject(forKey: "shield.icloud.lastSync")
            isAvailable = false
            lastSyncDate = nil
            syncStatus = .idle
            return true
        } catch {
            UserDefaults.standard.set(true, forKey: "shield.icloud.enabled")
            syncStatus = .error(Self.localizedSyncError(error))
            return false
        }
    }

    /// Enables iCloud Sync only if the initial synchronization succeeds; otherwise rolls back cleanly.
    @discardableResult
    func enableAndSync(appState: AppState) async -> Bool {
        guard await setSyncEnabled(true) else { return false }
        await syncNow(appState: appState)
        if case let .error(message) = syncStatus {
            UserDefaults.standard.set(false, forKey: "shield.icloud.enabled")
            syncStatus = .error(message)
            return false
        }
        return true
    }

    /// Reconciles complete, restorable packages for non-Vault documents in the
    /// user's private CloudKit database. Private CKAssets are encrypted by CloudKit.
    func syncNow(appState: AppState) async {
        guard Self.canSynchronize(userOptedIn: isSyncEnabled, hasProAccess: PremiumManager.shared.isPro) else {
            return
        }
        await checkAvailabilityAsync()
        guard Self.canSynchronize(userOptedIn: isSyncEnabled, hasProAccess: PremiumManager.shared.isPro) else {
            syncStatus = .idle
            return
        }
        guard isAvailable, let container = ckContainer else {
            syncStatus = .error(LanguageManager.shared.settings("settings_icloud_unavailable"))
            return
        }
        // Coming back to the app twice must not start two reconciliations, and a library that
        // could not be read must not be mistaken for an empty one.
        guard syncStatus != .syncing, appState.libraryIssue == nil else { return }

        syncStatus = .syncing
        do {
            let database = container.privateCloudDatabase
            let localIDs = appState.documents.map(\.id)
            try await ensureLibraryZone(in: database)
            try await deletePendingRecords(in: database)
            guard Self.canSynchronize(userOptedIn: isSyncEnabled, hasProAccess: PremiumManager.shared.isPro) else {
                syncStatus = .idle
                return
            }
            // ShieldDocument was the metadata-only schema used by older releases.
            // Current clients never read it, and its title/category fields can
            // disclose information about documents that have since entered Vault.
            try await deleteLegacyRemoteDocuments(in: database, localDocumentIDs: localIDs)
            guard Self.canSynchronize(userOptedIn: isSyncEnabled, hasProAccess: PremiumManager.shared.isPro) else {
                syncStatus = .idle
                return
            }
            let remote = try await fetchRemoteLibrary(in: database, localDocumentIDs: localIDs)
            let plan = CloudSyncPlan.make(
                local: appState.documents.map {
                    .init(id: $0.id, modifiedAt: $0.modifiedAt, isVaulted: $0.isVaulted)
                },
                remote: remote.dates, deleted: remote.deleted, vaulted: remote.vaulted
            )

            for id in plan.remoteDeletions {
                if appState.vaultDocuments.contains(where: { $0.id == id }) {
                    // Leaves a marker so other devices stop uploading it. Handled below.
                    queueRemoteDeletion(id: id, reason: .movedToVault)
                } else {
                    try await deleteRemoteRecords(id: id, from: database)
                }
            }
            for id in plan.localDeletions {
                // An open document is left for the next sync instead of vanishing while in use.
                guard appState.activeEditorDocumentID != id,
                      let document = appState.documents.first(where: { $0.id == id }) else { continue }
                appState.deleteDocument(document, propagatesToCloud: false)
            }
            for id in plan.obsoleteMarkers {
                try await deleteMarkers(id: id, from: database)
            }

            // Pull remote creations and newer edits first so a new device never
            // erases an existing cloud library merely because its local library is empty.
            for id in plan.downloads {
                guard Self.canSynchronize(userOptedIn: isSyncEnabled, hasProAccess: PremiumManager.shared.isPro) else {
                    syncStatus = .idle
                    return
                }
                guard appState.activeEditorDocumentID != id, let recordID = remote.records[id]?.recordID,
                      let package = try await downloadPackage(recordID, from: database) else { continue }
                guard Self.isEligibleForCloudSync(package.document) else {
                    // Remove legacy Vault packages instead of restoring or retaining them.
                    try await deleteRemoteRecords(id: id, from: database)
                    continue
                }
                try appState.restoreCloudDocument(package.document, assets: package.assets)
            }

            for id in plan.uploads {
                guard Self.canSynchronize(userOptedIn: isSyncEnabled, hasProAccess: PremiumManager.shared.isPro) else {
                    syncStatus = .idle
                    return
                }
                guard let document = appState.documents.first(where: { $0.id == id }),
                      Self.isEligibleForCloudSync(document)
                else { continue }
                try await upload(document, existingRecord: remote.records[id], to: database)

                // Vault moves and deletions can happen while CloudKit is saving. Remove a
                // just-uploaded package if its local record stopped being eligible meanwhile.
                guard isSyncEnabled,
                      let latest = appState.documents.first(where: { $0.id == id }),
                      Self.isEligibleForCloudSync(latest)
                else {
                    try await deleteRemoteRecords(id: id, from: database)
                    continue
                }
            }

            // A Vault move can enqueue deletion while the reconciliation above
            // is suspended on CloudKit requests.
            try await deletePendingRecords(in: database)
            markSuccess()
        } catch {
            syncStatus = .error(
                Self.isMissingSchemaError(error)
                    ? LanguageManager.shared.settings("settings_icloud_error_setup")
                    : Self.localizedSyncError(error)
            )
        }
    }

    static func isEligibleForCloudSync(_ document: DocumentItem) -> Bool {
        !document.isVaulted
    }

    static func canSynchronize(userOptedIn: Bool, hasProAccess: Bool) -> Bool {
        userOptedIn && hasProAccess
    }

    static func isIdempotentDeletionError(_ error: Error) -> Bool {
        guard let cloudError = error as? CKError else { return false }
        if cloudError.code == .unknownItem { return true }
        guard cloudError.code == .partialFailure,
              let itemErrors = cloudError.userInfo[CKPartialErrorsByItemIDKey] as? [AnyHashable: Any],
              !itemErrors.isEmpty
        else { return false }
        return itemErrors.values.allSatisfy { ($0 as? CKError)?.code == .unknownItem }
    }

    func syncOnForeground(appState: AppState) {
        guard Self.canSynchronize(userOptedIn: isSyncEnabled, hasProAccess: PremiumManager.shared.isPro) else {
            if !pendingRemovals.isEmpty {
                Task { await retryPendingRemoteDeletions() }
            }
            return
        }
        Task { await syncNow(appState: appState) }
    }

    func scheduleRemoteDeletion(id: String, reason: CloudRemovalReason = .deleted) {
        guard isSyncEnabled || isDisablingSync else { return }
        queueRemoteDeletion(id: id, reason: reason)
        Task { await retryPendingRemoteDeletions() }
    }

    /// A document that left the Vault may live in iCloud again.
    func allowSync(id: String) {
        removePendingDeletion(id)
        guard isSyncEnabled else { return }
        Task {
            guard let database = await privateCloudDatabaseForRemoval() else { return }
            do {
                try await deleteMarkers(id: id, from: database)
            } catch {
                syncStatus = .error(Self.localizedSyncError(error))
            }
        }
    }

    private func deleteMarkers(id: String, from database: CKDatabase) async throws {
        let zones = [Self.libraryZoneID, CKRecordZone.default().zoneID]
        for reason in CloudRemovalReason.allCases {
            for zoneID in zones {
                do {
                    try await database.deleteRecord(
                        withID: .init(recordName: reason.recordName(for: id), zoneID: zoneID)
                    )
                } catch where Self.isRecordOrZoneMissingError(error) {
                    continue
                }
            }
        }
    }

    private func saveMarker(id: String, _ removal: PendingRemoval, in database: CKDatabase) async throws {
        try await ensureLibraryZone(in: database)
        let marker = CKRecord(
            recordType: recordType,
            recordID: .init(recordName: removal.reason.recordName(for: id), zoneID: Self.libraryZoneID)
        )
        marker["docID"] = id as CKRecordValue
        marker["modifiedAt"] = removal.date as CKRecordValue
        let result = try await database.modifyRecords(
            saving: [marker], deleting: [], savePolicy: .allKeys)
        for case .failure(let error) in result.saveResults.values { throw error }
    }

    private func deletePendingRecords(in database: CKDatabase) async throws {
        for (id, removal) in pendingRemovals.sorted(by: { $0.key < $1.key }) {
            // Written before the deletion, so an interruption never leaves it unremembered.
            if isSyncEnabled { try await saveMarker(id: id, removal, in: database) }
            try await deleteRemoteRecords(id: id, from: database)
            removePendingDeletion(id)
        }
    }

    private func retryPendingRemoteDeletions() async {
        guard !pendingRemovals.isEmpty,
              let database = await privateCloudDatabaseForRemoval()
        else { return }
        do {
            try await deletePendingRecords(in: database)
        } catch {
            syncStatus = .error(Self.localizedSyncError(error))
        }
    }

    private func privateCloudDatabaseForRemoval() async -> CKDatabase? {
        guard let container = CloudKitContainerFactory.make(identifier: Self.cloudKitContainerIdentifier) else {
            return nil
        }
        do {
            guard try await container.accountStatus() == .available else { return nil }
            return container.privateCloudDatabase
        } catch {
            return nil
        }
    }

    private func deleteRemoteRecords(id: String, from database: CKDatabase) async throws {
        let zones = [Self.libraryZoneID, CKRecordZone.default().zoneID]
        for type in [recordType, legacyRecordType] {
            for zoneID in zones {
                let recordID = CKRecord.ID(recordName: recordName(for: id, type: type), zoneID: zoneID)
                do {
                    try await database.deleteRecord(withID: recordID)
                } catch where Self.isRecordOrZoneMissingError(error) {
                    continue
                }
            }
        }
    }

    struct PendingRemoval: Codable, Equatable {
        let reason: CloudRemovalReason
        let date: Date
    }

    private var pendingRemovals: [String: PendingRemoval] {
        get {
            let defaults = UserDefaults.standard
            if let data = defaults.data(forKey: pendingDeletionKey) {
                return (try? JSONDecoder().decode([String: PendingRemoval].self, from: data)) ?? [:]
            }
            // Versions up to 1.1.9 kept a plain list of identifiers.
            let ids = defaults.stringArray(forKey: pendingDeletionKey) ?? []
            return Dictionary(
                ids.map { ($0, PendingRemoval(reason: .deleted, date: Date())) },
                uniquingKeysWith: { first, _ in first })
        }
        set { UserDefaults.standard.set(try? JSONEncoder().encode(newValue), forKey: pendingDeletionKey) }
    }

    private func removePendingDeletion(_ id: String) {
        pendingRemovals[id] = nil
    }

    private func queueRemoteDeletion(id: String, reason: CloudRemovalReason) {
        pendingRemovals[id] = PendingRemoval(reason: reason, date: Date())
    }

    private func upload(
        _ document: DocumentItem,
        existingRecord: CKRecord?,
        to database: CKDatabase
    ) async throws {
        let package = try makePackage(for: document)
        let data = try PropertyListEncoder().encode(package)
        let temporaryURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("shield-cloud-\(UUID().uuidString).package")
        try data.write(to: temporaryURL, options: [.atomic, .completeFileProtection])
        defer { try? FileManager.default.removeItem(at: temporaryURL) }

        let targetRecordID = CKRecord.ID(
            recordName: recordName(for: document.id, type: recordType),
            zoneID: Self.libraryZoneID
        )
        let record: CKRecord
        if let existingRecord, existingRecord.recordID.zoneID == Self.libraryZoneID {
            record = existingRecord
        } else {
            record = CKRecord(recordType: recordType, recordID: targetRecordID)
        }
        record["docID"] = document.id as CKRecordValue
        record["modifiedAt"] = document.modifiedAt as CKRecordValue
        record["package"] = CKAsset(fileURL: temporaryURL)

        do {
            _ = try await database.save(record)
        } catch let error as CKError where error.code == .zoneNotFound || error.code == .userDeletedZone {
            UserDefaults.standard.set(false, forKey: zoneReadyKey)
            try await ensureLibraryZone(in: database, force: true)
            let freshRecord = CKRecord(recordType: recordType, recordID: targetRecordID)
            freshRecord["docID"] = document.id as CKRecordValue
            freshRecord["modifiedAt"] = document.modifiedAt as CKRecordValue
            freshRecord["package"] = CKAsset(fileURL: temporaryURL)
            _ = try await database.save(freshRecord)
        }

        if let existingRecord, existingRecord.recordID.zoneID == CKRecordZone.default().zoneID {
            _ = try? await database.deleteRecord(withID: existingRecord.recordID)
        }
    }

    private func ensureLibraryZone(in database: CKDatabase, force: Bool = false) async throws {
        if !force && UserDefaults.standard.bool(forKey: zoneReadyKey) {
            return
        }
        let result = try await database.modifyRecordZones(
            saving: [CKRecordZone(zoneID: Self.libraryZoneID)],
            deleting: []
        )
        if case .failure(let error)? = result.saveResults[Self.libraryZoneID] {
            throw error
        }
        UserDefaults.standard.set(true, forKey: zoneReadyKey)
    }

    /// Reads all record headers in `MaskIDLibraryZone` without relying on `CKQuery` indexes.
    private func fetchZoneRecords(in database: CKDatabase) async throws -> [CKRecord] {
        let lock = NSLock()
        var collected: [CKRecord] = []
        var changeToken: CKServerChangeToken? = nil
        var moreComing = true

        while moreComing {
            var zoneFailure: Error?
            var nextToken: CKServerChangeToken? = nil
            var pageMoreComing = false

            let configuration = CKFetchRecordZoneChangesOperation.ZoneConfiguration(
                previousServerChangeToken: changeToken,
                resultsLimit: nil,
                desiredKeys: ["docID", "modifiedAt"]
            )
            let operation = CKFetchRecordZoneChangesOperation(
                recordZoneIDs: [Self.libraryZoneID],
                configurationsByRecordZoneID: [Self.libraryZoneID: configuration]
            )
            operation.recordWasChangedBlock = { _, result in
                if case .success(let record) = result {
                    lock.lock()
                    collected.append(record)
                    lock.unlock()
                }
            }
            operation.recordZoneFetchResultBlock = { _, result in
                lock.lock()
                switch result {
                case let .success((token, _, more)):
                    nextToken = token
                    pageMoreComing = more
                case let .failure(error):
                    zoneFailure = error
                }
                lock.unlock()
            }

            do {
                try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                    operation.fetchRecordZoneChangesResultBlock = { result in
                        continuation.resume(with: result)
                    }
                    database.add(operation)
                }
                if let zoneFailure { throw zoneFailure }
                changeToken = nextToken
                moreComing = pageMoreComing && nextToken != nil
            } catch let error as CKError where error.code == .zoneNotFound || error.code == .userDeletedZone {
                UserDefaults.standard.set(false, forKey: zoneReadyKey)
                try await ensureLibraryZone(in: database, force: true)
                return []
            } catch where Self.isZoneMissingInsidePartialFailure(error) {
                UserDefaults.standard.set(false, forKey: zoneReadyKey)
                try await ensureLibraryZone(in: database, force: true)
                return []
            }
        }
        return collected
    }

    private func makePackage(for document: DocumentItem) throws -> CloudDocumentPackage {
        var assets: [CloudAssetPayload] = []
        for fileName in document.allImageFileNames.sorted() {
            let url = AppState.resolveImageURL(fileName: fileName, isVaulted: document.isVaulted)
            let data = try SecureFileStore.shared.read(from: url)
            assets.append(CloudAssetPayload(kind: .image, fileName: fileName, data: data))
        }
        if let fileName = document.sourceFileName {
            let url = AppState.resolveSourceURL(fileName: fileName, isVaulted: document.isVaulted)
            let data = try SecureFileStore.shared.read(from: url)
            assets.append(CloudAssetPayload(kind: .source, fileName: fileName, data: data))
        }
        return CloudDocumentPackage(document: document, assets: assets)
    }

    private func absorb(_ record: CKRecord, into library: inout RemoteLibrary) {
        guard let id = record["docID"] as? String,
              let date = record["modifiedAt"] as? Date
        else { return }
        switch record.recordID.recordName {
        case CloudRemovalReason.deleted.recordName(for: id):
            if let existing = library.deleted[id], existing >= date { return }
            library.deleted[id] = date
        case CloudRemovalReason.movedToVault.recordName(for: id):
            library.vaulted.insert(id)
        default:
            if let existingDate = library.dates[id],
               existingDate > date,
               library.records[id]?.recordID.zoneID == Self.libraryZoneID
            {
                return
            }
            if library.records[id]?.recordID.zoneID == Self.libraryZoneID,
               record.recordID.zoneID != Self.libraryZoneID,
               let existingDate = library.dates[id],
               existingDate >= date
            {
                return
            }
            library.records[id] = record
            library.dates[id] = date
        }
    }

    /// Identifiers and dates of everything in iCloud, without downloading any document.
    private func fetchRemoteLibrary(
        in database: CKDatabase,
        localDocumentIDs: [String]
    ) async throws -> RemoteLibrary {
        var library = RemoteLibrary()

        // 1. Custom zone change fetch (never needs CKQuery index on recordName in Production).
        try await ensureLibraryZone(in: database)
        let zoneRecords = try await fetchZoneRecords(in: database)
        for record in zoneRecords {
            absorb(record, into: &library)
        }

        // 2. Deterministic direct lookup in the default zone for migrating older records.
        let defaultZoneID = CKRecordZone.default().zoneID
        var lookupIDs: [CKRecord.ID] = []
        for id in localDocumentIDs where library.records[id] == nil && library.deleted[id] == nil && !library.vaulted.contains(id) {
            lookupIDs.append(CKRecord.ID(recordName: recordName(for: id, type: recordType), zoneID: defaultZoneID))
            for reason in CloudRemovalReason.allCases {
                lookupIDs.append(CKRecord.ID(recordName: reason.recordName(for: id), zoneID: defaultZoneID))
            }
        }
        let batchSize = 100
        for start in stride(from: 0, to: lookupIDs.count, by: batchSize) {
            let chunk = Array(lookupIDs[start..<min(start + batchSize, lookupIDs.count)])
            do {
                let results = try await database.records(for: chunk, desiredKeys: ["docID", "modifiedAt"])
                for (_, result) in results {
                    if case .success(let record) = result {
                        absorb(record, into: &library)
                    }
                }
            } catch where Self.isRecordOrZoneMissingError(error) {
                continue
            }
        }

        // 3. Best-effort default-zone query for discovering unknown legacy records when indexed.
        let query = CKQuery(recordType: recordType, predicate: NSPredicate(value: true))
        let keys = ["docID", "modifiedAt"]
        do {
            var page = try await database.records(matching: query, desiredKeys: keys, resultsLimit: 100)
            while true {
                for (_, recordResult) in page.matchResults {
                    if case .success(let record) = recordResult {
                        absorb(record, into: &library)
                    }
                }
                guard let cursor = page.queryCursor else { break }
                page = try await database.records(
                    continuingMatchFrom: cursor, desiredKeys: keys, resultsLimit: 100)
            }
        } catch where Self.isNonQueryableOrMissingSchemaError(error) {
            // Production default zone without a QUERYABLE recordName index rejects TRUEPREDICATE.
        }
        return library
    }

    private func downloadPackage(
        _ recordID: CKRecord.ID, from database: CKDatabase
    ) async throws -> CloudDocumentPackage? {
        guard let url = (try await database.record(for: recordID)["package"] as? CKAsset)?.fileURL
        else { return nil }
        return try PropertyListDecoder().decode(CloudDocumentPackage.self, from: Data(contentsOf: url))
    }

    private func deleteAllRemoteDocuments() async throws {
        guard let container = CloudKitContainerFactory.make(identifier: Self.cloudKitContainerIdentifier) else {
            throw CKError(.notAuthenticated)
        }
        guard try await container.accountStatus() == .available else {
            throw CKError(.notAuthenticated)
        }
        let database = container.privateCloudDatabase
        _ = try? await database.modifyRecordZones(saving: [], deleting: [Self.libraryZoneID])
        UserDefaults.standard.set(false, forKey: zoneReadyKey)

        var recordIDs: [CKRecord.ID] = []
        for type in [recordType, legacyRecordType] {
            recordIDs += try await fetchRecordIDs(for: type, in: database)
        }
        try await deleteRecords(recordIDs, from: database, qualityOfService: .userInitiated)
    }

    private func deleteLegacyRemoteDocuments(in database: CKDatabase, localDocumentIDs: [String]) async throws {
        let defaultZoneID = CKRecordZone.default().zoneID
        var legacyIDs = localDocumentIDs.map {
            CKRecord.ID(recordName: recordName(for: $0, type: legacyRecordType), zoneID: defaultZoneID)
        }
        legacyIDs += try await fetchRecordIDs(for: legacyRecordType, in: database)
        let uniqueIDs = Array(Set(legacyIDs))
        guard !uniqueIDs.isEmpty else { return }
        try await deleteRecords(uniqueIDs, from: database, qualityOfService: .utility)
    }

    private func deleteRecords(
        _ recordIDs: [CKRecord.ID],
        from database: CKDatabase,
        qualityOfService: QualityOfService
    ) async throws {
        // CloudKit modify operations have a bounded record count. Chunking also
        // keeps the opt-out cleanup reliable for libraries with many documents.
        let batchSize = 100
        for start in stride(from: 0, to: recordIDs.count, by: batchSize) {
            let end = min(start + batchSize, recordIDs.count)
            let operation = CKModifyRecordsOperation(
                recordsToSave: nil,
                recordIDsToDelete: Array(recordIDs[start..<end])
            )
            operation.isAtomic = false
            operation.qualityOfService = qualityOfService
            do {
                try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                    operation.modifyRecordsResultBlock = { continuation.resume(with: $0) }
                    database.add(operation)
                }
            } catch where Self.isIdempotentDeletionError(error) || Self.isRecordOrZoneMissingError(error) {
                // Another device or an opt-out request may have deleted a
                // queried record first. Keep the cleanup safe to retry.
                continue
            }
        }
    }

    private func fetchRecordIDs(for type: String, in database: CKDatabase) async throws -> [CKRecord.ID] {
        let query = CKQuery(recordType: type, predicate: NSPredicate(value: true))
        do {
            var page = try await database.records(matching: query, desiredKeys: [], resultsLimit: 500)
            var ids: [CKRecord.ID] = []
            while true {
                // The record ID is enough for deletion; an individual record
                // fetch failure must not leave its metadata behind remotely.
                ids += page.matchResults.map { id, _ in id }
                guard let cursor = page.queryCursor else { break }
                page = try await database.records(
                    continuingMatchFrom: cursor,
                    desiredKeys: [],
                    resultsLimit: 500
                )
            }
            return ids
        } catch where Self.isNonQueryableOrMissingSchemaError(error) {
            return []
        }
    }

    private func recordName(for id: String, type: String) -> String {
        type == legacyRecordType ? "shield-doc-\(id)" : "shield-doc-v2-\(id)"
    }

    private func markSuccess() {
        syncStatus = .success
        lastSyncDate = Date()
        UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "shield.icloud.lastSync")
    }

    static func isMissingRecordTypeError(_ error: Error) -> Bool {
        isMissingSchemaError(error)
    }

    static func isNonQueryableOrMissingSchemaError(_ error: Error) -> Bool {
        guard let cloudError = error as? CKError else { return false }
        return [.unknownItem, .invalidArguments, .serverRejectedRequest].contains(cloudError.code)
    }

    private static func isRecordOrZoneMissingError(_ error: Error) -> Bool {
        guard let cloudError = error as? CKError else { return false }
        return [.unknownItem, .zoneNotFound, .userDeletedZone].contains(cloudError.code)
            || isZoneMissingInsidePartialFailure(error)
    }

    private static func isZoneMissingInsidePartialFailure(_ error: Error) -> Bool {
        guard let cloudError = error as? CKError,
              cloudError.code == .partialFailure,
              let itemErrors = cloudError.userInfo[CKPartialErrorsByItemIDKey] as? [AnyHashable: Any],
              !itemErrors.isEmpty
        else { return false }
        return itemErrors.values.allSatisfy {
            guard let ck = $0 as? CKError else { return false }
            return [.unknownItem, .zoneNotFound, .userDeletedZone].contains(ck.code)
        }
    }

    private static func isMissingSchemaError(_ error: Error) -> Bool {
        guard let cloudError = error as? CKError else { return false }
        return cloudError.code == .unknownItem
    }

    private static func localizedSyncError(_ error: Error) -> String {
        guard let cloudError = error as? CKError else {
            return LanguageManager.shared.settings("settings_icloud_error_retry")
        }
        switch cloudError.code {
        case .networkFailure, .networkUnavailable, .serviceUnavailable,
             .requestRateLimited, .zoneBusy:
            return LanguageManager.shared.settings("settings_icloud_error_retry")
        case .notAuthenticated:
            return LanguageManager.shared.settings("settings_icloud_unavailable")
        case .quotaExceeded:
            return LanguageManager.shared.settings("settings_icloud_error_quota")
        default:
            return LanguageManager.shared.settings("settings_icloud_error_retry")
        }
    }

    var lastSyncFormatted: String? {
        let date = lastSyncDate ?? {
            let timestamp = UserDefaults.standard.double(forKey: "shield.icloud.lastSync")
            return timestamp > 0 ? Date(timeIntervalSince1970: timestamp) : nil
        }()
        return date?.formatted(
            Date.FormatStyle(date: .abbreviated, time: .shortened)
                .locale(Locale(identifier: LanguageManager.shared.current.rawValue))
        )
    }
}
