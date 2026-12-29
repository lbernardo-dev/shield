import SwiftUI
import UIKit
import Combine
import AVFoundation

import WidgetKit

// MARK: - Observable Theme State

@Observable
final class ShieldThemeState {
    static let shared = ShieldThemeState()
    var activeThemeID: SeasonalThemeID = .base
    private init() {}
}

extension EnvironmentValues {
    @Entry var reduceDecorativeEffects = false
    @Entry var seasonalInvitationAllowed = false
}

// MARK: - Design tokens (from tokens.css)

enum ShieldTheme {
    /// Observable active theme state so every SwiftUI view reading
    /// `ShieldTheme.*` updates live without tearing down the view hierarchy.
    static var activeThemeID: SeasonalThemeID {
        ShieldThemeState.shared.activeThemeID
    }

    static func setActiveTheme(_ themeID: SeasonalThemeID) {
        if ShieldThemeState.shared.activeThemeID != themeID {
            ShieldThemeState.shared.activeThemeID = themeID
        }
    }

    // Surfaces — dark
    static var surface0: Color { activeThemeID == .halloween2026 ? Color(hex: "100A14") : Color(hex: "10261F") }
    static var surface1: Color { activeThemeID == .halloween2026 ? Color(hex: "17101D") : Color(hex: "132D25") }
    static var surface2: Color { activeThemeID == .halloween2026 ? Color(hex: "26142E") : Color(hex: "1B3A30") }
    static var surface3: Color { activeThemeID == .halloween2026 ? Color(hex: "33203C") : Color(hex: "24493D") }
    static var surface4: Color { activeThemeID == .halloween2026 ? Color(hex: "4A2A4A") : Color(hex: "2F5C4A") }
    static var surfaceLine: Color { activeThemeID == .halloween2026 ? Color(hex: "FFD6B0").opacity(0.10) : Color(hex: "CFE5D9").opacity(0.20) }
    static var surfaceLineStrong: Color { activeThemeID == .halloween2026 ? Color(hex: "FFD6B0").opacity(0.18) : Color(hex: "CFE5D9").opacity(0.42) }

    // Text — dark
    static var textPrimary: Color { activeThemeID == .halloween2026 ? Color(hex: "FFF7F0") : Color(hex: "ECF6F0") }
    static var textSecondary: Color { activeThemeID == .halloween2026 ? Color(hex: "FFD6B0").opacity(0.85) : Color(hex: "B4D0C2") }
    static var textTertiary: Color { activeThemeID == .halloween2026 ? Color(hex: "FFD6B0").opacity(0.68) : Color(hex: "A3C2B2") }
    static var textQuaternary: Color { activeThemeID == .halloween2026 ? Color(hex: "FFD6B0").opacity(0.45) : textPrimary.opacity(0.36) }

    // MaskID identity palette: ink on security paper, with the stamp yellow for what is chosen.
    static var accent: Color { activeThemeID == .halloween2026 ? Color(hex: "F97316") : adaptive(light: "17324A", dark: "F3C63F") }
    static var accentStrong: Color { activeThemeID == .halloween2026 ? Color(hex: "FF9A3D") : accent }
    /// What is chosen, in both appearances. Text on it is always `onHighlight`.
    static var highlight: Color { activeThemeID == .halloween2026 ? Color(hex: "F97316") : Color(hex: "F3C63F") }
    static var onHighlight: Color { activeThemeID == .halloween2026 ? Color(hex: "1B0E05") : Color(hex: "17240F") }
    static var accentDim: Color { highlight.opacity(0.22) }
    /// Accent for text and symbols: `accent` is a fill and is too pale to read on light surfaces.
    static var accentInk: Color {
        Color(UIColor { UIColor(accentColor($0.userInterfaceStyle == .dark ? .dark : .light)) })
    }
    static var accentText: Color { activeThemeID == .halloween2026 ? Color(hex: "1B0E05") : adaptive(light: "FFFFFF", dark: "17240F") }

    // Semantic status colors stay stable across decorative theme choices.
    static var success: Color { adaptive(light: "146C2E", dark: "30D158") }
    static var successDim: Color { success.opacity(0.16) }
    static var warning: Color { adaptive(light: "8A4B00", dark: "FF9F0A") }
    /// Solid fill behind dark text; `warning` is for text and symbols.
    static var warningFill: Color { Color(hex: "FF9F0A") }
    static var danger: Color { adaptive(light: "B3261E", dark: "FF9C91") }
    static var dangerDim: Color { danger.opacity(0.16) }
    /// What is still in sight on a document. Documents are always light.
    static var sealRed: Color { Color(hex: "C42B23") }
    static var info: Color { adaptive(light: "0A5F8A", dark: "64D2FF") }

    private static func adaptive(light: String, dark: String) -> Color {
        Color(UIColor { UIColor(Color(hex: $0.userInterfaceStyle == .dark ? dark : light)) })
    }

    // Halloween accents are deliberately named so decorative views cannot
    // accidentally reuse a semantic color with insufficient contrast.
    static var halloweenBlood: Color { Color(hex: "9E1838") }
    static var halloweenBloodHighlight: Color { Color(hex: "D62F50") }
    static var halloweenPumpkin: Color { Color(hex: "F97316") }
    static var halloweenMoon: Color { Color(hex: "FFD6A0") }
    static var halloweenMoss: Color { Color(hex: "A3E635") }

    // Layout
    static let minimumTapTarget: CGFloat = 44
    static let controlHeight: CGFloat = 50
    static let readableWidth: CGFloat = 760
    static let workspaceWidth: CGFloat = 1_100

    // Radii
    /// Width of the printed edge.
    static let edge: CGFloat = 2
    static let rXS: CGFloat = 4
    static let rSM: CGFloat = 6
    static let rMD: CGFloat = 8
    static let rLG: CGFloat = 10
    static let rXL: CGFloat = 14

    // Spacing (4pt grid)
    static let s1: CGFloat = 4
    static let s2: CGFloat = 8
    static let s3: CGFloat = 12
    static let s4: CGFloat = 16
    static let s5: CGFloat = 20
    static let s6: CGFloat = 24
    static let s8: CGFloat = 32
    static let s10: CGFloat = 40
    static let s12: CGFloat = 48
}

// MARK: - Seasonal themes

enum SeasonalThemeID: String, CaseIterable, Codable, Identifiable, Sendable {
    case base
    case halloween2026 = "halloween-2026"

    var id: String { rawValue }

    var icon: AppIconOption {
        switch self {
        case .base: .base
        case .halloween2026: .halloween
        }
    }

    var isSeasonal: Bool { self != .base }

    func title(language: AppLanguage) -> String {
        let key = self == .base ? "settings_theme_base" : "settings_theme_halloween"
        return LanguageManager.shared.t(key, table: "Settings", language: language)
    }

    func subtitle(language: AppLanguage) -> String {
        let key = self == .base ? "settings_theme_base_subtitle" : "settings_theme_halloween_subtitle"
        return LanguageManager.shared.t(key, table: "Settings", language: language)
    }
}

