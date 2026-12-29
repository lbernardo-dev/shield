import Testing
import Foundation
import UIKit
@testable import Shield

@Suite("AppIconOption & Alternate Icons Suite")
struct AppIconTests {

    @Test("Free always has the original; Pro has the chosen one, or the one of the theme")
    func effectiveIcon() {
        for icon in AppIconOption.allCases {
            #expect(AppIconOption.effective(chosen: icon, theme: .halloween, isPro: false) == .base)
            #expect(AppIconOption.effective(chosen: icon, theme: .halloween, isPro: true) == icon)
            #expect(icon.isPro == (icon != .base))
        }
        #expect(AppIconOption.effective(chosen: nil, theme: .halloween, isPro: true) == .halloween)
        #expect(AppIconOption.effective(chosen: nil, theme: .halloween, isPro: false) == .base)
    }

    @Test("Every icon has its picture, and iOS knows every alternate", arguments: AppIconOption.allCases)
    func iconIsInTheBundle(icon: AppIconOption) throws {
        #expect(icon.uiImage != nil)
        guard let name = icon.alternateIconName else { return }
        let icons = try #require(Bundle.main.object(forInfoDictionaryKey: "CFBundleIcons") as? [String: Any])
        let alternates = try #require(icons["CFBundleAlternateIcons"] as? [String: Any])
        #expect(alternates[name] != nil)
    }

    @Test("Resolution from alternate icon name strings with safe fallback")
    func testResolutionFromSystemName() {
        #expect(AppIconOption.from(alternateIconName: nil) == .base)
        #expect(AppIconOption.from(alternateIconName: "MaskIDHalloween") == .halloween)
        #expect(AppIconOption.from(alternateIconName: "MaskIDBlue") == .base)
        #expect(AppIconOption.from(alternateIconName: "UnknownNonExistentIcon") == .base)
    }

    @Test("Localized names exist in Spanish and English for base and halloween icons")
    func testLocalizationIntegrity() {
        for icon in AppIconOption.allCases {
            let esName = icon.localizedName(language: .es)
            let enName = icon.localizedName(language: .en)
            #expect(!esName.hasPrefix("settings_"))
            #expect(!enName.hasPrefix("settings_"))
        }
    }

    @Test("Seasonal themes have their icons bound correctly")
    func testSeasonalThemeIconBinding() {
        #expect(SeasonalThemeID.base.icon == .base)
        #expect(SeasonalThemeID.halloween2026.icon == .halloween)
        #expect(SeasonalThemeCatalog.definition(for: .base)?.icon == .base)
        #expect(SeasonalThemeCatalog.definition(for: .halloween2026)?.icon == .halloween)
    }

    @Test("AppState applies seasonal theme icons directly")
    @MainActor
    func testAppStateThemeIconApplication() async {
        UserDefaults.standard.removeObject(forKey: "shield.icon.chosen")
        let appState = AppState()

        appState.applySeasonalThemeIcon(for: .base, isPro: true)
        #expect(appState.currentAppIcon == .base)

        // During an event Free keeps the original, and Pro gets the icon of the theme.
        appState.applySeasonalThemeIcon(for: .halloween2026, isPro: false)
        #expect(appState.currentAppIcon == .base)
        appState.applySeasonalThemeIcon(for: .halloween2026, isPro: true)
        appState.applySeasonalThemeIcon(for: .base, isPro: true)
        appState.applySeasonalThemeIcon(for: .halloween2026, isPro: true)
        await appState.waitForSeasonalThemeIconSync()
        #expect(appState.currentAppIcon == .halloween)

        appState.applySeasonalThemeIcon(for: .base, isPro: true)
        await appState.waitForSeasonalThemeIconSync()
        #expect(appState.currentAppIcon == .base)
    }
}
