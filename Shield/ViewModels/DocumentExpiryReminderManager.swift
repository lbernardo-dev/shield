import Foundation
import SwiftUI
import UserNotifications

// MARK: - DocumentExpiryStatus

enum DocumentExpiryStatus: Equatable, Sendable {
    case notSet
    case valid(daysRemaining: Int)
    case expiringSoon(daysRemaining: Int)
    case expired(daysOverdue: Int)

    var isExpiringOrExpired: Bool {
        switch self {
        case .expiringSoon, .expired: return true
        case .notSet, .valid: return false
        }
    }
}

// MARK: - DocumentExpiryReminderManager

@MainActor
final class DocumentExpiryReminderManager: ObservableObject {
    static let shared = DocumentExpiryReminderManager()

    private let notificationCenter = UNUserNotificationCenter.current()
    private let defaults = UserDefaults.standard
    nonisolated static let identifierPrefix = "shield.expiry."
    private static let remindersEnabledKey = "shield.expiryRemindersEnabled"

    private static let supportedDateFormats = [
        "dd/MM/yyyy", "dd-MM-yyyy", "dd.MM.yyyy", "dd MM yyyy",
        "yyyy-MM-dd", "yyyy/MM/dd", "yyyy.MM.dd",
        "dd/MM/yy", "dd-MM-yy", "dd.MM.yy",
        "MM/yyyy", "MM-yyyy"
    ]

    private init() {}

    // MARK: - Date Parsing

    static func parseExpiryDate(from string: String) -> Date? {
        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone.current

        for format in supportedDateFormats {
            formatter.dateFormat = format
            if let date = formatter.date(from: trimmed) {
                return date
            }
        }
        return nil
    }

    func expiryDate(for doc: DocumentItem) -> Date? {
        Self.parseExpiryDate(from: doc.fields.expires)
    }

    func status(for doc: DocumentItem) -> DocumentExpiryStatus {
        guard let date = expiryDate(for: doc) else { return .notSet }
        let calendar = Calendar.current
        let startOfToday = calendar.startOfDay(for: Date())
        let startOfTarget = calendar.startOfDay(for: date)

        let components = calendar.dateComponents([.day], from: startOfToday, to: startOfTarget)
        let days = components.day ?? 0

        if days < 0 {
            return .expired(daysOverdue: abs(days))
        } else if days <= 30 {
            return .expiringSoon(daysRemaining: days)
        } else {
            return .valid(daysRemaining: days)
        }
    }

    // MARK: - Notifications Scheduling

