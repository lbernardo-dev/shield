import SwiftUI
import OSLog

// MARK: - RedactionPreset

enum RedactionPreset: String, CaseIterable, Identifiable, Codable, Sendable {
    case rental = "rental"
    case employment = "employment"
    case hotel = "hotel"
    case banking = "banking"
    case marketplace = "marketplace"
    case travel = "travel"
    case school = "school"
    case insurance = "insurance"
    case custom = "custom"

    var id: String { rawValue }

    func title(lang: AppLanguage) -> String {
        switch self {
        case .rental:
            return LanguageManager.shared.editor("preset_rental_housing")
        case .employment:
            return LanguageManager.shared.editor("preset_job_employment")
        case .hotel:
            return LanguageManager.shared.editor("preset_hotel_check_in")
        case .banking:
            return LanguageManager.shared.editor("preset_banking_kyc")
        case .marketplace:
            return LanguageManager.shared.editor("preset_marketplace_selling")
        case .travel:
            return LanguageManager.shared.editor("preset_travel")
        case .school:
            return LanguageManager.shared.editor("preset_school_university")
        case .insurance:
            return LanguageManager.shared.editor("preset_insurance_claim")
        case .custom:
            return LanguageManager.shared.editor("preset_custom")
        }
    }

    /// How the purpose reads on a copy: a custom profile goes by its own name.
    @MainActor
    func copyPurpose(lang: AppLanguage) -> String {
        guard self == .custom else { return title(lang: lang) }
        let profile = ProtectionProfileStore.load()
        return profile == .privacyFirst ? title(lang: lang) : profile.name
    }

    func subtitle(lang: AppLanguage) -> String { LanguageManager.shared.editor(subtitleKey) }

    var subtitleKey: String {
        switch self {
        case .rental:
            return "preset_masks_signature_serial_address_adds_rental"
        case .employment:
            return "preset_masks_address_family_signature_keeps_name"
        case .hotel:
            return "preset_masks_signature_card_iban_serial_adds"
        case .banking:
            return "preset_keeps_id_name_masks_unrelated_sensitive"
        case .marketplace:
            return "preset_share_what_a_buyer_needs_hide"
        case .travel:
            return "preset_keep_name_and_validity_hide_numbers"
        case .school:
            return "preset_hide_address_contact_date_of_birth"
        case .insurance:
            return "preset_prepare_a_claim_copy_review_every"
        case .custom:
            return "preset_choose_manually_what_the_recipient_actually"
        }
    }

    var icon: String {
        switch self {
        case .rental: return "house.fill"
        case .employment: return "briefcase.fill"
        case .hotel: return "bed.double.fill"
        case .banking: return "building.columns.fill"
        case .marketplace: return "tag.fill"
        case .travel: return "airplane"
        case .school: return "graduationcap.fill"
        case .insurance: return "cross.case.fill"
        case .custom: return "slider.horizontal.3"
        }
    }

    var iconColorHex: String {
        switch self {
        case .rental: return "20C7D9"
        case .employment: return "4E7BFF"
        case .hotel: return "FF9F0A"
        case .banking: return "30D158"
        case .marketplace: return "FF9F0A"
        case .travel: return "64D2FF"
        case .school: return "BF5AF2"
        case .insurance: return "FF375F"
        case .custom: return "8E8E93"
        }
    }

    func defaultWatermarkText(lang: AppLanguage) -> String {
        switch self {
        case .rental:
            return LanguageManager.shared.editor("preset_for_rental_verification_only")
        case .employment:
            return LanguageManager.shared.editor("preset_for_job_application_review_only")
        case .hotel:
            return LanguageManager.shared.editor("preset_for_hotel_check_in_only")
        case .banking:
            return LanguageManager.shared.editor("preset_for_account_verification_only")
        case .marketplace:
            return LanguageManager.shared.editor("preset_copy_for_this_sale")
        case .travel:
            return LanguageManager.shared.editor("preset_copy_for_this_travel_booking")
        case .school:
            return LanguageManager.shared.editor("preset_copy_for_school_administration")
        case .insurance:
            return LanguageManager.shared.editor("preset_copy_for_insurance_claim")
        case .custom:
            return LanguageManager.shared.editor("preset_copy_for_intended_recipient")
        }
    }

