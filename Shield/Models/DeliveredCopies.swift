import Foundation
import OSLog

/// What was handed over, to whom and what it still showed. Never the image, the file or the values.
struct DeliveredCopy: Codable, Identifiable, Equatable {
    var id = UUID()
    let documentID: String
    let title: String
    var date = Date()
    let recipient: String?
    let purpose: String?
    let format: ProtectionProfileOutputFormat
    let pages: Int
    let maskCount: Int
    /// `OCRSensitiveEntityKind` raw values: a kind added later must not make an old register unreadable.
    let visibleKindValues: [String]
    let fromVault: Bool

    var visibleKinds: [OCRSensitiveEntityKind] { visibleKindValues.compactMap(OCRSensitiveEntityKind.init) }

    func matches(_ query: String) -> Bool {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return query.isEmpty || [title, recipient, purpose].contains { $0?.localizedStandardContains(query) == true }
    }
}

/// The register of delivered copies: one encrypted file, only on this device.
@MainActor
final class DeliveredCopyStore: ObservableObject {
    static let shared: DeliveredCopyStore = {
        #if DEBUG
            // Sample screens never touch the real register.
            if ASOScreenshotMode.isEnabled {
                let store = DeliveredCopyStore(
                    url: FileManager.default.temporaryDirectory.appendingPathComponent("aso-\(UUID().uuidString).secure"))
                store.copies = ASOScreenshotMode.scene == "copies" ? sampleCopies(ASOScreenshotMode.language) : []
                return store
            }
        #endif
        return DeliveredCopyStore()
    }()

    @Published private(set) var copies: [DeliveredCopy] = []
    /// The file exists and cannot be read. Nothing is written over it until the person empties the register.
    @Published private(set) var isUnreadable = false

    private let url: URL
    private static let logger = Logger(subsystem: "com.romerodev.shield", category: "DeliveredCopyStore")

    init(url: URL = DeliveredCopyStore.defaultURL) {
        self.url = url
        load()
    }

    nonisolated static var defaultURL: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Shield", isDirectory: true)
            .appendingPathComponent("delivered-copies.secure")
    }

    func load() {
        guard FileManager.default.fileExists(atPath: url.path) else {
            isUnreadable = false
            return
        }
        do {
            copies = try JSONDecoder().decode([DeliveredCopy].self, from: SecureFileStore.shared.read(from: url))
            isUnreadable = false
        } catch {
            isUnreadable = true
            Self.logger.error("Unable to read the register: \(error.localizedDescription, privacy: .private)")
        }
    }

    #if DEBUG
        private static func sampleCopies(_ language: AppLanguage) -> [DeliveredCopy] {
            let es = language == .es
            func copy(
                _ days: Double, _ id: String, _ title: String, _ recipient: String, _ preset: RedactionPreset,
                _ visible: [OCRSensitiveEntityKind]
            ) -> DeliveredCopy {
                DeliveredCopy(
                    documentID: id, title: title, date: Date().addingTimeInterval(-days * 86_400),
                    recipient: recipient, purpose: preset.title(lang: language), format: .pdf, pages: 2, maskCount: 6,
                    visibleKindValues: visible.map(\.rawValue), fromVault: false)
            }
            let id = es ? "DNI" : "ID card"
            return [
                copy(0.1, "aso-identity", id, es ? "Inmobiliaria Norte" : "Northside Lettings", .rental, [.fullName]),
                copy(6, "aso-identity", id, es ? "Hotel Miramar" : "Seaview Hotel", .hotel, [.fullName, .documentNumber]),
                copy(21, "aso-passport", es ? "Pasaporte" : "Passport", es ? "Viajes Alba" : "Dawn Travel", .travel, [.fullName]),
                copy(48, "aso-payslip", es ? "Nómina" : "Payslip", es ? "Banco Ejemplo" : "Example Bank", .banking, []),
            ]
        }
    #endif

    func copies(of documentID: String) -> [DeliveredCopy] { copies.filter { $0.documentID == documentID } }

    /// Newest first.
    @discardableResult
    func add(_ copy: DeliveredCopy) -> Bool {
        if isUnreadable { load() }
        return !isUnreadable && save([copy] + copies)
    }

    @discardableResult
    func delete(_ ids: Set<UUID>) -> Bool { !isUnreadable && save(copies.filter { !ids.contains($0.id) }) }

    @discardableResult
    func deleteAll() -> Bool {
        do {
            if FileManager.default.fileExists(atPath: url.path) { try FileManager.default.removeItem(at: url) }
            copies = []
            isUnreadable = false
            return true
        } catch {
            Self.logger.error("Unable to empty the register: \(error.localizedDescription, privacy: .private)")
            return false
        }
    }

    private func save(_ next: [DeliveredCopy]) -> Bool {
        do {
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try SecureFileStore.shared.write(JSONEncoder().encode(next), to: url)
            copies = next
            return true
        } catch {
            Self.logger.error("Unable to write the register: \(error.localizedDescription, privacy: .private)")
            return false
        }
    }
}

/// Another copy of a document already in the library, for someone else.
struct NewCopyRequest: Equatable {
    let documentID: String
    let recipient: String
    let preset: RedactionPreset
}