enum SeasonalThemeSelection: Codable, Equatable, Sendable {
    case automatic
    case manual(SeasonalThemeID)
    case base
}

enum SeasonalEventThemePreference: String, Codable, CaseIterable, Sendable {
    case askEachEvent
    case automatic
    case never
}

enum SeasonalEventThemeDecision: String, Codable, Sendable {
    case accepted
    case declined
    case dismissed
}

enum SeasonalThemeAvailability: Equatable, Sendable {
    case base
    case upcoming
    case active
    case archived
}

enum SeasonalThemeSchedulePolicy: Codable, Equatable, Sendable {
    case deviceLocalCalendar
    case fixedTimeZone(String)
    case absoluteUTC
}

struct SeasonalThemeSchedule: Codable, Equatable, Sendable {
    let calendarIdentifier: String
    let start: DateComponents
    let end: DateComponents
    let policy: SeasonalThemeSchedulePolicy
    /// Editorial reference zone used for communicating the event window.
    /// Resolution still follows `policy`, so this never changes the user's
    /// local-calendar behavior.
    let referenceTimeZoneIdentifier: String?

    func bounds(using clock: SeasonalThemeClock) -> (start: Date, end: Date)? {
        let timeZone: TimeZone
        switch policy {
        case .deviceLocalCalendar:
            timeZone = clock.timeZone
        case .fixedTimeZone(let identifier):
            timeZone = TimeZone(identifier: identifier) ?? clock.timeZone
        case .absoluteUTC:
            timeZone = TimeZone(secondsFromGMT: 0) ?? clock.timeZone
        }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        guard let startDate = calendar.date(from: start),
              let endDate = calendar.date(from: end),
              endDate > startDate else {
            return nil
        }
        return (startDate, endDate)
    }

    func availability(at date: Date, using clock: SeasonalThemeClock) -> SeasonalThemeAvailability {
        guard let bounds = bounds(using: clock) else { return .archived }
        if date < bounds.start { return .upcoming }
        if date < bounds.end { return .active }
        return .archived
    }
}

struct SeasonalThemeDefinition: Identifiable, Sendable {
    let id: SeasonalThemeID
    let version: Int
    let titleKey: String
    let subtitleKey: String
    let icon: AppIconOption
    let schedule: SeasonalThemeSchedule?
    let requiresProForManualActivation: Bool
    let priority: Int
    let eventNameKey: String?
    let eventDescriptionKey: String?
    let eventBannerAssetName: String?
    let eventDetailArtworkAssetName: String?
    let monetization: SeasonalThemeMonetization?

    var isBase: Bool { id == .base }
}

struct SeasonalThemeMonetization: Sendable {
    let campaignIdentifier: String
    let revenueCatOfferingIdentifier: String
    let targetDiscountPercent: Int
}

struct SeasonalThemeClock: Sendable {
    var now: Date
    var timeZone: TimeZone

    init(now: Date = Date(), timeZone: TimeZone = .autoupdatingCurrent) {
        self.now = now
        self.timeZone = timeZone
    }
}

enum SeasonalThemeCatalog {
    static let definitions: [SeasonalThemeDefinition] = [
        SeasonalThemeDefinition(
            id: .base,
            version: 1,
            titleKey: "settings_theme_base",
            subtitleKey: "settings_theme_base_subtitle",
            icon: .base,
            schedule: nil,
            requiresProForManualActivation: false,
            priority: 0,
            eventNameKey: nil,
            eventDescriptionKey: nil,
            eventBannerAssetName: nil,
            eventDetailArtworkAssetName: nil,
            monetization: nil
        ),
        SeasonalThemeDefinition(
            id: .halloween2026,
            version: 1,
            titleKey: "settings_theme_halloween",
            subtitleKey: "settings_theme_halloween_subtitle",
            icon: .halloween,
            schedule: SeasonalThemeSchedule(
                calendarIdentifier: "gregorian",
                start: DateComponents(calendar: Calendar(identifier: .gregorian), year: 2026, month: 10, day: 1, hour: 0, minute: 0),
                end: DateComponents(calendar: Calendar(identifier: .gregorian), year: 2026, month: 11, day: 1, hour: 0, minute: 0),
                policy: .deviceLocalCalendar,
                referenceTimeZoneIdentifier: "Europe/Madrid"
            ),
            requiresProForManualActivation: true,
            priority: 10,
            eventNameKey: "settings_theme_halloween_event_name",
            eventDescriptionKey: "settings_theme_halloween_event_description",
            eventBannerAssetName: "SeasonalThemeEventBanner",
            eventDetailArtworkAssetName: "SeasonalThemeEventArtwork",
            monetization: nil
        )
    ]

    static func definition(for id: SeasonalThemeID) -> SeasonalThemeDefinition? {
        definitions.first { $0.id == id }
    }
}

enum SeasonalThemeResolver {
    static func activeScheduledTheme(
        at clock: SeasonalThemeClock,
        catalog: [SeasonalThemeDefinition] = SeasonalThemeCatalog.definitions
    ) -> SeasonalThemeID? {
        catalog
            .filter { !$0.isBase }
            .filter { $0.schedule?.availability(at: clock.now, using: clock) == .active }
            .sorted { lhs, rhs in
                if lhs.priority == rhs.priority { return lhs.version > rhs.version }
                return lhs.priority > rhs.priority
            }
            .first?
            .id
    }

    static func resolve(
        isPro: Bool,
        selection: SeasonalThemeSelection,
        eventPreference: SeasonalEventThemePreference = .askEachEvent,
        eventDecision: SeasonalEventThemeDecision? = nil,
        at clock: SeasonalThemeClock,
        catalog: [SeasonalThemeDefinition] = SeasonalThemeCatalog.definitions
    ) -> SeasonalThemeID {
        let scheduledTheme = activeScheduledTheme(at: clock, catalog: catalog)
        let regularAppearance: SeasonalThemeID
        switch selection {
        case .base, .automatic:
            regularAppearance = .base
        case .manual(let id):
            guard let definition = catalog.first(where: { $0.id == id }),
                  !definition.requiresProForManualActivation || isPro else {
                regularAppearance = .base
                break
            }
            if let schedule = definition.schedule,
               schedule.availability(at: clock.now, using: clock) == .upcoming {
                // A future theme may be inspected, but never becomes the
                // effective theme before its window starts.
                regularAppearance = .base
            } else {
                regularAppearance = id
            }
        }

        // A deliberately selected Premium appearance remains the user's
        // regular appearance. Event automation is a temporary layer on top.
        if case .manual(let selectedID) = selection,
           selectedID != .base,
           regularAppearance == selectedID {
            return selectedID
        }

        guard let scheduledTheme,
              eventPreference != .never else {
            return regularAppearance
        }

        switch eventDecision {
        case .accepted:
            return scheduledTheme
        case .declined, .dismissed:
            return regularAppearance
        case nil:
            return eventPreference == .automatic ? scheduledTheme : regularAppearance
        }
    }