    var masksPhoto: Bool {
        switch self {
        case .rental, .hotel, .marketplace: true
        case .employment, .banking, .travel, .school, .insurance, .custom: false
        }
    }

    var masksSignature: Bool {
        switch self {
        case .rental, .employment, .hotel, .banking, .marketplace: true
        case .travel, .school, .insurance, .custom: false
        }
    }

    /// Entities that should be masked for this preset.
    /// The machine-readable zone repeats the serial, birth and expiry dates, so it always goes with them.
    var maskedEntities: Set<OCRSensitiveEntityKind> {
        switch self {
        case .rental:
            return [.supportNumber, .address, .phoneNumber, .email, .iban, .paymentCard, .barcode, .mrz]
        case .employment:
            return [.supportNumber, .address, .iban, .paymentCard, .dateOfBirth, .barcode, .mrz]
        case .hotel:
            return [.supportNumber, .expirationDate, .iban, .paymentCard, .address, .barcode, .mrz]
        case .banking:
            return [.supportNumber, .paymentCard, .address, .barcode, .mrz]
        case .marketplace:
            return [.documentNumber, .supportNumber, .fullName, .address, .phoneNumber, .email, .dateOfBirth, .iban, .paymentCard, .barcode, .mrz]
        case .travel:
            return [.documentNumber, .supportNumber, .dateOfBirth, .address, .phoneNumber, .email, .iban, .paymentCard, .barcode, .mrz]
        case .school:
            return [.documentNumber, .supportNumber, .address, .phoneNumber, .email, .dateOfBirth, .iban, .paymentCard, .barcode, .mrz]
        case .insurance:
            return [.documentNumber, .supportNumber, .address, .phoneNumber, .email, .dateOfBirth, .iban, .paymentCard, .barcode, .mrz]
        case .custom:
            return []
        }
    }
}

struct CustomProtectionProfile: Codable, Equatable, Sendable {
    var name: String
    var maskedEntityValues: [String]
    var maskStyleRawValue: String? = nil
    var appliesWatermark: Bool? = nil
    var watermarkText: String? = nil
    var preferredOutputFormatRawValue: String? = nil

    var maskedEntities: Set<OCRSensitiveEntityKind> {
        Set(maskedEntityValues.compactMap { OCRSensitiveEntityKind(rawValue: $0) })
    }

    var maskStyle: MaskStyle {
        guard let maskStyleRawValue, let style = MaskStyle(rawValue: maskStyleRawValue), !style.isPremium else {
            return .block
        }
        return style
    }

    var shouldApplyWatermark: Bool { appliesWatermark ?? true }
    var preferredOutputFormat: ProtectionProfileOutputFormat {
        guard let preferredOutputFormatRawValue,
              let format = ProtectionProfileOutputFormat(rawValue: preferredOutputFormatRawValue) else {
            return .pdf
        }
        return format
    }

    mutating func setMasked(_ isMasked: Bool, kind: OCRSensitiveEntityKind) {
        var values = maskedEntities
        if isMasked {
            values.insert(kind)
        } else {
            values.remove(kind)
        }
        maskedEntityValues = values.map(\.rawValue).sorted()
    }

    static let privacyFirst = CustomProtectionProfile(
        name: "Custom",
        maskedEntityValues: Set([
            OCRSensitiveEntityKind.documentNumber,
            .supportNumber,
            .dateOfBirth,
            .address,
            .mrz,
            .email,
            .phoneNumber,
            .iban,
            .paymentCard,
            .barcode
        ]).map(\.rawValue).sorted()
    )

