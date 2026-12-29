import AppIntents
import SwiftUI
import WidgetKit

// MARK: - Shared look & preferences

private struct WidgetPalette {
    let scheme: ColorScheme
    let isHalloween: Bool

    static func current(scheme: ColorScheme) -> WidgetPalette {
        let defaults = UserDefaults(suiteName: ShieldWidgetSnapshotStore.appGroupIdentifier)
        let theme = defaults?.string(forKey: "maskid.shared.activeThemeID") ?? "base"
        return WidgetPalette(scheme: scheme, isHalloween: theme == "halloween2026")
    }

    static var preferredLocale: Locale {
        let defaults = UserDefaults(suiteName: ShieldWidgetSnapshotStore.appGroupIdentifier)
        if defaults?.bool(forKey: "shield.language.isManualOverride") == true,
           let saved = defaults?.string(forKey: "shield.language"), !saved.isEmpty {
            return Locale(identifier: saved)
        }
        return Locale(identifier: Bundle.preferredLocalizations(from: ["es", "en"]).first ?? "en")
    }

    var background: Color {
        if isHalloween {
            return scheme == .dark ? Color(red: 0.08, green: 0.05, blue: 0.11) : Color(red: 0.99, green: 0.96, blue: 0.92)
        }
        return scheme == .dark ? Color(red: 0.063, green: 0.149, blue: 0.122) : Color(red: 0.863, green: 0.922, blue: 0.886)
    }

    var tile: Color {
        if isHalloween {
            return scheme == .dark ? .white.opacity(0.08) : Color(red: 0.96, green: 0.91, blue: 0.85)
        }
        return scheme == .dark ? Color(red: 0.106, green: 0.227, blue: 0.188) : .white
    }

    /// The printed edge every tile has in the app.
    var outline: Color {
        if isHalloween { return accent.opacity(0.55) }
        return scheme == .dark ? Color(red: 0.812, green: 0.898, blue: 0.851) : Color(red: 0.090, green: 0.196, blue: 0.290)
    }

    var accent: Color {
        if isHalloween {
            return scheme == .dark
                ? Color(red: 0.98, green: 0.45, blue: 0.09)
                : Color(red: 0.76, green: 0.25, blue: 0.05)
        }
        return scheme == .dark
            ? Color(red: 0.953, green: 0.776, blue: 0.247)
            : Color(red: 0.169, green: 0.275, blue: 0.722)
    }
}

private extension View {
    func printedTile(_ palette: WidgetPalette) -> some View {
        background(palette.tile, in: .rect(cornerRadius: 8))
            .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(palette.outline, lineWidth: 1.5) }
    }
}

private struct WidgetHeader: View {
    let title: LocalizedStringKey
    let palette: WidgetPalette

    var body: some View {
        Label(title, systemImage: "checkmark.shield.fill")
            .font(.subheadline.weight(.bold))
            .foregroundStyle(palette.accent)
            .widgetAccentable()
            .lineLimit(1)
            .minimumScaleFactor(0.8)
    }
}

// MARK: - Timeline Provider & Entry

struct ShieldWidgetEntry: TimelineEntry, Sendable {
    let date: Date
    let snapshot: ShieldWidgetSnapshot
}

struct ShieldWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> ShieldWidgetEntry {
        ShieldWidgetEntry(date: .now, snapshot: .init(
            totalDocuments: 12,
            documentsWithRedactions: 9,
            vaultedDocuments: 3,
            watermarkedDocuments: 4
        ))
    }

    func getSnapshot(in context: Context, completion: @escaping (ShieldWidgetEntry) -> Void) {
        let snapshot = context.isPreview ? placeholder(in: context).snapshot : ShieldWidgetSnapshotStore.load()
        completion(ShieldWidgetEntry(date: .now, snapshot: snapshot))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ShieldWidgetEntry>) -> Void) {
        let entry = ShieldWidgetEntry(date: .now, snapshot: ShieldWidgetSnapshotStore.load())
        completion(Timeline(entries: [entry], policy: .never))
    }
}

// MARK: - Quick actions