    static func canManuallyActivate(
        isPro: Bool,
        themeID: SeasonalThemeID,
        at clock: SeasonalThemeClock,
        catalog: [SeasonalThemeDefinition] = SeasonalThemeCatalog.definitions
    ) -> Bool {
        if themeID == .base { return true }
        guard isPro, let definition = catalog.first(where: { $0.id == themeID }) else { return false }
        guard let schedule = definition.schedule else { return true }
        return schedule.availability(at: clock.now, using: clock) != .upcoming
    }
}

nonisolated private final class NotificationObserverTokenStore: @unchecked Sendable {
    private let lock = NSLock()
    private var tokens: [NSObjectProtocol] = []

    func append(_ token: NSObjectProtocol) {
        lock.lock()
        defer { lock.unlock() }
        tokens.append(token)
    }

    func removeAll() {
        lock.lock()
        let currentTokens = tokens
        tokens.removeAll()
        lock.unlock()
        currentTokens.forEach(NotificationCenter.default.removeObserver)
    }
}

final class SeasonalThemeCoordinator: ObservableObject {
    static let shared = SeasonalThemeCoordinator()

    @Published private(set) var activeThemeID: SeasonalThemeID = .base
    @Published private(set) var activeScheduledThemeID: SeasonalThemeID?
    @Published private(set) var activeEventOccurrenceID: String?
    @Published private(set) var selection: SeasonalThemeSelection
    @Published private(set) var eventThemePreference: SeasonalEventThemePreference = .askEachEvent
    @Published private(set) var eventDecisions: [String: SeasonalEventThemeDecision] = [:]
    @Published private(set) var isReducingDecorativeEffects: Bool
    @Published private(set) var isPro: Bool = false
    @Published private(set) var hasResolvedEntitlement = false
    @Published private(set) var isSoundscapeEnabled: Bool
#if DEBUG
#if targetEnvironment(simulator)
    /// A simulator-only override used to inspect any catalog theme without
    /// changing the Free/Pro or date-based production rules.
    @Published private(set) var debugPreviewThemeID: SeasonalThemeID?
#endif
#endif

    private let selectionKey = "shield.theme.selection"
    private let selectedThemeKey = "shield.theme.selectedID"
    private let soundscapeEnabledKey = "shield.theme.halloween.soundscapeEnabled"
    private let eventPreferenceKey = "shield.theme.eventPreference"
    private let eventDecisionsKey = "shield.theme.eventDecisions"
    private let eventInvitationShownKey = "shield.theme.eventInvitationShown"
    private let eventMigrationVersionKey = "shield.theme.eventMigrationVersion"
    private let reduceDecorativeEffectsKey = "shield.theme.reduceDecorativeEffects"
    private let eventMigrationVersion = 1
#if DEBUG
#if targetEnvironment(simulator)
    private let debugPreviewThemeKey = "shield.theme.debugPreviewID"
#endif
#endif
    private let userDefaults: UserDefaults
    private let systemTimeObservers = NotificationObserverTokenStore()
    private let soundscape = SeasonalThemeSoundscape()
    private var isSceneActive = false
    private var scheduleRefreshTask: Task<Void, Never>?
    private var eventInvitationsShown: Set<String>
    private var lastEvaluationDate = Date()
    private var lastEvaluationTimeZone = TimeZone.autoupdatingCurrent

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        let hasPersistedSelection = userDefaults.data(forKey: selectionKey) != nil
            || userDefaults.string(forKey: selectedThemeKey) != nil
        if let data = userDefaults.data(forKey: selectionKey),
           let decoded = try? JSONDecoder().decode(SeasonalThemeSelection.self, from: data) {
            selection = decoded
        } else if let rawValue = userDefaults.string(forKey: selectedThemeKey),
                  let id = SeasonalThemeID(rawValue: rawValue) {
            selection = .manual(id)
        } else {
            // Without saved evidence of consent, a new or legacy installation
            // keeps the regular appearance and asks about each event.
            selection = .base
        }
        if let rawPreference = userDefaults.string(forKey: eventPreferenceKey),
           let preference = SeasonalEventThemePreference(rawValue: rawPreference) {
            eventThemePreference = preference
        }
        if let data = userDefaults.data(forKey: eventDecisionsKey),
           let decoded = try? JSONDecoder().decode([String: SeasonalEventThemeDecision].self, from: data) {
            eventDecisions = decoded
        }
        eventInvitationsShown = Set(userDefaults.stringArray(forKey: eventInvitationShownKey) ?? [])
        isReducingDecorativeEffects = userDefaults.bool(forKey: reduceDecorativeEffectsKey)
        if userDefaults.object(forKey: soundscapeEnabledKey) == nil {
            isSoundscapeEnabled = false
        } else {
            isSoundscapeEnabled = userDefaults.bool(forKey: soundscapeEnabledKey)
        }
#if DEBUG
#if targetEnvironment(simulator)
        if let rawValue = userDefaults.string(forKey: debugPreviewThemeKey) {
            debugPreviewThemeID = SeasonalThemeID(rawValue: rawValue)
        } else {
            debugPreviewThemeID = nil
        }
#endif
#endif

        migrateEventPreferenceIfNeeded(hasPersistedSelection: hasPersistedSelection)

