import Foundation
import Testing
@testable import Shield

@Suite("What's new and the update notice")
struct AppReleaseTests {
    private let defaults: UserDefaults

    init() throws {
        let name = "AppReleaseTests.\(UUID().uuidString)"
        defaults = try #require(UserDefaults(suiteName: name))
    }

    @Test("The installed version has three to five notes, with text in both languages")
    func installedVersionHasNotes() {
        let highlights = AppRelease.highlights()
        #expect((3...5).contains(highlights.count))
        for highlight in highlights {
            for part in ["title", "detail"] {
                for language in [AppLanguage.en, .es] {
                    let key = "\(highlight.id)_\(part)"
                    #expect(LanguageManager.shared.t(key, table: "SettingsInfo", language: language) != key)
                }
            }
        }
    }

    @Test("The notes come out once after updating, and never on a first installation")
    func notesComeOutOnce() {
        AppRelease.establishBaseline(previousVersion: "1.2.0", installed: "1.3.0", defaults: defaults)
        #expect(AppRelease.hasUnseenNotes(installed: "1.3.0", defaults: defaults))
        AppRelease.markNotesSeen(installed: "1.3.0", defaults: defaults)
        #expect(!AppRelease.hasUnseenNotes(installed: "1.3.0", defaults: defaults))
    }

    @Test("A first installation shows no notes and does not look for updates that day")
    func firstInstallationIsQuiet() {
        AppRelease.establishBaseline(previousVersion: nil, installed: "1.3.0", defaults: defaults)
        #expect(!AppRelease.hasUnseenNotes(installed: "1.3.0", defaults: defaults))
        #expect(!AppStoreUpdate.canCheck(defaults: defaults))
    }

    @Test("The App Store is asked once a day, and the same version is announced again after a week")
    func updateNoticePace() {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let day: TimeInterval = 24 * 60 * 60
        #expect(AppStoreUpdate.canCheck(now: start, defaults: defaults))
        AppStoreUpdate.markChecked(now: start, defaults: defaults)
        #expect(!AppStoreUpdate.canCheck(now: start + day - 1, defaults: defaults))
        #expect(AppStoreUpdate.canCheck(now: start + day, defaults: defaults))

        AppStoreUpdate.markReminded(about: "1.3.1", now: start, defaults: defaults)
        #expect(!AppStoreUpdate.canRemind(about: "1.3.1", now: start + 7 * day - 1, defaults: defaults))
        #expect(AppStoreUpdate.canRemind(about: "1.3.1", now: start + 7 * day, defaults: defaults))
        #expect(AppStoreUpdate.canRemind(about: "1.3.2", now: start + 1, defaults: defaults))
    }
}
