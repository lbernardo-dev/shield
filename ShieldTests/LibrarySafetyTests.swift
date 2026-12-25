import Foundation
import Testing

@testable import Shield

@Suite("Library safety", .serialized)
@MainActor
struct LibrarySafetyTests {
  private func temporaryFolder() throws -> URL {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
  }

  private func document(_ id: String) -> DocumentItem {
    DocumentItem(id: id, kind: .dniESP, title: id)
  }

  @Test("A damaged library is reported, not treated as empty")
  func damagedLibrary() throws {
    let url = try temporaryFolder().appendingPathComponent("documents.json")
    #expect(AppState.readSnapshot(at: url).issue == nil)
    #expect(AppState.readSnapshot(at: url).documents == nil)

    let damaged = Data("SHLD1 not a library".utf8)
    try damaged.write(to: url)
    let result = AppState.readSnapshot(at: url)
    #expect(result.documents == nil)
    #expect(result.issue?.kind == .unreadable)
    #expect(try Data(contentsOf: url) == damaged)
  }

  @Test("Recovery keeps the damaged file and every readable document")
  func partialRecovery() throws {
    let folder = try temporaryFolder()
    let url = folder.appendingPathComponent("documents.json")
    var entries = try #require(
      JSONSerialization.jsonObject(
        with: JSONEncoder().encode([document("a"), document("b")])) as? [[String: Any]])
    entries.insert(["id": 7], at: 1)
    let original = try JSONSerialization.data(withJSONObject: entries)
    try SecureFileStore.shared.write(original, to: url)

    #expect(AppState.readSnapshot(at: url).issue?.recoverableCount == 2)
    #expect(try AppState.recoverSnapshot(at: url).map(\.id) == ["a", "b"])
    #expect(AppState.readSnapshot(at: url).documents?.map(\.id) == ["a", "b"])

    let backup = try #require(
      FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
        .first { $0.lastPathComponent.hasPrefix("documents-damaged-") })
    #expect(try SecureFileStore.shared.read(from: backup) == original)
  }

  @Test("Files that cannot be deleted are reported and retried")
  func pendingRemovals() throws {
    let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
    let removals = PendingFileRemovals(defaults: defaults)
    let folder = try temporaryFolder()
    let file = folder.appendingPathComponent("a.jpg")
    try Data([1]).write(to: file)
    try FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: folder.path)
    #expect(!removals.remove([file, folder.appendingPathComponent("missing.jpg")]))

    try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: folder.path)
    removals.retry()
    #expect(!FileManager.default.fileExists(atPath: file.path))
  }

  @Test("Pictures stored before encryption are encrypted in place")
  func encryptsOldFiles() throws {
    let url = try temporaryFolder().appendingPathComponent("old.jpg")
    try Data("picture".utf8).write(to: url)
    SecureFileStore.shared.encryptInPlaceIfNeeded(url)
    #expect(SecureFileStore.shared.isEncryptedFile(at: url))
    #expect(try SecureFileStore.shared.read(from: url) == Data("picture".utf8))
  }

  @Test("A rejected face leads to the PIN or the device passcode, never to a new PIN")
  func authenticationRoutes() {
    typealias A = OwnerAuthenticator
    #expect(A.route(hasPIN: true, canUseBiometrics: true, canUseDevicePasscode: true) == .biometricsThenPIN)
    #expect(A.route(hasPIN: true, canUseBiometrics: false, canUseDevicePasscode: true) == .pin)
    #expect(A.route(hasPIN: false, canUseBiometrics: true, canUseDevicePasscode: true) == .deviceOwner)
    #expect(A.route(hasPIN: false, canUseBiometrics: false, canUseDevicePasscode: true) == .deviceOwner)
    #expect(A.route(hasPIN: false, canUseBiometrics: false, canUseDevicePasscode: false) == .nothingConfigured)
  }
}

@Suite("iCloud plan")
struct CloudSyncPlanTests {
  private let now = Date(timeIntervalSince1970: 1_800_000_000)

  private func plan(
    local: [(String, TimeInterval, Bool)] = [], remote: [String: TimeInterval] = [:],
    deleted: [String: TimeInterval] = [:], vaulted: Set<String> = []
  ) -> CloudSyncPlan {
    .make(
      local: local.map {
        .init(id: $0.0, modifiedAt: now.addingTimeInterval($0.1), isVaulted: $0.2)
      },
      remote: remote.mapValues { now.addingTimeInterval($0) },
      deleted: deleted.mapValues { now.addingTimeInterval($0) }, vaulted: vaulted)
  }

  @Test("Only what changed travels")
  func onlyChanges() {
    let result = plan(
      local: [("same", 0.0004, false), ("mine", 10, false), ("theirs", 0, false), ("new", 0, false)],
      remote: ["same": 0, "mine": 0, "theirs": 10, "elsewhere": 0])
    #expect(result == CloudSyncPlan(downloads: ["elsewhere", "theirs"], uploads: ["mine", "new"]))
  }

  @Test("A document deleted on one device does not come back from another")
  func rememberedDeletion() {
    #expect(plan(local: [("a", 0, false)], deleted: ["a": 5]) == CloudSyncPlan(localDeletions: ["a"]))
    #expect(
      plan(local: [("a", 0, false)], remote: ["a": 0], deleted: ["a": 5])
        == CloudSyncPlan(localDeletions: ["a"], remoteDeletions: ["a"]))
  }

  @Test("Work done after the deletion is kept")
  func editedAfterDeletion() {
    #expect(
      plan(local: [("a", 9, false)], deleted: ["a": 5])
        == CloudSyncPlan(uploads: ["a"], obsoleteMarkers: ["a"]))
  }

  @Test("Vault documents are never uploaded, here or from another device")
  func vault() {
    #expect(plan(local: [("a", 9, true)], remote: ["a": 0]) == CloudSyncPlan(remoteDeletions: ["a"]))
    #expect(plan(local: [("a", 9, true)], deleted: ["a": 10]) == CloudSyncPlan())
    #expect(plan(local: [("a", 9, false)], vaulted: ["a"]) == CloudSyncPlan())
  }
}
