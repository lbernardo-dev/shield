import StoreKit
import SwiftUI

enum AppRelease {
    static let installedVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
    private static let seenVersionKey = "shield.release.seenVersion"

    static func hasUnseenNotes(installed: String? = installedVersion, defaults: UserDefaults = .standard) -> Bool {
        guard let installed, let seenVersion = defaults.string(forKey: seenVersionKey) else { return false }
        return !highlights(for: installed).isEmpty && isNewer(installed, than: seenVersion)
    }

    static func establishBaseline(
        previousVersion: String?,
        installed: String? = installedVersion,
        defaults: UserDefaults = .standard
    ) {
        guard defaults.string(forKey: seenVersionKey) == nil else { return }
        // Builds predating engagement metadata still set the install marker.
        let isUpgrade = previousVersion != nil || defaults.bool(forKey: AppSessionCoordinator.installedKey)
        let firstVersion = isUpgrade ? "0" : installed
        // A copy that was just downloaded has nothing to update on its first day.
        if !isUpgrade { AppStoreUpdate.markChecked(defaults: defaults) }
        defaults.set(previousVersion ?? firstVersion, forKey: seenVersionKey)
    }

    static func markNotesSeen(installed: String? = installedVersion, defaults: UserDefaults = .standard) {
        defaults.set(installed, forKey: seenVersionKey)
    }

    // Add a version and its localized highlights here when preparing a release.
    static func highlights(for version: String? = installedVersion) -> [Highlight] {
        switch version {
        case "1.1.7":
            [
                Highlight(id: "release_117_access", icon: "clock"),
                Highlight(id: "release_117_recovery", icon: "tray"),
                Highlight(id: "release_117_review", icon: "checkmark.shield")
            ]
        case "1.1.8":
            [
                Highlight(id: "release_118_feedback", icon: "bubble.left.and.bubble.right"),
                Highlight(id: "release_118_updates", icon: "arrow.up.forward.app"),
                Highlight(id: "release_118_reviews", icon: "star.bubble")
            ]
        case "1.2.0":
            [
                Highlight(id: "release_120_design", icon: "rectangle.bottomthird.inset.filled"),
                Highlight(id: "release_120_search", icon: "text.magnifyingglass"),
                Highlight(id: "release_120_recipient", icon: "person.text.rectangle"),
                Highlight(id: "release_120_share", icon: "square.and.arrow.down.on.square")
            ]
        case "1.3.0":
            [
                Highlight(id: "release_130_newcopy", icon: "doc.on.doc.fill"),
                Highlight(id: "release_130_copies", icon: "tray.full.fill"),
                Highlight(id: "release_130_design", icon: "folder.fill"),
                Highlight(id: "release_130_icons", icon: "app.badge.checkmark.fill"),
                Highlight(id: "release_130_userid", icon: "gift.fill")
            ]
        case "1.3.1":
            [
                Highlight(id: "release_131_vault", icon: "lock.rectangle.stack.fill"),
                Highlight(id: "release_131_loupe", icon: "plus.magnifyingglass"),
                Highlight(id: "release_131_styles", icon: "square.on.square.dashed"),
                Highlight(id: "release_131_footers", icon: "rectangle.bottomthird.inset.filled"),
                Highlight(id: "release_131_speed", icon: "bolt.fill")
            ]
        default:
            []
        }
    }

    struct Highlight: Identifiable {
        let id: String
        let icon: String

        var title: String { LanguageManager.shared.settings("\(id)_title") }
        var detail: String { LanguageManager.shared.settings("\(id)_detail") }
    }

    static func isNewer(_ candidate: String, than installed: String) -> Bool {
        guard let candidate = versionComponents(candidate),
              let installed = versionComponents(installed) else { return false }
        return installed.lexicographicallyPrecedes(candidate)
    }

    static func isCompatible(minimum: String, device: String) -> Bool {
        guard let minimum = versionComponents(minimum),
              let device = versionComponents(device) else { return false }
        return !device.lexicographicallyPrecedes(minimum)
    }