struct MaskIDQuickActionsWidget: Widget {
    let kind = "MaskIDQuickActionsWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: ShieldWidgetProvider()) { _ in
            MaskIDQuickActionsView()
                .widgetURL(URL(string: "shield://library"))
                .environment(\.locale, WidgetPalette.preferredLocale)
        }
        .configurationDisplayName("MaskID Quick Actions")
        .description("One-tap shortcuts for ID, payroll, rental, and Vault workflows.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

private struct MaskIDQuickActionsView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme

    private var palette: WidgetPalette { WidgetPalette.current(scheme: scheme) }

    var body: some View {
        Group {
            if family == .systemSmall {
                VStack(spacing: 8) {
                    row(ShieldWidgetOpenPresetIntent(preset: "verify"), "DNI / ID", icon: "person.text.rectangle.fill")
                    row(ShieldWidgetOpenPresetIntent(preset: "rental"), "Rental / Lease", icon: "house.fill")
                }
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    WidgetHeader(title: "Protect Document", palette: palette)
                    HStack(spacing: 8) {
                        column(ShieldWidgetOpenPresetIntent(preset: "verify"), "DNI / ID", icon: "person.text.rectangle.fill")
                        column(ShieldWidgetOpenPresetIntent(preset: "job"), "Payroll", icon: "briefcase.fill")
                        column(ShieldWidgetOpenPresetIntent(preset: "rental"), "Rental / Lease", icon: "house.fill")
                        column(ShieldWidgetOpenVaultIntent(), "Vault", icon: "lock.shield.fill")
                    }
                }
            }
        }
        .containerBackground(palette.background, for: .widget)
    }

    private func row(_ intent: some AppIntent, _ title: LocalizedStringKey, icon: String) -> some View {
        Button(intent: intent) {
            Label(title, systemImage: icon)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .printedTile(palette)
        }
        .buttonStyle(.plain)
        .foregroundStyle(.primary)
    }

    private func column(_ intent: some AppIntent, _ title: LocalizedStringKey, icon: String) -> some View {
        Button(intent: intent) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(palette.accent)
                    .widgetAccentable()
                Text(title)
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .printedTile(palette)
        }
        .buttonStyle(.plain)
        .foregroundStyle(.primary)
    }
}

// MARK: - Library

struct ShieldProtectionStatusWidget: Widget {
    let kind = "ShieldProtectionStatusWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: ShieldWidgetProvider()) { entry in
            ShieldProtectionStatusWidgetView(snapshot: entry.snapshot)
                .widgetURL(URL(string: "shield://library"))
                .environment(\.locale, WidgetPalette.preferredLocale)
        }
        .configurationDisplayName("Library Overview")
        .description("See local counts for documents, redactions, watermarks, and Vault.")
        .supportedFamilies([
            .systemSmall, .systemMedium, .systemLarge, .systemExtraLarge,
            .accessoryCircular, .accessoryRectangular, .accessoryInline
        ])
    }
}

