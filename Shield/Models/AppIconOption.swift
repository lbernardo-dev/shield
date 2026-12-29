import SwiftUI

// MARK: - AppIconOption

/// The icons the app can have on the Home Screen. The original is for everyone; the others are Pro.
enum AppIconOption: String, CaseIterable, Identifiable, Sendable {
    case base = "MaskIDDefault"
    case night = "MaskIDNight"
    case light = "MaskIDLight"
    case ink = "MaskIDInk"
    case gold = "MaskIDGold"
    case wax = "MaskIDWax"
    case paper = "MaskIDPaper"
    case forest = "MaskIDForest"
    case halloween = "MaskIDHalloween"

    var id: String { rawValue }
    var isDefault: Bool { self == .base }
    var isPro: Bool { !isDefault }

    /// The name passed to `UIApplication.setAlternateIconName`. `nil` is the primary icon.
    var alternateIconName: String? { isDefault ? nil : rawValue }

    /// Without Pro it is always the original. With Pro, the one the person chose or, if they chose
    /// none, the one that goes with the theme.
    static func effective(chosen: AppIconOption?, theme: AppIconOption, isPro: Bool) -> AppIconOption {
        isPro ? chosen ?? theme : .base
    }

    /// Safely loads the picture of this icon without triggering asset-catalog app-icon assertions.
    var uiImage: UIImage? {
        if let path = Bundle.main.path(forResource: rawValue, ofType: "png"),
           let image = UIImage(contentsOfFile: path) {
            return image
        }
        return UIImage(named: rawValue + "Preview")
    }

    /// Safe SwiftUI Image view for rendering anywhere across the UI.
    var image: Image {
        if let uiImage {
            return Image(uiImage: uiImage)
        }
        return Image(systemName: "shield.fill")
    }

    func localizedName(language: AppLanguage) -> String {
        LanguageManager.shared.t("settings_app_icon_\(self)", table: "Settings", language: language)
    }

    /// Resolves the option from an alternate icon name returned by UIApplication.
    static func from(alternateIconName: String?) -> AppIconOption {
        guard let alternateIconName else { return .base }
        return AppIconOption(rawValue: alternateIconName) ?? .base
    }
}