        for notification in [
            NSNotification.Name.NSSystemTimeZoneDidChange,
            UIApplication.significantTimeChangeNotification
        ] {
            let observer = NotificationCenter.default.addObserver(
                forName: notification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.refresh()
                }
            }
            systemTimeObservers.append(observer)
        }

        refresh(hasResolvedEntitlement: false)
    }

    deinit {
        scheduleRefreshTask?.cancel()
        systemTimeObservers.removeAll()
        let soundscape = soundscape
        Task { await soundscape.stop() }
    }

    var definitions: [SeasonalThemeDefinition] { SeasonalThemeCatalog.definitions }

    var shouldShowEventInvitation: Bool {
        guard eventThemePreference == .askEachEvent,
              let occurrenceID = activeEventOccurrenceID,
              eventDecisions[occurrenceID] == nil else {
            return false
        }
        return !eventInvitationsShown.contains(occurrenceID)
    }

    func occurrenceID(for themeID: SeasonalThemeID, clock: SeasonalThemeClock = SeasonalThemeClock()) -> String? {
        guard let definition = SeasonalThemeCatalog.definition(for: themeID),
              let schedule = definition.schedule,
              let bounds = schedule.bounds(using: clock) else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        switch schedule.policy {
        case .deviceLocalCalendar:
            calendar.timeZone = clock.timeZone
        case .fixedTimeZone(let identifier):
            calendar.timeZone = TimeZone(identifier: identifier) ?? clock.timeZone
        case .absoluteUTC:
            calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? clock.timeZone
        }
        let year = schedule.start.year ?? calendar.component(.year, from: bounds.start)
        return "\(themeID.rawValue)-\(year)"
    }

    private func migrateEventPreferenceIfNeeded(hasPersistedSelection: Bool) {
        guard userDefaults.integer(forKey: eventMigrationVersionKey) < eventMigrationVersion else {
            if let rawPreference = userDefaults.string(forKey: eventPreferenceKey),
               let preference = SeasonalEventThemePreference(rawValue: rawPreference) {
                eventThemePreference = preference
            }
            return
        }

        if userDefaults.string(forKey: eventPreferenceKey) == nil {
            if !hasPersistedSelection {
                eventThemePreference = .askEachEvent
            } else {
                switch selection {
                case .automatic:
                    // This value was persisted only when the user chose the
                    // old Automatic control, so it is verifiable consent.
                    eventThemePreference = .automatic
                case .base:
                    // Preserve an explicit previous opt-out across the change.
                    eventThemePreference = .never
                case .manual:
                    eventThemePreference = .askEachEvent
                }
            }
        }

        userDefaults.set(eventThemePreference.rawValue, forKey: eventPreferenceKey)
        userDefaults.set(eventMigrationVersion, forKey: eventMigrationVersionKey)
    }

    private func persistEventDecisions() {
        if let data = try? JSONEncoder().encode(eventDecisions) {
            userDefaults.set(data, forKey: eventDecisionsKey)
        }
    }

    private func recordDecision(_ decision: SeasonalEventThemeDecision, for occurrenceID: String) {
        eventDecisions[occurrenceID] = decision
        persistEventDecisions()
    }

    func markEventInvitationPresented() {
        guard shouldShowEventInvitation, let occurrenceID = activeEventOccurrenceID else { return }
        eventInvitationsShown.insert(occurrenceID)
        userDefaults.set(eventInvitationsShown.sorted(), forKey: eventInvitationShownKey)
        AppState.trackEvent("theme_event_offer_shown", properties: ["event_id": occurrenceID])
    }

    func setEventThemePreference(_ preference: SeasonalEventThemePreference) {
        guard eventThemePreference != preference else { return }
        eventThemePreference = preference
        userDefaults.set(preference.rawValue, forKey: eventPreferenceKey)
        if preference == .never, let occurrenceID = activeEventOccurrenceID {
            recordDecision(.declined, for: occurrenceID)
        }
        AppState.trackEvent("theme_event_preference_changed", properties: ["mode": preference.rawValue])
        refresh(now: lastEvaluationDate, timeZone: lastEvaluationTimeZone)
    }

    func setReduceDecorativeEffects(_ enabled: Bool) {
        guard isReducingDecorativeEffects != enabled else { return }
        isReducingDecorativeEffects = enabled
        userDefaults.set(enabled, forKey: reduceDecorativeEffectsKey)
        updateSoundscape()
    }

    @discardableResult
    func acceptCurrentEventTheme() -> Bool {
        guard eventThemePreference != .never,
              let themeID = activeScheduledThemeID,
              let occurrenceID = activeEventOccurrenceID else { return false }
        recordDecision(.accepted, for: occurrenceID)
        AppState.trackEvent("theme_event_accepted", properties: ["event_id": occurrenceID])
        refresh(now: lastEvaluationDate, timeZone: lastEvaluationTimeZone)
        return activeThemeID == themeID
    }

    func declineCurrentEventTheme() {
        guard let occurrenceID = activeEventOccurrenceID else { return }
        if case .manual(let themeID) = selection, themeID == activeScheduledThemeID {
            // The legacy format has no recoverable appearance beneath this
            // manually selected event theme, so an explicit return uses the
            // free classic appearance as the safe fallback.
            selection = .base
            persistSelection()
        }
        recordDecision(.declined, for: occurrenceID)
        AppState.trackEvent("theme_event_declined", properties: ["event_id": occurrenceID])
        refresh(now: lastEvaluationDate, timeZone: lastEvaluationTimeZone)
    }

    func dismissCurrentEventInvitation() {
        guard let occurrenceID = activeEventOccurrenceID else { return }
        recordDecision(.dismissed, for: occurrenceID)
        AppState.trackEvent("theme_event_dismissed", properties: ["event_id": occurrenceID])
        refresh(now: lastEvaluationDate, timeZone: lastEvaluationTimeZone)
    }

    func canManuallyActivate(
        _ id: SeasonalThemeID,
        clock: SeasonalThemeClock = SeasonalThemeClock()
    ) -> Bool {
        SeasonalThemeResolver.canManuallyActivate(
            isPro: isPro,
            themeID: id,
            at: clock
        )
    }

    func refresh(
        now: Date = Date(),
        timeZone: TimeZone = .autoupdatingCurrent,
        isPro: Bool? = nil,
        hasResolvedEntitlement: Bool? = nil
    ) {
        lastEvaluationDate = now
        lastEvaluationTimeZone = timeZone
        if let isPro { self.isPro = isPro }
        if let hasResolvedEntitlement {
            self.hasResolvedEntitlement = hasResolvedEntitlement
        } else if isPro != nil {
            // Direct callers that supply a definitive access state (for
            // example isolated coordinator tests) are considered resolved.
            self.hasResolvedEntitlement = true
        }
        activeScheduledThemeID = SeasonalThemeResolver.activeScheduledTheme(
            at: SeasonalThemeClock(now: now, timeZone: timeZone)
        )
        activeEventOccurrenceID = activeScheduledThemeID.flatMap {
            occurrenceID(for: $0, clock: SeasonalThemeClock(now: now, timeZone: timeZone))
        }
        if case .manual(let themeID) = selection,
           themeID == activeScheduledThemeID,
           let occurrenceID = activeEventOccurrenceID,
           eventDecisions[occurrenceID] == nil {
            // Use the clock supplied to refresh. Migration runs during init,
            // before deterministic callers can provide their event date.
            // A legacy manual selection matching the active event is consent
            // for that occurrence and should not trigger a duplicate prompt.
            recordDecision(.accepted, for: occurrenceID)
        }
#if DEBUG
#if targetEnvironment(simulator)
        if let debugPreviewThemeID {
            userDefaults.set(false, forKey: "shield.theme.manualIconOverride")
            apply(themeID: debugPreviewThemeID)
            updateSoundscape()
            return
        }
#endif
#if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-theme-halloween") {
            userDefaults.set(false, forKey: "shield.theme.manualIconOverride")
            apply(themeID: .halloween2026)
            updateSoundscape()
            return
        }