private struct ShieldProtectionStatusWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme
    let snapshot: ShieldWidgetSnapshot

    private var palette: WidgetPalette { WidgetPalette.current(scheme: scheme) }

    var body: some View {
        Group {
            switch family {
            case .accessoryCircular: circular
            case .accessoryRectangular: rectangular
            case .accessoryInline: Label("\(snapshot.documentsWithRedactions) with redactions", systemImage: "rectangle.slash")
            case .systemSmall: small
            case .systemMedium: medium
            default: large
            }
        }
        .containerBackground(for: .widget) { palette.background }
        .privacySensitive()
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Image(systemName: "checkmark.shield.fill")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(palette.accent)
                    .widgetAccentable()
                Spacer()
                Button(intent: ShieldWidgetOpenCaptureIntent()) {
                    Image(systemName: "plus")
                        .font(.headline)
                        .foregroundStyle(palette.accent)
                        .frame(width: 44, height: 44)
                        .printedTile(palette)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Add document")
                .accessibilityHint("Open MaskID's scan and import options.")
            }
            Spacer(minLength: 0)
            if snapshot.totalDocuments == 0 {
                Text("No documents yet").font(.headline)
            } else {
                Text("\(snapshot.documentsWithRedactions) / \(snapshot.totalDocuments)")
                    .font(.system(.title, design: .rounded, weight: .bold))
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text("With redactions")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var medium: some View {
        VStack(alignment: .leading, spacing: 10) {
            WidgetHeader(title: "Library Overview", palette: palette)
            if snapshot.totalDocuments == 0 {
                addDocument
            } else {
                counts
            }
        }
    }

    private var large: some View {
        VStack(alignment: .leading, spacing: 14) {
            WidgetHeader(title: "Library Overview", palette: palette)
            if snapshot.totalDocuments == 0 {
                VStack(spacing: 12) {
                    Text("No documents yet").font(.headline)
                    addDocument.frame(maxHeight: 88)
                }
                .frame(maxHeight: .infinity)
            } else {
                counts
            }
            Text("For each recipient, mask only the fields they do not need. Add a purpose and date to the watermark.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 10) {
                Button(intent: ShieldWidgetOpenPresetIntent(preset: "verify")) {
                    Label("Protect ID", systemImage: "person.text.rectangle.fill").frame(maxWidth: .infinity, minHeight: 44)
                }
                Button(intent: ShieldWidgetOpenVaultIntent()) {
                    Label("Open Vault", systemImage: "lock.shield.fill").frame(maxWidth: .infinity, minHeight: 44)
                }
            }
            .font(.subheadline.weight(.semibold))
            .buttonStyle(.bordered)
            .tint(palette.accent)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
        }
    }

    private var addDocument: some View {
        Button(intent: ShieldWidgetOpenCaptureIntent()) {
            Label("Add document", systemImage: "plus")
                .font(.headline)
                .foregroundStyle(palette.accent)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .printedTile(palette)
        }
        .buttonStyle(.plain)
    }

    private var counts: some View {
        Grid(horizontalSpacing: 8, verticalSpacing: 8) {
            GridRow {
                count(snapshot.totalDocuments, "Documents", icon: "doc.on.doc.fill")
                count(snapshot.documentsWithRedactions, "With redactions", icon: "rectangle.slash")
            }
            GridRow {
                count(snapshot.watermarkedDocuments, "Watermarked", icon: "drop.halffull")
                count(snapshot.vaultedDocuments, "In Vault", icon: "lock.shield.fill")
            }
        }
    }

    private func count(_ value: Int, _ label: LocalizedStringKey, icon: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.accent)
                .widgetAccentable()
                .frame(width: 22)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                Text(value, format: .number).font(.headline).monospacedDigit()
                Text(label).font(.caption).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.75)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .printedTile(palette)
        .accessibilityElement(children: .combine)
    }

    private var circular: some View {
        Gauge(value: Double(snapshot.documentsWithRedactions), in: 0...Double(max(snapshot.totalDocuments, 1))) {
            Image(systemName: "rectangle.slash")
        } currentValueLabel: {
            Text("\(snapshot.documentsWithRedactions)").font(.headline.weight(.bold))
        }
        .gaugeStyle(.accessoryCircularCapacity)
        .accessibilityLabel("Documents with redactions")
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            Label("MaskID", systemImage: "checkmark.shield.fill").font(.headline).widgetAccentable()
            Text("With redactions").font(.caption)
            Text("\(snapshot.documentsWithRedactions) / \(snapshot.totalDocuments)").font(.headline).monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - iOS 18 Control Widgets (Control Center & Lock Screen Controls)

@available(iOS 18.0, *)
struct MaskIDProtectControl: ControlWidget {
    static let kind = "com.romerodev.shield.protect-control"

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: Self.kind) {
            ControlWidgetButton(action: ShieldWidgetOpenCaptureIntent()) {
                Label("Protect Document", systemImage: "checkmark.shield.fill")
            }
        }
        .displayName("Protect Document")
        .description("Quickly open MaskID to protect a document.")
    }
}

@available(iOS 18.0, *)
struct MaskIDVaultControl: ControlWidget {
    static let kind = "com.romerodev.shield.vault-control"

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: Self.kind) {
            ControlWidgetButton(action: ShieldWidgetOpenVaultIntent()) {
                Label("Open Vault", systemImage: "lock.shield.fill")
            }
        }
        .displayName("Open Vault")
        .description("Quickly access MaskID's encrypted vault.")
    }
}

// MARK: - Widget Bundle Entrypoint

@main
struct ShieldWidgetExtensionBundle: WidgetBundle {
    var body: some Widget {
        ShieldProtectionStatusWidget()
        MaskIDQuickActionsWidget()
        if #available(iOS 18.0, *) {
            MaskIDProtectControl()
            MaskIDVaultControl()
        }
    }
}
