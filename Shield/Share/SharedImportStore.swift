import CryptoKit
import Foundation
import Security
import UniformTypeIdentifiers

nonisolated struct SharedImportPayload: Codable, Sendable, Equatable {
    let originalFileName: String
    let typeIdentifier: String
    let createdAt: Date
    let data: Data
}

enum SharedImportCryptor {
    nonisolated static func seal(_ payload: SharedImportPayload, keyData: Data) throws -> Data {
        let encoded = try JSONEncoder().encode(payload)
        let key = SymmetricKey(data: keyData)
        let box = try AES.GCM.seal(encoded, using: key)
        guard let combined = box.combined else { throw SharedImportStoreError.encryptionFailed }
        return combined
    }

    nonisolated static func open(_ encrypted: Data, keyData: Data) throws -> SharedImportPayload {
        let key = SymmetricKey(data: keyData)
        let box = try AES.GCM.SealedBox(combined: encrypted)
        let cleartext = try AES.GCM.open(box, using: key)
        return try JSONDecoder().decode(SharedImportPayload.self, from: cleartext)
    }
}

enum SharedImportStoreError: Error, Equatable, Sendable {
    case appGroupUnavailable
    case unsupportedFile
    case fileTooLarge
    case keychainFailure(OSStatus)
    case encryptionFailed

    /// The app and the extension each hold these texts in their own catalog.
    var messageKey: String {
        switch self {
        case .unsupportedFile: "share_error_unsupported"
        case .fileTooLarge: "share_error_too_large"
        case .appGroupUnavailable, .keychainFailure, .encryptionFailed: "share_error_storage"
        }
    }
}

enum SharedImportStore {
    nonisolated static let appGroupIdentifier = "group.com.romerodev.shield"
    nonisolated static let maximumBytes = 50 * 1_024 * 1_024

    private nonisolated static let keyService = "com.romerodev.shield.shared-import"
    private nonisolated static let keyAccount = "inbox-key-v1"
    // Keychain APIs receive runtime strings, so Xcode build-setting placeholders are
    // not expanded here. Keep this in sync with the Team ID used by both targets.
    private nonisolated static let keyAccessGroup = "L2B56644F5.com.romerodev.shield.shared"
    private nonisolated static let queueExtension = "shieldshare"
    private nonisolated static let queueDirectoryName = "EncryptedImportInbox"
    private nonisolated static let temporaryDirectoryName = "ShieldSharedImports"

    nonisolated static func enqueue(data: Data, fileName: String, typeIdentifier: String) throws {
        guard !data.isEmpty else { throw SharedImportStoreError.unsupportedFile }
        guard data.count <= maximumBytes else { throw SharedImportStoreError.fileTooLarge }
        guard let validatedTypeIdentifier = validatedTypeIdentifier(typeIdentifier) else {
            throw SharedImportStoreError.unsupportedFile
        }
        let safeName = sanitizedFileName(fileName, fallbackTypeIdentifier: typeIdentifier)
        let payload = SharedImportPayload(
            originalFileName: safeName,
            typeIdentifier: validatedTypeIdentifier,
            createdAt: Date(),
            data: data
        )
        let encrypted = try SharedImportCryptor.seal(payload, keyData: try sharedKey())
        let inbox = try inboxDirectory()
        let output = inbox.appendingPathComponent("\(UUID().uuidString).\(queueExtension)")
        try encrypted.write(to: output, options: [.atomic, .completeFileProtection])
        try? FileManager.default.setAttributes(
            [.protectionKey: FileProtectionType.complete],
            ofItemAtPath: output.path
        )
    }

    /// Items already given to the app in this run. They stay in the inbox until they have been read,
    /// so closing the app halfway does not lose what someone shared.
    @MainActor private static var handedOut: Set<String> = []