#endif
#endif
        let next = SeasonalThemeResolver.resolve(
            isPro: self.isPro,
            selection: selection,
            eventPreference: eventThemePreference,
            eventDecision: activeEventOccurrenceID.flatMap { eventDecisions[$0] },
            at: SeasonalThemeClock(now: now, timeZone: timeZone)
        )
        guard next != activeThemeID else {
            ShieldTheme.setActiveTheme(next)
            updateSoundscape()
            scheduleNextThemeBoundaryRefresh(now: now, timeZone: timeZone)
            return
        }
        let previous = activeThemeID
        activeThemeID = next
        ShieldTheme.setActiveTheme(next)
        UserDefaults(suiteName: ShieldWidgetSnapshotStore.appGroupIdentifier)?
            .set(next.rawValue, forKey: "maskid.shared.activeThemeID")
        WidgetCenter.shared.reloadAllTimelines()
        if next == activeScheduledThemeID, eventThemePreference == .automatic,
           activeEventOccurrenceID.flatMap({ eventDecisions[$0] }) == nil {
            AppState.trackEvent("theme_automatic_applied", properties: ["name": next.rawValue])
        } else if previous == activeScheduledThemeID, previous != next {
            AppState.trackEvent("theme_event_reverted", properties: ["event_id": previous.rawValue])
        }
        updateSoundscape()
        scheduleNextThemeBoundaryRefresh(now: now, timeZone: timeZone)
    }

    /// The base appearance is free, so seasonal icon synchronization no
    /// longer needs to wait for an entitlement lookup.
    var shouldDeferSeasonalIconUntilEntitlementResolves: Bool {
        false
    }

    /// Keeps the ambient audio tied to the app's foreground state. Sound is
    /// intentionally opt-in and is never required to understand the UI.
    func setSceneActive(_ active: Bool) {
        isSceneActive = active
        if active {
            refresh()
        } else {
            scheduleRefreshTask?.cancel()
            scheduleRefreshTask = nil
        }
        updateSoundscape()
    }

    private func scheduleNextThemeBoundaryRefresh(now: Date, timeZone: TimeZone) {
        scheduleRefreshTask?.cancel()
        scheduleRefreshTask = nil
        guard isSceneActive else { return }

        let clock = SeasonalThemeClock(now: now, timeZone: timeZone)
        let upcomingBoundaries = SeasonalThemeCatalog.definitions
            .compactMap(\.schedule)
            .compactMap { $0.bounds(using: clock) }
            .flatMap { [$0.start, $0.end] }
            .filter { $0 > now }
        guard let nextBoundary = upcomingBoundaries.min() else { return }

        let delay = max(0.05, nextBoundary.timeIntervalSince(now))
        let nanoseconds = UInt64(min(delay, 86_400) * 1_000_000_000)
        scheduleRefreshTask = Task { @MainActor [weak self] in
            do {
                try await Task.sleep(nanoseconds: nanoseconds)
            } catch {
                return
            }
            guard let self, !Task.isCancelled else { return }
            self.refresh()
        }
    }

    func setSoundscapeEnabled(_ enabled: Bool) {
        guard isSoundscapeEnabled != enabled else { return }
        isSoundscapeEnabled = enabled
        userDefaults.set(enabled, forKey: soundscapeEnabledKey)
        updateSoundscape()
    }

    private func updateSoundscape() {
        guard isSceneActive,
              isSoundscapeEnabled,
              !isReducingDecorativeEffects,
              activeThemeID == .halloween2026 else {
            Task { await soundscape.stop() }
            return
        }
        Task { await soundscape.start() }
    }

#if DEBUG
#if targetEnvironment(simulator)
    /// Applies a temporary theme override for simulator inspection.
    /// Passing nil restores the real schedule and Free/Pro selection rules.
    func setDebugPreviewTheme(_ themeID: SeasonalThemeID?) {
        debugPreviewThemeID = themeID
        if let themeID {
            userDefaults.set(themeID.rawValue, forKey: debugPreviewThemeKey)
        } else {
            userDefaults.removeObject(forKey: debugPreviewThemeKey)
        }
        refresh(isPro: isPro)
    }
#endif
#endif

    func availability(for id: SeasonalThemeID, clock: SeasonalThemeClock = SeasonalThemeClock()) -> SeasonalThemeAvailability {
        guard let definition = SeasonalThemeCatalog.definition(for: id) else { return .archived }
        guard let schedule = definition.schedule else { return .base }
        return schedule.availability(at: clock.now, using: clock)
    }

    @discardableResult
    func select(_ next: SeasonalThemeSelection) -> Bool {
        switch next {
        case .automatic:
            setEventThemePreference(.automatic)
            return true
        case .base, .manual(.base):
            selection = .base
            persistSelection()
            if let occurrenceID = activeEventOccurrenceID {
                recordDecision(.declined, for: occurrenceID)
                AppState.trackEvent("theme_event_declined", properties: ["event_id": occurrenceID])
            }
            refresh(now: lastEvaluationDate, timeZone: lastEvaluationTimeZone)
            return true
        default:
            break
        }
        guard isPro else {
            if case .manual(let id) = next { SeasonalThemeCoordinator.recordLockedThemeTap(id) }
            return false
        }
        if case .manual(let id) = next, !canManuallyActivate(id) {
            AppState.trackEvent("theme_activation_started", properties: [
                "name": id.rawValue,
                "mode": "scheduled"
            ])
            return false
        }
        selection = next
        persistSelection()
        if case .manual(let id) = next,
           id == activeScheduledThemeID,
           let occurrenceID = activeEventOccurrenceID {
            recordDecision(.accepted, for: occurrenceID)
        }
        AppState.trackEvent("theme_activation_completed", properties: [
            "name": selection.analyticsName,
            "mode": selection.analyticsMode
        ])
        refresh(now: lastEvaluationDate, timeZone: lastEvaluationTimeZone)
        return true
    }

    private func persistSelection() {
        if let data = try? JSONEncoder().encode(selection) {
            userDefaults.set(data, forKey: selectionKey)
        }
        if case .manual(let id) = selection {
            userDefaults.set(id.rawValue, forKey: selectedThemeKey)
        } else {
            userDefaults.removeObject(forKey: selectedThemeKey)
        }
    }

    private func apply(themeID: SeasonalThemeID) {
        let previous = activeThemeID
        activeThemeID = themeID
        ShieldTheme.setActiveTheme(themeID)
        UserDefaults(suiteName: ShieldWidgetSnapshotStore.appGroupIdentifier)?
            .set(themeID.rawValue, forKey: "maskid.shared.activeThemeID")
        WidgetCenter.shared.reloadAllTimelines()
        guard previous != themeID else { return }
        AppState.trackEvent(
            "theme_automatic_applied",
            properties: ["name": themeID.rawValue, "from_step": previous.rawValue]
        )
        updateSoundscape()
    }

    private static func recordLockedThemeTap(_ id: SeasonalThemeID) {
        PremiumManager.recordFeatureGate(.seasonalThemes, trigger: .styleLocked)
        AppState.trackEvent("theme_activation_started", properties: ["name": id.rawValue, "mode": "locked"])
    }
}

private extension SeasonalThemeSelection {
    var analyticsMode: String {
        switch self {
        case .automatic: "automatic"
        case .manual: "manual"
        case .base: "base"
        }
    }

    var analyticsName: String {
        switch self {
        case .automatic: "automatic"
        case .manual(let id): id.rawValue
        case .base: SeasonalThemeID.base.rawValue
        }
    }
}

/// Small, generated Halloween stingers keep the theme self-contained and
/// avoid shipping a large audio bundle. They use the ambient audio category,
/// respect the mute switch, mix with other audio, and only run when the user
/// explicitly enables them from the theme settings.
private actor SeasonalThemeSoundscape {
    private var playbackTask: Task<Void, Never>?
    private var player: AVAudioPlayer?

    func start() {
        guard playbackTask == nil else { return }
        playbackTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(7))
            while !Task.isCancelled {
                await self?.playRandomStinger()
                let delay = UInt64(Double.random(in: 16...30) * 1_000_000_000)
                try? await Task.sleep(nanoseconds: delay)
            }
        }
    }

    func stop() {
        playbackTask?.cancel()
        playbackTask = nil
        player?.stop()
        player = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func playRandomStinger() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.ambient, options: [.mixWithOthers])
            try session.setActive(true)
            player = try AVAudioPlayer(data: HalloweenSoundData.makeRandomStinger())
            player?.volume = 0.16
            player?.prepareToPlay()
            player?.play()
        } catch {
            // Audio is decorative. A device without an available audio
            // session must never affect the theme or the document workflow.
        }
    }
}

