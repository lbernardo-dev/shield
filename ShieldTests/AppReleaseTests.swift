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

    @Test("Updating to a later version with notes shows them once, and one without notes stays quiet")
    func updatingAgainShowsNotesOnce() {
        AppRelease.establishBaseline(previousVersion: "1.1.8", installed: "1.2.0", defaults: defaults)
        #expect(AppRelease.hasUnseenNotes(installed: "1.2.0", defaults: defaults))
        AppRelease.markNotesSeen(installed: "1.2.0", defaults: defaults)
        #expect(!AppRelease.hasUnseenNotes(installed: "1.2.0", defaults: defaults))

        AppRelease.establishBaseline(previousVersion: "1.2.0", installed: "1.3.0", defaults: defaults)
        #expect(AppRelease.hasUnseenNotes(installed: "1.3.0", defaults: defaults))
        AppRelease.markNotesSeen(installed: "1.3.0", defaults: defaults)
        #expect(!AppRelease.hasUnseenNotes(installed: "1.3.0", defaults: defaults))

        // Versions with no notes registered never trigger an empty sheet.
        #expect(!AppRelease.hasUnseenNotes(installed: "1.3.2", defaults: defaults))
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

@Suite("The studio's other apps")
struct StudioAppTests {
    @Test("The list leaves out the developer and this app")
    func listLeavesOutTheDeveloperAndThisApp() throws {
        func app(_ id: Int, _ name: String, _ bundle: String) -> String {
            """
            {"wrapperType":"software","trackId":\(id),"trackName":"\(name)","trackViewUrl":"https://apps.apple.com/app/id\(id)",
            "artworkUrl512":"https://example.com/\(id).jpg","bundleId":"\(bundle)","primaryGenreName":"Utilities"}
            """
        }
        let json = """
            {"resultCount":4,"results":[{"wrapperType":"artist","artistName":"RomeroDev","artistId":1},
            \(app(1, "MaskID: Redact PDF", "own")),\(app(2, "Culmina: Plan: your way", "a")),\(app(3, "Plain", "b"))]}
            """
        let apps = try StudioApp.list(from: Data(json.utf8), except: "own")
        #expect(apps.map(\.name) == ["Culmina", "Plain"])
        #expect(apps.map(\.purpose) == ["Plan: your way", "Utilities"])
        #expect(throws: (any Error).self) { try StudioApp.list(from: Data("no".utf8), except: nil) }
    }

    @Test("An empty or artist-only catalog returns no apps")
    func emptyAndArtistOnlyCatalogs() throws {
        let empty = Data(#"{"resultCount":0,"results":[]}"#.utf8)
        let artistOnly = Data(#"{"resultCount":1,"results":[{"wrapperType":"artist","artistName":"RomeroDev","artistId":1}]}"#.utf8)
        #expect(try StudioApp.list(from: empty, except: "own").isEmpty)
        #expect(try StudioApp.list(from: artistOnly, except: "own").isEmpty)
    }
}