    func requestAuthorizationIfNeeded() async -> Bool {
        let settings = await notificationCenter.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional:
            return true
        case .notDetermined:
            do {
                return try await notificationCenter.requestAuthorization(options: [.alert, .sound, .badge])
            } catch {
                return false
            }
        case .denied, .ephemeral:
            return false
        @unknown default:
            return false
        }
    }

    private func scheduleReminders(for doc: DocumentItem, lang: AppLanguage) async {
        let notificationPrefix = "\(Self.identifierPrefix)\(doc.id)."
        guard defaults.bool(forKey: Self.remindersEnabledKey) else {
            await removeScheduledReminders(matching: notificationPrefix)
            return
        }

        guard let expiryDate = expiryDate(for: doc) else {
            await removeScheduledReminders(matching: notificationPrefix)
            return
        }

        let now = Date()
        guard expiryDate > now else {
            await removeScheduledReminders(matching: notificationPrefix)
            return
        }

        let settings = await notificationCenter.notificationSettings()
        guard settings.authorizationStatus == .authorized
            || settings.authorizationStatus == .provisional else { return }

        await removeScheduledReminders(matching: notificationPrefix)

        let calendar = Calendar.current
        let reminders = [30, 7] // days before expiration

        for daysBefore in reminders {
            guard let triggerDate = calendar.date(byAdding: .day, value: -daysBefore, to: expiryDate),
                  triggerDate > now else {
                continue
            }

            let content = UNMutableNotificationContent()
            content.title = lang == .es
                ? "Recordatorio de caducidad"
                : "Document expiry reminder"
            content.body = lang == .es
                ? "Un documento guardado en la Bóveda se acerca a su fecha de caducidad. Abre MaskID para revisarlo."
                : "A document in your Vault is nearing its expiry date. Open MaskID to review it."
            content.sound = .default

            let triggerComponents = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: triggerDate)
            let trigger = UNCalendarNotificationTrigger(dateMatching: triggerComponents, repeats: false)
            let identifier = "\(Self.identifierPrefix)\(doc.id).\(daysBefore)d"

            let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
            try? await notificationCenter.add(request)
        }
    }

    /// Changes expiry reminders only after an explicit choice in Settings.
    /// The system permission prompt is never triggered while opening the Vault.
    func setRemindersEnabled(
        _ enabled: Bool,
        documents: [DocumentItem],
        lang: AppLanguage = .es
    ) async -> Bool {
        guard enabled else {
            defaults.set(false, forKey: Self.remindersEnabledKey)
            await removeAllScheduledReminders()
            return true
        }

        guard await requestAuthorizationIfNeeded(), !Task.isCancelled else { return false }
        defaults.set(true, forKey: Self.remindersEnabledKey)
        await synchronizeVaultReminders(documents: documents, lang: lang)
        return true
    }

    func cancelReminders(for docID: String) {
        Task {
            let prefix = "\(Self.identifierPrefix)\(docID)."
            await removeScheduledReminders(matching: prefix)
        }
    }

    func syncAllVaultReminders(documents: [DocumentItem], lang: AppLanguage = .es) {
        Task {
            await synchronizeVaultReminders(documents: documents, lang: lang)
        }
    }

    private func synchronizeVaultReminders(documents: [DocumentItem], lang: AppLanguage) async {
        guard defaults.bool(forKey: Self.remindersEnabledKey) else {
            await removeAllScheduledReminders()
            return
        }

        let settings = await notificationCenter.notificationSettings()
        guard settings.authorizationStatus == .authorized
            || settings.authorizationStatus == .provisional else {
            defaults.set(false, forKey: Self.remindersEnabledKey)
            await removeAllScheduledReminders()
            return
        }

        let eligibleDocuments = documents.filter { doc in
            doc.isVaulted && (expiryDate(for: doc) ?? .distantPast) > Date()
        }
        let activePrefixes = eligibleDocuments.map { "\(Self.identifierPrefix)\($0.id)." }
        let pending = await notificationCenter.pendingNotificationRequests()
        let delivered = await notificationCenter.deliveredNotifications()
        let allIdentifiers = pending.map(\.identifier) + delivered.map(\.request.identifier)
        let obsoleteIdentifiers = allIdentifiers.filter { identifier in
            guard identifier.hasPrefix(Self.identifierPrefix) else { return false }
            return !activePrefixes.contains(where: identifier.hasPrefix)
        }
        if !obsoleteIdentifiers.isEmpty {
            notificationCenter.removePendingNotificationRequests(withIdentifiers: obsoleteIdentifiers)
            notificationCenter.removeDeliveredNotifications(withIdentifiers: obsoleteIdentifiers)
        }

        for doc in eligibleDocuments {
            await scheduleReminders(for: doc, lang: lang)
        }
    }

    private func removeAllScheduledReminders() async {
        await removeScheduledReminders(matching: Self.identifierPrefix)
    }

    private func removeScheduledReminders(matching prefix: String) async {
        let pending = await notificationCenter.pendingNotificationRequests()
        let delivered = await notificationCenter.deliveredNotifications()
        let identifiers = (pending.map(\.identifier) + delivered.map(\.request.identifier))
            .filter { $0.hasPrefix(prefix) }
        if !identifiers.isEmpty {
            notificationCenter.removePendingNotificationRequests(withIdentifiers: identifiers)
            notificationCenter.removeDeliveredNotifications(withIdentifiers: identifiers)
        }
    }

}