nonisolated private enum HalloweenSoundData {
    static func makeRandomStinger() -> Data {
        let sampleRate = 22_050
        let duration = Double.random(in: 0.8...1.5)
        let frameCount = Int(Double(sampleRate) * duration)
        let style = Int.random(in: 0..<3)
        var samples = [Int16]()
        samples.reserveCapacity(frameCount)

        for frame in 0..<frameCount {
            let time = Double(frame) / Double(sampleRate)
            let progress = time / duration
            let envelope = min(1, time * 16) * max(0, 1 - progress) * max(0, 1 - progress)
            let value: Double

            switch style {
            case 0: // Low, haunted pulse with a breath of filtered noise.
                let frequency = 92 + 24 * sin(time * 1.4)
                let pulse = sin(2 * .pi * frequency * time) * 0.62
                let harmonic = sin(2 * .pi * frequency * 1.97 * time) * 0.18
                let noise = Double.random(in: -1...1) * 0.07
                value = (pulse + harmonic + noise) * envelope
            case 1: // A soft bell-like chime.
                let fundamental = sin(2 * .pi * 392 * time)
                let fifth = sin(2 * .pi * 587.33 * time) * 0.33
                let octave = sin(2 * .pi * 784 * time) * 0.16
                value = (fundamental + fifth + octave) * envelope * 0.42
            default: // Creak: descending partials plus a granular edge.
                let frequency = 240 - 160 * progress
                let saw = ((time * frequency).truncatingRemainder(dividingBy: 1) * 2) - 1
                let wobble = sin(2 * .pi * 3.2 * time) * 0.16
                value = (saw * 0.28 + wobble + Double.random(in: -1...1) * 0.035) * envelope
            }

            let clipped = max(-1, min(1, value * 0.55))
            samples.append(Int16(clipped * Double(Int16.max)))
        }

        var data = Data()
        data.append(contentsOf: Array("RIFF".utf8))
        append(UInt32(36 + samples.count * 2), to: &data)
        data.append(contentsOf: Array("WAVE".utf8))
        data.append(contentsOf: Array("fmt ".utf8))
        append(UInt32(16), to: &data)
        append(UInt16(1), to: &data)
        append(UInt16(1), to: &data)
        append(UInt32(sampleRate), to: &data)
        append(UInt32(sampleRate * 2), to: &data)
        append(UInt16(2), to: &data)
        append(UInt16(16), to: &data)
        data.append(contentsOf: Array("data".utf8))
        append(UInt32(samples.count * 2), to: &data)
        for sample in samples {
            append(sample, to: &data)
        }
        return data
    }

    private static func append<T: FixedWidthInteger>(_ value: T, to data: inout Data) {
        var littleEndianValue = value.littleEndian
        Swift.withUnsafeBytes(of: &littleEndianValue) { rawBuffer in
            data.append(contentsOf: rawBuffer)
        }
    }
}

struct SeasonalThemeAmbientLayer: View {
    @EnvironmentObject private var coordinator: SeasonalThemeCoordinator
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        if coordinator.activeThemeID == .halloween2026 {
            VStack(spacing: 0) {
                // A single restrained blood-red edge keeps the theme present
                // on lock, settings, editor and onboarding without placing
                // decorative content over controls.
                LinearGradient(
                    colors: [
                        ShieldTheme.halloweenBlood.opacity(reduceTransparency ? 0.18 : 0.42),
                        ShieldTheme.halloweenPumpkin.opacity(reduceTransparency ? 0.10 : 0.30),
                        .clear
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .frame(height: 3)
                Spacer(minLength: 0)
            }
            .ignoresSafeArea(edges: .top)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}

/// Full-screen seasonal art direction shared by every managed-theme surface.
/// The artwork stays behind the UI, is hidden from VoiceOver, and is removed
/// when transparency reduction is enabled so the theme never competes with
/// controls or document content.
struct SeasonalThemeBackdrop: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        ZStack {
            ShieldTheme.pageBackground(scheme)

            if ShieldTheme.activeThemeID == .halloween2026,
               scheme == .dark,
               !reduceTransparency {
                GeometryReader { geo in
                    Image("SeasonalThemeBackdrop")
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()
                        .opacity(0.88)
                        .overlay {
                            LinearGradient(
                                colors: [
                                    Color(hex: "09050F").opacity(0.15),
                                    .clear,
                                    Color(hex: "100A14").opacity(0.65)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        }
                }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// The active theme's visual stage for the library. It is deliberately behind
/// the app content and fades before the first interactive card, so the art
/// adds identity without reducing text contrast or changing hit regions.
struct SeasonalThemeHomeBackdrop: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        ZStack(alignment: .top) {
            if !reduceTransparency {
                RadialGradient(
                    colors: [
                        ShieldTheme.halloweenPumpkin.opacity(scheme == .dark ? 0.18 : 0.10),
                        Color.clear
                    ],
                    center: .topTrailing,
                    startRadius: 8,
                    endRadius: 260
                )
                .frame(height: 300)

                SeasonalThemeHomeWeb()
                    .frame(width: 140, height: 110)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.trailing, 4)
                    .opacity(scheme == .dark ? 0.30 : 0.16)
            }
        }
        .frame(height: 290)
        .allowsHitTesting(false)
    }
}

private struct SeasonalThemeHomeWeb: View {
    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width, y: 0)
            let radius = min(size.width, size.height) * 0.92
            var web = Path()
            for spoke in 0..<7 {
                let angle = Double(spoke) * .pi / 3.5
                web.move(to: center)
                web.addLine(to: CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius))
            }
            for ring in 1...4 {
                web.addArc(
                    center: center,
                    radius: radius * CGFloat(ring) / 4,
                    startAngle: .degrees(90),
                    endAngle: .degrees(180),
                    clockwise: false
                )
            }
            context.stroke(
                web,
                with: .color(ShieldTheme.halloweenMoon),
                style: StrokeStyle(lineWidth: 1, lineCap: .round)
            )
        }
        .accessibilityHidden(true)
    }
}

/// Small non-blocking banner used when a seasonal theme changes. It makes the
/// transition legible without forcing a navigation or presenting a modal.
struct SeasonalThemeChangeOverlay: View {
    let themeID: SeasonalThemeID

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme
    @Environment(\.reduceDecorativeEffects) private var reduceDecorativeEffects
    @State private var isVisible = false

    private var shouldReduceMotion: Bool { reduceMotion || reduceDecorativeEffects }