    private static func versionComponents(_ version: String) -> [Int]? {
        let parts = version.split(separator: ".", omittingEmptySubsequences: false)
        guard (1...3).contains(parts.count) else { return nil }
        let numbers = parts.compactMap { part -> Int? in
            guard part.utf8.allSatisfy({ (48...57).contains($0) }) else { return nil }
            return Int(part)
        }
        guard numbers.count == parts.count else { return nil }
        return numbers + Array(repeating: 0, count: 3 - numbers.count)
    }
}

enum AppStoreUpdate {
    struct Listing: Decodable {
        let bundleId: String
        let version: String
        let minimumOsVersion: String

        func isUpdate(bundleID: String, installed: String, deviceVersion: String) -> Bool {
            bundleId == bundleID
                && AppRelease.isNewer(version, than: installed)
                && AppRelease.isCompatible(minimum: minimumOsVersion, device: deviceVersion)
        }
    }

    private struct LookupResponse: Decodable {
        let results: [Listing]
    }

    static let pageURL = URL(string: "https://apps.apple.com/app/id\(AppStoreConfiguration.appID)")!

    static func availableVersion() async throws -> String? {
        guard let installed = AppRelease.installedVersion,
              let bundleID = Bundle.main.bundleIdentifier else { return nil }
        let device = ProcessInfo.processInfo.operatingSystemVersion
        let deviceVersion = "\(device.majorVersion).\(device.minorVersion).\(device.patchVersion)"
        let region: Locale.Region?
        if let storefront = await Storefront.current {
            // StoreKit supplies ISO alpha-3 codes. Foundation normalizes them
            // to the alpha-2 codes expected by the lookup endpoint.
            region = Locale(identifier: "und_\(storefront.countryCode)").region
        } else {
            region = Locale.current.region
        }
        guard let country = region?.identifier.lowercased(), country.utf8.count == 2 else { return nil }

        var components = URLComponents()
        components.scheme = "https"
        components.host = "itunes.apple.com"
        components.path = "/lookup"
        components.queryItems = [
            URLQueryItem(name: "id", value: AppStoreConfiguration.appID),
            URLQueryItem(name: "country", value: country)
        ]
        guard let url = components.url else { return nil }
        let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 10)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let response = response as? HTTPURLResponse, response.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        let lookup = try JSONDecoder().decode(LookupResponse.self, from: data)
        return lookup.results.first {
            $0.isUpdate(bundleID: bundleID, installed: installed, deviceVersion: deviceVersion)
        }?.version
    }

    private static let lastCheckKey = "shield.release.lastStoreCheck"

    /// The App Store is asked once a day at most.
    static func canCheck(now: Date = .now, defaults: UserDefaults = .standard) -> Bool {
        guard let last = defaults.object(forKey: lastCheckKey) as? Date, last <= now else { return true }
        return now.timeIntervalSince(last) >= 24 * 60 * 60
    }

    static func markChecked(now: Date = .now, defaults: UserDefaults = .standard) {
        defaults.set(now, forKey: lastCheckKey)
    }

    static func canRemind(
        about version: String, now: Date = .now, defaults: UserDefaults = .standard
    ) -> Bool {
        let key = "shield.release.updateReminded.\(version)"
        guard let lastReminder = defaults.object(forKey: key) as? Date else { return true }
        return now.timeIntervalSince(lastReminder) >= 7 * 24 * 60 * 60
    }

    static func markReminded(about version: String, now: Date = .now, defaults: UserDefaults = .standard) {
        defaults.set(now, forKey: "shield.release.updateReminded.\(version)")
    }
}

enum AppReleasePrompt: Identifiable {
    case whatsNew
    case update(String)

    var id: String {
        switch self {
        case .whatsNew: "whatsNew"
        case .update(let version): version
        }
    }
}

