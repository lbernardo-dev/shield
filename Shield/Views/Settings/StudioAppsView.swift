import SwiftUI

/// Another app of the studio, as the App Store lists it today.
struct StudioApp: Decodable, Identifiable, Equatable, Sendable {
    let trackId: Int
    let trackName: String
    let trackViewUrl: URL
    let artworkUrl512: URL
    let bundleId: String
    let primaryGenreName: String

    var id: Int { trackId }
    /// "MaskID: Redact PDF" is the name and what the app does.
    var name: String { parts[0] }
    var purpose: String { parts.count == 2 && !parts[1].isEmpty ? parts[1] : primaryGenreName }
    private var parts: [String] {
        trackName.split(separator: ":", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
    }

    private struct Lookup: Decodable {
        /// The first result is the developer, which has none of these fields.
        struct Entry: Decodable {
            let app: StudioApp?
            init(from decoder: Decoder) throws { app = try? StudioApp(from: decoder) }
        }
        let results: [Entry]
    }

    static func list(from data: Data, except bundleID: String?) throws -> [StudioApp] {
        try JSONDecoder().decode(Lookup.self, from: data).results.compactMap(\.app)
            .filter { $0.bundleId != bundleID }
    }
}

/// The studio behind MaskID and its other apps.
struct StudioAppsView: View {
    private static let website = URL(string: "https://romerodevstudio.com")!
    private static let storePage = URL(string: "https://apps.apple.com/developer/id1882861367")!

    @Environment(\.colorScheme) private var scheme
    @State private var apps: [StudioApp] = []
    @State private var failed = false
    private var strings: LanguageManager { .shared }

    var body: some View {
        SettingsDetailScaffold(title: strings.settings("settings_studio")) {
            header
            if !apps.isEmpty {
                SettingsCardSection(title: strings.settings("settings_studio_apps"), icon: "square.grid.2x2") {
                    ForEach(apps) { app in
                        row(app)
                        if app != apps.last { SettingsRowDivider(inset: 80) }
                    }
                }
            } else if failed {
                Link(destination: Self.storePage) {
                    SettingsRowLabel(
                        icon: "arrow.up.forward.app", color: nil,
                        title: strings.settings("settings_studio_open_store"), subtitle: nil, showsChevron: true)
                }
                .buttonStyle(ScaleButtonStyle())
                .shieldSettingsCard()
                .accessibilityIdentifier("studio.store")
            } else {
                ProgressView().frame(maxWidth: .infinity).padding(40)
            }
        }
        .task { await load() }
    }

    private var header: some View {
        Link(destination: Self.website) {
            VStack(spacing: ShieldTheme.s2) {
                Image("RomeroDevStudioLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 76, height: 76)
                    .clipShape(.rect(cornerRadius: 18, style: .continuous))
                Text(verbatim: "RomeroDev")
                    .shieldHeading(24)
                    .foregroundStyle(ShieldTheme.primary(scheme))
                Text(strings.settings("settings_studio_intro"))
                    .shieldFont(15)
                    .foregroundStyle(ShieldTheme.secondary(scheme))
                Text(verbatim: "romerodevstudio.com")
                    .shieldFont(15, weight: .semibold)
                    .foregroundStyle(ShieldTheme.accentColor(scheme))
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("studio.website")
    }

    private func row(_ app: StudioApp) -> some View {
        Link(destination: app.trackViewUrl) {
            HStack(spacing: ShieldTheme.s3) {
                AsyncImage(url: app.artworkUrl512) { image in
                    image.resizable().scaledToFit()
                } placeholder: {
                    ShieldTheme.rowBackground(scheme)
                }
                .frame(width: 52, height: 52)
                .clipShape(.rect(cornerRadius: 12, style: .continuous))
                .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: app.name)
                        .shieldHeading(17)
                        .foregroundStyle(ShieldTheme.primary(scheme))
                    Text(verbatim: app.purpose)
                        .shieldFont(14)
                        .foregroundStyle(ShieldTheme.secondary(scheme))
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "arrow.up.forward")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(ShieldTheme.tertiary(scheme))
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, ShieldTheme.s4)
            .padding(.vertical, ShieldTheme.s3)
            .contentShape(.rect)
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityElement(children: .combine)
        .accessibilityHint(strings.settings("settings_studio_open_store"))
        .accessibilityIdentifier("studio.app.\(app.trackId)")
    }

    /// Only the public number of the studio, the country and the language travel; nothing about the person.
    private func load() async {
        guard apps.isEmpty else { return }
        failed = false
        let country = Locale.current.region?.identifier ?? "US"
        let language = strings.currentLanguage == .es ? "es_es" : "en_us"
        let address = "https://itunes.apple.com/lookup?id=1882861367&entity=software&limit=50&country=\(country)&lang=\(language)"
        guard let url = URL(string: address),
              let (data, _) = try? await URLSession.shared.data(for: URLRequest(url: url, timeoutInterval: 10)),
              let list = try? StudioApp.list(from: data, except: Bundle.main.bundleIdentifier)
        else {
            failed = !Task.isCancelled
            return
        }
        apps = list
        failed = list.isEmpty
    }
}