    var body: some View {
        HStack(spacing: ShieldTheme.s3) {
            themeID.icon.image
                .resizable()
                .scaledToFit()
                .frame(width: 30, height: 30)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(themeID.title(language: LanguageManager.shared.current))
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(ShieldTheme.primary(scheme))
                Text(LanguageManager.shared.settings("settings_theme_applied"))
                    .font(.caption)
                    .foregroundStyle(ShieldTheme.secondary(scheme))
            }

            Spacer(minLength: 0)
            Image(systemName: themeID.isSeasonal ? "sparkles" : "checkmark.circle.fill")
                .foregroundStyle(ShieldTheme.accentColor(scheme))
        }
        .padding(.horizontal, ShieldTheme.s4)
        .padding(.vertical, ShieldTheme.s3)
        .frame(maxWidth: 360)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: ShieldTheme.rLG, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: ShieldTheme.rLG, style: .continuous)
                .stroke(ShieldTheme.accentStroke(scheme), lineWidth: 0.8)
        }
        .shadow(color: ShieldTheme.accent(scheme).opacity(0.24), radius: 16, y: 8)
        .opacity(isVisible ? 1 : 0)
        .offset(y: isVisible || shouldReduceMotion ? 0 : -12)
        .animation(shouldReduceMotion ? nil : ShieldMotion.navigation, value: isVisible)
        .onAppear { isVisible = true }
        .accessibilityElement(children: .combine)
    }
}

/// Theme-aware loading affordance used by shared buttons and state screens.
/// Halloween gets a moon/ember treatment; other themes retain the native
/// spinner so the seasonal system remains additive rather than intrusive.
struct SeasonalThemeLoadingIndicator: View {
    var size: CGFloat = 18
    var color: Color? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme
    @Environment(\.reduceDecorativeEffects) private var reduceDecorativeEffects
    @State private var isAnimating = false

    private var shouldReduceMotion: Bool { reduceMotion || reduceDecorativeEffects }

    var body: some View {
        if ShieldTheme.activeThemeID == .halloween2026 {
            ZStack {
                Circle()
                    .stroke(ShieldTheme.accentColor(scheme).opacity(0.24), lineWidth: max(1.5, size * 0.10))
                Image(systemName: "moon.stars.fill")
                    .font(.system(size: size * 0.46, weight: .bold))
                    .foregroundStyle(color ?? ShieldTheme.accentColor(scheme))
                    .scaleEffect(isAnimating ? 1.08 : 0.9)
                    .rotationEffect(.degrees(isAnimating ? 7 : -7))
            }
            .frame(width: size, height: size)
            .animation(
                shouldReduceMotion ? nil : .easeInOut(duration: 0.9).repeatForever(autoreverses: true),
                value: isAnimating
            )
            .onAppear {
                guard !shouldReduceMotion else { return }
                isAnimating = true
            }
            .accessibilityHidden(true)
        } else {
            ProgressView()
                .controlSize(size <= 18 ? .small : .regular)
                .tint(color ?? ShieldTheme.accentColor(scheme))
                .accessibilityHidden(true)
        }
    }
}

/// Light-mode adaptive colors

extension ShieldTheme {
    /// Spacing inside a root view that already respects the top safe area.
    /// Do not add `safeAreaInsets.top` again: SwiftUI has already positioned
    /// the view below the status bar / Dynamic Island.
    static let topChromePadding: CGFloat = 10
    static let topChromeBottomSpacing: CGFloat = 10
    static func accent(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? accentStrong : accent
    }
    static func accentDim(_ scheme: ColorScheme) -> Color {
        highlight.opacity(scheme == .dark ? 0.18 : 0.36)
    }
    static func accentStroke(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? accent.opacity(0.34) : accent.opacity(0.56)
    }
    static func background(_ scheme: ColorScheme) -> Color {
        if activeThemeID == .halloween2026 {
            return scheme == .dark ? surface1 : Color(hex: "F7EFE7")
        }
        return scheme == .dark ? surface1 : Color(hex: "DCEBE2")
    }
    static func cardBackground(_ scheme: ColorScheme) -> Color {
        if activeThemeID == .halloween2026 {
            return scheme == .dark ? surface2 : Color(hex: "FFFBF7")
        }
        return scheme == .dark ? surface2 : Color.white
    }
    static func rowBackground(_ scheme: ColorScheme) -> Color {
        if activeThemeID == .halloween2026 {
            return scheme == .dark ? surface3 : Color(hex: "F0E1D7")
        }
        return scheme == .dark ? surface3 : Color(hex: "D3E5DA")
    }
    static func line(_ scheme: ColorScheme) -> Color {
        if activeThemeID == .halloween2026 {
            return scheme == .dark ? surfaceLine : Color(hex: "5D334D").opacity(0.18)
        }
        return scheme == .dark ? surfaceLine : Color(hex: "17324A").opacity(0.22)
    }
    static func strongLine(_ scheme: ColorScheme) -> Color {
        if activeThemeID == .halloween2026 {
            return scheme == .dark ? surfaceLineStrong : Color(hex: "5D334D").opacity(0.30)
        }
        return scheme == .dark ? surfaceLineStrong : Color(hex: "17324A").opacity(0.50)
    }
    static func elevatedBackground(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? surface3 : Color(hex: "F7FBF9")
    }
    static func selectedBackground(_ scheme: ColorScheme) -> Color {
        highlight.opacity(scheme == .dark ? 0.18 : 0.28)
    }
    static func successBackground(_ scheme: ColorScheme) -> Color {
        success.opacity(scheme == .dark ? 0.16 : 0.12)
    }
    static func warningBackground(_ scheme: ColorScheme) -> Color {
        warning.opacity(scheme == .dark ? 0.18 : 0.13)
    }
    static func errorBackground(_ scheme: ColorScheme) -> Color {
        danger.opacity(scheme == .dark ? 0.18 : 0.12)
    }
    static func scrim(_ scheme: ColorScheme) -> Color {
        Color.black.opacity(scheme == .dark ? 0.58 : 0.34)
    }
    static func primary(_ scheme: ColorScheme) -> Color {
        if activeThemeID == .halloween2026 {
            return scheme == .dark ? textPrimary : Color(hex: "241229")
        }
        return scheme == .dark ? textPrimary : Color(hex: "17324A")
    }
    static func secondary(_ scheme: ColorScheme) -> Color {
        if activeThemeID == .halloween2026 {
            return scheme == .dark ? textSecondary : Color(hex: "241229").opacity(0.78)
        }
        return scheme == .dark ? textSecondary : Color(hex: "3A5466")
    }
    static func tertiary(_ scheme: ColorScheme) -> Color {
        if activeThemeID == .halloween2026 {
            return scheme == .dark ? textTertiary : Color(hex: "241229").opacity(0.70)
        }
        return scheme == .dark ? textTertiary : Color(hex: "446071")
    }
    static func accentColor(_ scheme: ColorScheme) -> Color {
        if activeThemeID == .halloween2026 {
            return scheme == .dark ? accentStrong : Color(hex: "A83F00")
        }
        return scheme == .dark ? accent : Color(hex: "2B46B8")
    }
    static func pageBackground(_ scheme: ColorScheme) -> Color {
        if activeThemeID == .halloween2026 {
            return scheme == .dark ? surface0 : Color(hex: "F4E9E1")
        }
        return scheme == .dark ? surface0 : Color(hex: "DCEBE2")
    }
    static func quaternary(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? textQuaternary : Color(hex: "17324A").opacity(0.34)
    }