#if DEBUG
extension AppReleasePrompt {
    /// Opens one of the two sheets for screenshots: `-aso-scene whats-new` or `update-available`.
    static var screenshotScene: AppReleasePrompt? {
        guard ASOScreenshotMode.isEnabled else { return nil }
        return switch ASOScreenshotMode.scene {
        case "whats-new": .whatsNew
        case "update-available": .update("1.3.2")
        default: nil
        }
    }
}
#endif

struct AppReleaseSheet: View {
    let prompt: AppReleasePrompt
    /// The icon the person has on the Home Screen.
    var icon: AppIconOption = .base

    var body: some View {
        switch prompt {
        case .whatsNew: WhatsNewView()
        case .update(let version): StoreUpdateView(version: version, icon: icon)
        }
    }
}

// MARK: - What's new

/// The studio's "what's new" screen: a moving header with the app's own pieces, the version, a big
/// title, what is new, and one wide button.
private struct WhatsNewView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = 0

    private var strings: LanguageManager { .shared }
    private let highlights = AppRelease.highlights()

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                WhatsNewHeader()
                    .frame(height: typeSize.isAccessibilitySize ? 220 : 300)
                VStack(spacing: ShieldTheme.s5) {
                    heading
                    VStack(alignment: .leading, spacing: ShieldTheme.s5) {
                        ForEach(Array(highlights.enumerated()), id: \.element.id) { index, highlight in
                            row(highlight, color: ShieldTheme.tab(index % 4))
                                .opacity(index < shown ? 1 : 0)
                                .offset(y: index < shown || reduceMotion ? 0 : 18)
                        }
                    }
                }
                .padding(.horizontal, ShieldTheme.s5)
                .padding(.bottom, ShieldTheme.s5)
                .frame(maxWidth: 560)
            }
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(ShieldTheme.pageBackground(scheme))
        .ignoresSafeArea(edges: .top)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            ShieldButton(label: strings.common("common_continue")) { dismiss() }
                .accessibilityIdentifier("whatsNew.continue")
                .frame(maxWidth: 560)
                .padding(.horizontal, ShieldTheme.s5)
                .padding(.vertical, ShieldTheme.s3)
                .frame(maxWidth: .infinity)
                .background(ShieldTheme.pageBackground(scheme))
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(ShieldTheme.pageBackground(scheme))
        .onAppear { AppRelease.markNotesSeen() }
        .task {
            for index in highlights.indices {
                if !reduceMotion { try? await Task.sleep(for: .milliseconds(index == 0 ? 250 : 110)) }
                withAnimation(reduceMotion ? nil : .spring(duration: 0.5, bounce: 0.25)) { shown = index + 1 }
            }
        }
    }

    private var heading: some View {
        VStack(spacing: ShieldTheme.s3) {
            if let version = AppRelease.installedVersion {
                Label(strings.settings("settings_version_value", version), systemImage: "sparkles")
                    .shieldFont(14, weight: .semibold)
                    .foregroundStyle(ShieldTheme.onHighlight)
                    .padding(.horizontal, ShieldTheme.s3)
                    .padding(.vertical, 6)
                    .printedCard(fill: ShieldTheme.highlight)
            }
            Text(strings.settings("release_whats_new_title"))
                .shieldHeading(30)
                .foregroundStyle(ShieldTheme.primary(scheme))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
        .accessibilityIdentifier("whatsNew.title")
    }

    private func row(_ highlight: AppRelease.Highlight, color: Color) -> some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: ShieldTheme.s3))
            : AnyLayout(HStackLayout(spacing: ShieldTheme.s4))
        return layout {
            Image(systemName: highlight.icon)
                .font(.system(size: 21, weight: .semibold))
                .foregroundStyle(ShieldTheme.onTab)
                .frame(width: 50, height: 50)
                .printedCard(fill: color)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(highlight.title)
                    .shieldHeading(17)
                    .foregroundStyle(ShieldTheme.primary(scheme))
                Text(highlight.detail)
                    .shieldFont(15)
                    .foregroundStyle(ShieldTheme.secondary(scheme))
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }
}