    static func newProfile(name: String) -> CustomProtectionProfile {
        var profile = privacyFirst
        profile.name = name
        return profile
    }
}

enum ProtectionProfileOutputFormat: String, Codable, CaseIterable, Hashable, Sendable {
    case pdf
    case image
}

enum ProtectionProfileStore {
    private static let storageKey = "shield.protection.customProfiles.v2"
    private static let legacyStorageKey = "shield.protection.customProfile.v1"
    private static let activeProfileNameKey = "shield.protection.activeCustomProfileName.v1"
    private static let logger = Logger(subsystem: "com.romerodev.shield", category: "ProtectionProfileStore")

    private struct State: Codable {
        var profiles: [CustomProtectionProfile]
        var activeProfileName: String
    }

    private static var encryptedStoreURL: URL {
        let directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Shield", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory.appendingPathComponent("protection-profiles.secure")
    }

    static func load() -> CustomProtectionProfile {
        do {
            let state = try loadState()
            return state.profiles.first(where: { $0.name == state.activeProfileName }) ?? state.profiles[0]
        } catch {
            logger.error("Unable to load protection profiles: \(error.localizedDescription, privacy: .private)")
            return .privacyFirst
        }
    }

    static func loadProfiles() -> [CustomProtectionProfile] {
        do {
            return try loadState().profiles
        } catch {
            logger.error("Unable to load protection profiles: \(error.localizedDescription, privacy: .private)")
            return [.privacyFirst]
        }
    }

    @discardableResult
    static func save(
        _ profile: CustomProtectionProfile,
        replacingName: String? = nil,
        activateOnSave: Bool? = nil
    ) throws -> CustomProtectionProfile {
        var state = try loadState()
        var profiles = state.profiles
        if let replacingName {
            profiles.removeAll { $0.name == replacingName }
        }

        var savedProfile = profile
        if profiles.contains(where: { $0.name == savedProfile.name }) {
            var suffix = 2
            let baseName = savedProfile.name
            while profiles.contains(where: { $0.name == "\(baseName) (\(suffix))" }) {
                suffix += 1
            }
            savedProfile.name = "\(baseName) (\(suffix))"
        }
        profiles.append(savedProfile)
        state.profiles = profiles
        let shouldActivate = activateOnSave
            ?? (replacingName == nil || state.activeProfileName == replacingName)
        if shouldActivate {
            state.activeProfileName = savedProfile.name
        }
        try persist(state)
        return savedProfile
    }

    @discardableResult
    static func duplicate(_ profile: CustomProtectionProfile, lang: AppLanguage) throws -> CustomProtectionProfile {
        var copy = profile
        copy.name += LanguageManager.shared.editor("preset_copy")
        return try save(copy, activateOnSave: false)
    }

    static func setActive(_ profile: CustomProtectionProfile) throws {
        var state = try loadState()
        guard state.profiles.contains(where: { $0.name == profile.name }) else { return }
        state.activeProfileName = profile.name
        try persist(state)
    }

    static func delete(name: String) throws {
        var state = try loadState()
        state.profiles.removeAll { $0.name == name }
        if state.profiles.isEmpty { state.profiles = [.privacyFirst] }
        if state.activeProfileName == name {
            state.activeProfileName = state.profiles[0].name
        }
        try persist(state)
    }