    /// The printed edge of cards, tabs and controls.
    static func outline(_ scheme: ColorScheme) -> Color {
        if activeThemeID == .halloween2026 {
            return scheme == .dark ? Color(hex: "FFD6B0").opacity(0.55) : Color(hex: "5D334D")
        }
        return scheme == .dark ? Color(hex: "CFE5D9") : Color(hex: "17324A")
    }
    /// The pattern printed behind a document, like the one on official paper.
    static func guilloche(_ scheme: ColorScheme) -> Color {
        if activeThemeID == .halloween2026 { return halloweenPumpkin.opacity(scheme == .dark ? 0.22 : 0.30) }
        return scheme == .dark ? Color(hex: "2F5C4A") : Color(hex: "7FAE97").opacity(0.55)
    }
    /// Each tool's folder tab has its own colour, the same in both appearances. Text on it is `onTab`.
    static func tab(_ index: Int) -> Color {
        let base = ["F3C63F", "F2AEB9", "9CCBE6", "A9D7A4"]
        let halloween = ["F9A35B", "D3B0E8", "FFD6A0", "B9DC7A"]
        return Color(hex: (activeThemeID == .halloween2026 ? halloween : base)[index % 4])
    }
    static var onTab: Color { Color(hex: "17324A") }

    /// Full-screen "premium" backdrop used by Paywall and post-value
    /// onboarding surfaces. In dark mode it keeps the deep privacy-navy
    /// identity; in light mode it becomes a soft, readable gradient so the
    /// surface no longer "ignores" the appearance setting.
    static func premiumBackground(_ scheme: ColorScheme) -> [Color] {
        scheme == .dark
            ? [surface0, surface2]
            : [Color(hex: "DCEBE2"), Color.white]
    }

    /// Selection/affordance highlight for canvas overlays. Yellow reads
    /// clearly over the dark render surface; a deeper amber keeps contrast
    /// in light mode where documents render on white.
    static func selection(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: "FFD60A") : Color(hex: "B8860B")
    }
}

// MARK: - Motion

enum ShieldMotion {
    static let fast: Double = 0.12
    static let standard: Double = 0.22
    static let contextual: Double = 0.36

    static let press = Animation.easeOut(duration: fast)
    static let state = Animation.smooth(duration: standard)
    static let navigation = Animation.spring(duration: contextual, bounce: 0.08)
}

// MARK: - Color(hex:)

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Typography (Dynamic Type aware)

/// Base sizes for the Shield type scale. These are the design's default
/// point sizes at the system's default content size category; `shieldFont`
/// scales them with the user's Dynamic Type preference.
enum ShieldTypeSize {
    static let micro: CGFloat = 9
    static let caption: CGFloat = 11
    static let captionMid: CGFloat = 12
    static let footnote: CGFloat = 13
    static let subheadline: CGFloat = 14
    static let callout: CGFloat = 15
    static let body: CGFloat = 16
    static let headline: CGFloat = 17
    static let title3: CGFloat = 20
    static let title2: CGFloat = 22
    static let title1: CGFloat = 28
    static let display: CGFloat = 34
}

/// Applies a fixed-layout font size as a Dynamic Type-aware token. The view
/// is re-evaluated when the user changes the system text size, keeping the
/// identical visual design at the default size while honoring accessibility
/// Large/Accessibility sizes. Canvas/output renderers must keep using
/// `.system(size:)` so exported documents never depend on device settings.
struct ShieldFontModifier: ViewModifier {
    @ScaledMetric(relativeTo: .body) private var dynamicSize: CGFloat = 14
    let size: CGFloat
    let weight: Font.Weight
    let design: Font.Design
    let isHeading: Bool

    init(size: CGFloat, weight: Font.Weight, design: Font.Design, isHeading: Bool = false) {
        let legibleSize = max(size, 10)
        _dynamicSize = ScaledMetric(
            wrappedValue: legibleSize,
            relativeTo: ShieldTypeSize.relativeStyle(for: legibleSize)
        )
        self.size = legibleSize
        self.weight = weight
        self.design = design
        self.isHeading = isHeading
    }

    func body(content: Content) -> some View {
        let resolvedDesign: Font.Design =
            ShieldTheme.activeThemeID == .halloween2026 && design == .default
                ? .rounded
                : design
        content.font(
            isHeading && ShieldTheme.activeThemeID == .base
                ? .custom("BricolageGrotesque-Bold", size: size, relativeTo: ShieldTypeSize.relativeStyle(for: size))
                : .system(size: dynamicSize, weight: weight, design: resolvedDesign))
    }
}

extension ShieldTypeSize {
    static func relativeStyle(for size: CGFloat) -> Font.TextStyle {
        switch size {
        case ..<12: .caption2
        case ..<14: .footnote
        case ..<16: .subheadline
        case ..<18: .body
        case ..<21: .headline
        case ..<24: .title3
        case ..<30: .title2
        default: .largeTitle
        }
    }
}

extension View {
    /// Substitutes the (non-scaling) `.system(size:weight:design:)` pattern
    /// with a Dynamic Type-aware equivalent.
    func shieldFont(
        _ size: CGFloat,
        weight: Font.Weight = .regular,
        design: Font.Design = .default
    ) -> some View {
        modifier(ShieldFontModifier(size: size, weight: weight, design: design))
    }

    /// Titles and names of tools, in the brand's own letter.
    func shieldHeading(_ size: CGFloat) -> some View {
        modifier(ShieldFontModifier(size: size, weight: .bold, design: .default, isHeading: true))
    }
}

// MARK: - View modifiers

struct ShieldCardStyle: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        content
            .background(
                reduceTransparency
                    ? ShieldTheme.elevatedBackground(scheme)
                    : ShieldTheme.cardBackground(scheme)
            )
            .overlay(
                RoundedRectangle(cornerRadius: ShieldTheme.rMD)
                    .stroke(
                        contrast == .increased
                            ? ShieldTheme.strongLine(scheme)
                            : ShieldTheme.line(scheme),
                        lineWidth: contrast == .increased ? 1 : 0.5
                    )
            )
            .clipShape(RoundedRectangle(cornerRadius: ShieldTheme.rMD))
            .shadow(
                color: Color.black.opacity(scheme == .dark ? 0.12 : 0.07),
                radius: 8,
                y: 3
            )
    }
}

extension View {
    func shieldCard() -> some View {
        modifier(ShieldCardStyle())
    }
}

// MARK: - URL helper

extension URL {
    func loadImage() -> UIImage? {
        SecureFileStore.shared.loadImage(from: self)
    }
}

extension View {
    /// Accent fill for a prominent button. The accent is bright, so its text is always dark.
    func accentFill(_ scheme: ColorScheme) -> some View {
        tint(ShieldTheme.accent(scheme)).foregroundStyle(ShieldTheme.accentText)
    }
}