/// The app's own pieces on a tilted counter that slides without end, with the character in front.
/// The same for every release. Only positions move, so the pieces are drawn once.
private struct WhatsNewHeader: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.reduceDecorativeEffects) private var reduceDecorativeEffects
    @State private var isSliding = false

    private static let side: CGFloat = 136
    private static let gap: CGFloat = 16
    private static let columns: [[Piece]] = [
        [.ticket, .styles, .document, .box],
        [.box, .document, .seal, .folder],
        [.document, .folder, .styles, .ticket],
        [.seal, .ticket, .box, .document],
        [.folder, .seal, .document, .styles]
    ]

    var body: some View {
        let length = CGFloat(Self.columns[0].count) * (Self.side + Self.gap)
        Color.clear
            .overlay {
                HStack(spacing: Self.gap) {
                    ForEach(Self.columns.indices, id: \.self) { column in
                        VStack(spacing: Self.gap) {
                            // Twice the same column: when the first copy is gone the second takes its place.
                            ForEach(0..<(Self.columns[column].count * 2), id: \.self) { row in
                                piece(Self.columns[column][row % Self.columns[column].count], number: column + 1)
                                    .frame(width: Self.side, height: Self.side)
                            }
                        }
                        .animation(.linear(duration: 44).repeatForever(autoreverses: false)) {
                            $0.offset(y: (column.isMultiple(of: 2) == isSliding ? -1 : 1) * length / 2)
                        }
                    }
                }
                .fixedSize()
                .transformEffect(.init(a: 0.86, b: -0.42, c: 0.62, d: 0.60, tx: 0, ty: 0))
                // The slant pushes everything towards the lower right; this brings it back to the middle.
                .offset(x: -length * 0.55, y: length * 0.42)
            }
            .clipped()
            .mask {
                LinearGradient(
                    stops: [.init(color: .black, location: 0.55), .init(color: .clear, location: 1)],
                    startPoint: .top, endPoint: .bottom)
            }
            .overlay(alignment: .bottom) {
                CharacterSpot(mood: .greeting, size: 132) { EmptyView() }
                    .padding(.bottom, 14)
            }
            .accessibilityHidden(true)
            .allowsHitTesting(false)
            .onAppear { isSliding = !reduceMotion && !reduceDecorativeEffects }
    }

    private enum Piece { case document, folder, ticket, seal, box, styles }

    // Shapes without real data: nothing here may look like someone's document.
    @ViewBuilder
    private func piece(_ piece: Piece, number: Int) -> some View {
        switch piece {
        case .document:
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    RoundedRectangle(cornerRadius: 4).fill(ShieldTheme.tab(2)).frame(width: 34, height: 42)
                    VStack(alignment: .leading, spacing: 7) { tape(48); line(36) }
                }
                line(96)
                tape(74)
            }
            .card()
        case .folder:
            VStack(alignment: .leading, spacing: 10) { line(80); line(58); tape(68) }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .folderCard(ShieldTheme.tab(1))
        case .ticket:
            HStack(spacing: 12) {
                Text(verbatim: "\(number)").font(.custom("BricolageGrotesque-Bold", fixedSize: 52))
                VStack(alignment: .leading, spacing: 8) {
                    Capsule().frame(width: 38, height: 7)
                    Capsule().frame(width: 26, height: 7)
                }
            }
            .foregroundStyle(ShieldTheme.onHighlight)
            .card(ShieldTheme.highlight)
        case .seal:
            Image(systemName: "checkmark")
                .font(.system(size: 34, weight: .black))
                .foregroundStyle(.white)
                .frame(width: 82, height: 82)
                .background(ShieldTheme.sealRed, in: .circle)
                .overlay {
                    Circle().inset(by: 6)
                        .stroke(.white.opacity(0.85), style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
                }
                .rotationEffect(.degrees(-12))
                .card()
        case .box:
            Image(systemName: "lock.fill")
                .font(.system(size: 40, weight: .semibold))
                .foregroundStyle(ShieldTheme.onTab)
                .card(ShieldTheme.tab(2))
        case .styles:
            VStack(spacing: 9) {
                ForEach(0..<3, id: \.self) { index in
                    RoundedRectangle(cornerRadius: 4)
                        .fill([ShieldTheme.onTab, ShieldTheme.tab(0), ShieldTheme.tab(3)][index])
                        .strokeBorder(ShieldTheme.outline(scheme), lineWidth: 1.5)
                        .frame(height: 24)
                }
            }
            .padding(16)
            .card()
        }
    }

    private func line(_ width: CGFloat) -> some View {
        Capsule().fill(ShieldTheme.rowBackground(scheme)).frame(width: width, height: 8)
    }

    private func tape(_ width: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 3).fill(ShieldTheme.primary(scheme)).frame(width: width, height: 14)
    }
}