    private static func loadState() throws -> State {
        let fileURL = encryptedStoreURL
        if FileManager.default.fileExists(atPath: fileURL.path) {
            do {
                guard SecureFileStore.shared.isEncryptedFile(at: fileURL) else {
                    throw SecureFileStoreError.invalidCiphertext
                }
                let data = try SecureFileStore.shared.read(from: fileURL)
                let state = try JSONDecoder().decode(State.self, from: data)
                guard !state.profiles.isEmpty else { throw SecureFileStoreError.invalidCiphertext }
                removeLegacyDefaults()
                return normalized(state)
            } catch {
                logger.error("Unable to read encrypted protection profiles: \(error.localizedDescription, privacy: .private)")
                throw error
            }
        }

        let defaults = UserDefaults.standard
        let migratedProfiles: [CustomProtectionProfile]
        if let data = defaults.data(forKey: storageKey),
           let profiles = try? JSONDecoder().decode([CustomProtectionProfile].self, from: data),
           !profiles.isEmpty {
            migratedProfiles = profiles
        } else if let data = defaults.data(forKey: legacyStorageKey),
                  let profile = try? JSONDecoder().decode(CustomProtectionProfile.self, from: data) {
            migratedProfiles = [profile]
        } else {
            return State(profiles: [.privacyFirst], activeProfileName: CustomProtectionProfile.privacyFirst.name)
        }

        let state = normalized(State(
            profiles: migratedProfiles,
            activeProfileName: defaults.string(forKey: activeProfileNameKey) ?? migratedProfiles[0].name
        ))
        do {
            try persist(state)
            removeLegacyDefaults()
        } catch {
            logger.error("Unable to migrate legacy protection profiles to encrypted storage: \(error.localizedDescription, privacy: .private)")
            throw error
        }
        return state
    }

    private static func normalized(_ state: State) -> State {
        let profiles = state.profiles.isEmpty ? [.privacyFirst] : state.profiles
        let activeName = profiles.contains(where: { $0.name == state.activeProfileName })
            ? state.activeProfileName
            : profiles[0].name
        return State(profiles: profiles, activeProfileName: activeName)
    }

    private static func persist(_ state: State) throws {
        let normalizedState = normalized(state)
        let data = try JSONEncoder().encode(normalizedState)
        let fileURL = encryptedStoreURL
        try SecureFileStore.shared.write(data, to: fileURL)
        guard SecureFileStore.shared.isEncryptedFile(at: fileURL),
              try SecureFileStore.shared.read(from: fileURL) == data else {
            throw SecureFileStoreError.invalidCiphertext
        }
    }

    private static func removeLegacyDefaults() {
        let defaults = UserDefaults.standard
        defaults.removeObject(forKey: storageKey)
        defaults.removeObject(forKey: legacyStorageKey)
        defaults.removeObject(forKey: activeProfileNameKey)
    }
}

extension OCRSensitiveEntityKind {
    var icon: String {
        switch self {
        case .documentNumber, .supportNumber, .nationality: "person.text.rectangle"
        case .fullName: "person"
        case .dateOfBirth, .expirationDate: "calendar"
        case .address: "mappin.and.ellipse"
        case .mrz: "text.line.last.and.arrowtriangle.forward"
        case .email: "envelope"
        case .phoneNumber: "phone"
        case .iban: "building.columns"
        case .paymentCard: "creditcard"
        case .barcode: "qrcode"
        }
    }

    func title(lang: AppLanguage) -> String {
        switch self {
        case .documentNumber: LanguageManager.shared.editor("preset_document_number")
        case .supportNumber: LanguageManager.shared.editor("preset_support_number")
        case .fullName: LanguageManager.shared.editor("preset_full_name")
        case .dateOfBirth: LanguageManager.shared.editor("preset_date_of_birth")
        case .nationality: LanguageManager.shared.editor("preset_nationality")
        case .expirationDate: LanguageManager.shared.editor("preset_expiry_date")
        case .address: LanguageManager.shared.editor("preset_address")
        case .mrz: LanguageManager.shared.editor("preset_machine_readable_zone")
        case .email: "Email"
        case .phoneNumber: LanguageManager.shared.editor("preset_phone_number")
        case .iban: "IBAN"
        case .paymentCard: LanguageManager.shared.editor("preset_payment_card")
        case .barcode: LanguageManager.shared.editor("preset_barcode_qr_code")
        }
    }
}