    /// Decrypts everything waiting in the inbox, oldest first. An item that can no longer be opened
    /// is discarded and counted, so it neither blocks the others nor disappears without a word.
    @MainActor static func takePending() throws -> (files: [URL], unreadable: Int) {
        let inbox = try inboxDirectory()
        let waiting = try FileManager.default.contentsOfDirectory(
            at: inbox, includingPropertiesForKeys: [.creationDateKey], options: [.skipsHiddenFiles]
        )
        .filter { $0.pathExtension == queueExtension && !handedOut.contains(itemID($0)) }
        .sorted { creationDate($0) < creationDate($1) }
        guard !waiting.isEmpty else { return ([], 0) }

        let key = try sharedKey()
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent(temporaryDirectoryName, isDirectory: true)
        try FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.complete]
        )
        var files: [URL] = []
        var unreadable = 0
        for item in waiting {
            // A file that cannot be read now, for example while the device locks, is tried again later.
            guard let encrypted = try? Data(contentsOf: item, options: [.mappedIfSafe]) else { continue }
            guard let payload = try? SharedImportCryptor.open(encrypted, keyData: key) else {
                try? FileManager.default.removeItem(at: item)
                unreadable += 1
                continue
            }
            let name = sanitizedFileName(payload.originalFileName, fallbackTypeIdentifier: payload.typeIdentifier)
            // Each in its own folder, so the document keeps the name it was shared with.
            let folder = directory.appendingPathComponent(itemID(item), isDirectory: true)
            try FileManager.default.createDirectory(
                at: folder, withIntermediateDirectories: true,
                attributes: [.protectionKey: FileProtectionType.complete])
            let output = folder.appendingPathComponent(name)
            try payload.data.write(to: output, options: [.atomic, .completeFileProtection])
            handedOut.insert(itemID(item))
            files.append(output)
        }
        return (files, unreadable)
    }

    private nonisolated static func itemID(_ url: URL) -> String {
        url.deletingPathExtension().lastPathComponent
    }

    private nonisolated static func creationDate(_ url: URL) -> Date {
        (try? url.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast
    }

    /// The extension and the app share this gate so a future producer cannot
    /// enqueue a type that the import pipeline does not support.
    nonisolated static func validatedTypeIdentifier(_ identifier: String) -> String? {
        guard let type = UTType(identifier) else { return nil }
        if type.conforms(to: .pdf) { return UTType.pdf.identifier }
        if type.conforms(to: .image) { return type.identifier }
        return nil
    }

    nonisolated static func removeTemporaryFile(_ url: URL) {
        guard isTemporaryImportURL(url) else { return }
        try? FileManager.default.removeItem(at: url)
        let folder = url.deletingLastPathComponent()
        let itemID = folder.lastPathComponent
        if UUID(uuidString: itemID) != nil, let inbox = try? inboxDirectory() {
            try? FileManager.default.removeItem(at: folder)
            try? FileManager.default.removeItem(at: inbox.appendingPathComponent("\(itemID).\(queueExtension)"))
        }
    }

    nonisolated static func isTemporaryImportURL(_ url: URL) -> Bool {
        // Copies made for MaskID: shared items, cloud downloads and "Open in" deliveries.
        let inbox = URL.documentsDirectory.appendingPathComponent("Inbox", isDirectory: true)
        let path = url.resolvingSymlinksInPath().path
        return [FileManager.default.temporaryDirectory, inbox].contains {
            path.hasPrefix($0.resolvingSymlinksInPath().path + "/")
        }
    }

    /// Decrypted copies never outlive a day. What is still waiting in the encrypted inbox is kept:
    /// it goes away when it is imported or when all documents are deleted.
    nonisolated static func removeExpiredCopies(olderThan age: TimeInterval = 24 * 60 * 60) {
        let cutoff = Date().addingTimeInterval(-age)
        for file in contents(of: FileManager.default.temporaryDirectory.appendingPathComponent(temporaryDirectoryName))
        where creationDate(file) < cutoff {
            try? FileManager.default.removeItem(at: file)
        }
    }

    nonisolated static func removeEverything() {
        removeExpiredCopies(olderThan: 0)
        guard let inbox = try? inboxDirectory() else { return }
        for file in contents(of: inbox) { try? FileManager.default.removeItem(at: file) }
    }

    private nonisolated static func contents(of directory: URL) -> [URL] {
        (try? FileManager.default.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: [.creationDateKey], options: [.skipsHiddenFiles]
        )) ?? []
    }

    private nonisolated static func inboxDirectory() throws -> URL {
        guard let container = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: appGroupIdentifier
        ) else { throw SharedImportStoreError.appGroupUnavailable }
        let directory = container.appendingPathComponent(queueDirectoryName, isDirectory: true)
        try FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.complete]
        )
        return directory
    }

    private nonisolated static func sanitizedFileName(
        _ proposed: String,
        fallbackTypeIdentifier: String
    ) -> String {
        let fallbackExtension = fallbackTypeIdentifier.contains("pdf") ? "pdf" : "jpg"
        let fallback = "Shared-Document.\(fallbackExtension)"
        let lastComponent = (proposed as NSString).lastPathComponent
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_. "))
        let filtered = lastComponent.unicodeScalars.filter { allowed.contains($0) }
        let value = String(String.UnicodeScalarView(filtered)).trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? fallback : String(value.prefix(120))
    }

    private nonisolated static func sharedKey() throws -> Data {
        let baseQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keyService,
            kSecAttrAccount as String: keyAccount,
            kSecAttrAccessGroup as String: keyAccessGroup
        ]
        var readQuery = baseQuery
        readQuery[kSecReturnData as String] = true
        readQuery[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: AnyObject?
        let readStatus = SecItemCopyMatching(readQuery as CFDictionary, &result)
        if readStatus == errSecSuccess, let data = result as? Data, data.count == 32 { return data }
        guard readStatus == errSecItemNotFound else {
            throw SharedImportStoreError.keychainFailure(readStatus)
        }

        let generated = Data((0..<32).map { _ in UInt8.random(in: .min ... .max) })
        var addQuery = baseQuery
        addQuery[kSecValueData as String] = generated
        addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        let addStatus = SecItemAdd(addQuery as CFDictionary, nil)
        if addStatus == errSecSuccess { return generated }
        if addStatus == errSecDuplicateItem { return try sharedKey() }
        throw SharedImportStoreError.keychainFailure(addStatus)
    }
}
