import SwiftUI
import Testing
import UIKit
@testable import Shield

/// Text and symbols must be readable on every surface they are used on (WCAG AA, 4.5:1).
@MainActor
@Suite("Contrast", .serialized)
struct ContrastTests {
    @Test("Text colours reach 4.5:1 on every surface", arguments: [SeasonalThemeID.base, .halloween2026])
    func textIsReadable(theme: SeasonalThemeID) {
        let previous = ShieldTheme.activeThemeID
        ShieldTheme.setActiveTheme(theme)
        defer { ShieldTheme.setActiveTheme(previous) }

        for scheme in [ColorScheme.light, .dark] {
            let surfaces: [(String, Color)] = [
                ("page", ShieldTheme.pageBackground(scheme)), ("card", ShieldTheme.cardBackground(scheme)),
                ("row", ShieldTheme.rowBackground(scheme)), ("background", ShieldTheme.background(scheme))
            ]
            let inks: [(String, Color)] = [
                ("primary", ShieldTheme.primary(scheme)), ("secondary", ShieldTheme.secondary(scheme)),
                ("tertiary", ShieldTheme.tertiary(scheme)), ("accent", ShieldTheme.accentColor(scheme)),
                ("accentInk", ShieldTheme.accentInk), ("success", ShieldTheme.success),
                ("warning", ShieldTheme.warning), ("danger", ShieldTheme.danger), ("info", ShieldTheme.info)
            ]
            for (surfaceName, surface) in surfaces {
                for (inkName, ink) in inks {
                    let ratio = Self.contrast(ink, on: surface, scheme)
                    #expect(ratio >= 4.5, "\(theme) \(scheme) \(inkName) on \(surfaceName): \(ratio)")
                }
            }
            #expect(Self.contrast(ShieldTheme.accentText, on: ShieldTheme.accent(scheme), scheme) >= 4.5)
            #expect(Self.contrast(ShieldTheme.onHighlight, on: ShieldTheme.highlight, scheme) >= 4.5)
            #expect(Self.contrast(ShieldTheme.onHighlight, on: ShieldTheme.warningFill, scheme) >= 4.5)
            #expect(Self.contrast(.white, on: ShieldTheme.sealRed, scheme) >= 4.5)
            for index in 0..<4 {
                #expect(Self.contrast(ShieldTheme.onTab, on: ShieldTheme.tab(index), scheme) >= 4.5)
            }
        }
    }

    private static func contrast(_ ink: Color, on surface: Color, _ scheme: ColorScheme) -> Double {
        let traits = UITraitCollection(userInterfaceStyle: scheme == .dark ? .dark : .light)
        func components(_ color: Color) -> (r: Double, g: Double, b: Double, a: Double) {
            var (r, g, b, a): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
            UIColor(color).resolvedColor(with: traits).getRed(&r, green: &g, blue: &b, alpha: &a)
            return (r, g, b, a)
        }
        func luminance(_ r: Double, _ g: Double, _ b: Double) -> Double {
            let linear = [r, g, b].map { $0 <= 0.03928 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4) }
            return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]
        }
        let back = components(surface), front = components(ink)
        let mixed = luminance(
            front.r * front.a + back.r * (1 - front.a), front.g * front.a + back.g * (1 - front.a),
            front.b * front.a + back.b * (1 - front.a))
        let base = luminance(back.r, back.g, back.b)
        return (max(mixed, base) + 0.05) / (min(mixed, base) + 0.05)
    }
}