private extension View {
    func card(_ fill: Color? = nil) -> some View {
        frame(maxWidth: .infinity, maxHeight: .infinity).printedCard(fill: fill)
    }
}

// MARK: - New version available

/// A low sheet that leaves the app in sight.
private struct StoreUpdateView: View {
    let version: String
    let icon: AppIconOption
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var height: CGFloat = 480

    private var strings: LanguageManager { .shared }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                art
                VStack(spacing: ShieldTheme.s2) {
                    Text(strings.settings("release_update_title"))
                        .shieldHeading(26)
                        .foregroundStyle(ShieldTheme.primary(scheme))
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("storeUpdate.title")
                    Text(strings.settings("release_update_description", version))
                        .shieldFont(16)
                        .foregroundStyle(ShieldTheme.secondary(scheme))
                }
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, ShieldTheme.s5)

                VStack(spacing: ShieldTheme.s1) {
                    ShieldButton(label: strings.settings("release_update_action")) {
                        openURL(AppStoreUpdate.pageURL) { accepted in
                            if accepted { dismiss() }
                        }
                    }
                    .accessibilityIdentifier("storeUpdate.now")
                    Button { dismiss() } label: {
                        Text(strings.settings("release_update_later"))
                            .shieldFont(16, weight: .semibold)
                            .foregroundStyle(ShieldTheme.primary(scheme))
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .contentShape(.rect)
                    }
                    .buttonStyle(ScaleButtonStyle())
                    .accessibilityIdentifier("storeUpdate.later")
                }
                .padding(.top, ShieldTheme.s5)
            }
            .padding(.horizontal, ShieldTheme.s5)
            .padding(.top, 38)
            .padding(.bottom, ShieldTheme.s2)
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .overlay(alignment: .topLeading) {
            DockIconAction(strings.common("common_close"), icon: "xmark") { dismiss() }
                .accessibilityIdentifier("storeUpdate.close")
                .padding(.leading, ShieldTheme.s4)
                .padding(.top, 22)
        }
        .presentationDetents(typeSize.isAccessibilitySize ? [.large] : [.height(height)])
        .presentationSizing(.form.fitted(horizontal: false, vertical: true))
        .presentationDragIndicator(.visible)
        .presentationBackground(ShieldTheme.pageBackground(scheme))
        .onAppear { AppStoreUpdate.markReminded(about: version) }
    }

    private var art: some View {
        let side: CGFloat = typeSize.isAccessibilitySize ? 100 : 132
        let shape = RoundedRectangle(cornerRadius: side * 0.225, style: .continuous)
        return icon.image
            .resizable()
            .scaledToFit()
            .frame(width: side, height: side)
            .clipShape(shape)
            .overlay { shape.strokeBorder(ShieldTheme.outline(scheme), lineWidth: ShieldTheme.edge) }
        .overlay(alignment: .bottomTrailing) {
            Image(systemName: "arrow.down")
                .font(.system(size: 22, weight: .black))
                .foregroundStyle(ShieldTheme.onHighlight)
                .frame(width: 50, height: 50)
                .printedCard(fill: ShieldTheme.highlight)
                .offset(x: 14, y: 12)
        }
        .accessibilityHidden(true)
    }
}
