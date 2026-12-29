import ImageIO
import SwiftUI
import UniformTypeIdentifiers

/// Saves what is shared, encrypted, and says how it went. A share extension cannot open its app,
/// so the last step is told to the person instead of pretending it happened.
final class ShareViewController: UIViewController {
    private let state = ShareState()
    private var saveTask: Task<Void, Never>?

    override func viewDidLoad() {
        super.viewDidLoad()
        let prefs = SharedExtensionPreferences.load()
        overrideUserInterfaceStyle = prefs.userInterfaceStyle

        let host = UIHostingController(rootView: ShareView(
            state: state,
            prefs: prefs,
            onCancel: { [weak self] in
                self?.saveTask?.cancel()
                self?.extensionContext?.cancelRequest(
                    withError: NSError(domain: NSCocoaErrorDomain, code: NSUserCancelledError)
                )
            },
            onClose: { [weak self] in
                self?.extensionContext?.completeRequest(returningItems: nil)
            }
        ))
        addChild(host)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(host.view)
        host.didMove(toParent: self)

        let providers = (extensionContext?.inputItems ?? [])
            .compactMap { $0 as? NSExtensionItem }
            .flatMap { $0.attachments ?? [] }
        saveTask = Task { await state.save(providers) }
    }

    deinit {
        saveTask?.cancel()
    }
}

private struct SharedExtensionPreferences {
    let locale: Locale
    let isHalloween: Bool
    let appearance: String

    var colorScheme: ColorScheme? {
        switch appearance {
        case "dark": .dark
        case "light": .light
        default: nil
        }
    }

    var userInterfaceStyle: UIUserInterfaceStyle {
        switch appearance {
        case "dark": .dark
        case "light": .light
        default: .unspecified
        }
    }

    func accent(for scheme: ColorScheme) -> Color {
        if isHalloween {
            return scheme == .dark
                ? Color(red: 0.98, green: 0.45, blue: 0.09)
                : Color(red: 0.76, green: 0.25, blue: 0.05)
        }
        return scheme == .dark
            ? Color(red: 0.953, green: 0.776, blue: 0.247)
            : Color(red: 0.090, green: 0.196, blue: 0.290)
    }

    func background(for scheme: ColorScheme) -> Color {
        if isHalloween { return Color(.systemBackground) }
        return scheme == .dark ? Color(red: 0.063, green: 0.149, blue: 0.122) : Color(red: 0.863, green: 0.922, blue: 0.886)
    }

    func localized(_ key: String) -> String {
        let code = locale.language.languageCode?.identifier ?? "en"
        if let path = Bundle.main.path(forResource: code, ofType: "lproj"),
           let bundle = Bundle(path: path) {
            return bundle.localizedString(forKey: key, value: nil, table: nil)
        }
        return NSLocalizedString(key, comment: "")
    }

    static func load() -> SharedExtensionPreferences {
        let defaults = UserDefaults(suiteName: SharedImportStore.appGroupIdentifier)
        let languageCode: String
        if defaults?.bool(forKey: "shield.language.isManualOverride") == true,
           let saved = defaults?.string(forKey: "shield.language"), !saved.isEmpty {
            languageCode = saved
        } else {
            languageCode = Bundle.preferredLocalizations(from: ["es", "en"]).first ?? "en"
        }
        let theme = defaults?.string(forKey: "maskid.shared.activeThemeID") ?? "base"
        let appearance = defaults?.string(forKey: "maskid.shared.appearance") ?? "system"
        return SharedExtensionPreferences(
            locale: Locale(identifier: languageCode),
            isHalloween: theme == "halloween2026",
            appearance: appearance
        )
    }
}

@MainActor
final class ShareState: ObservableObject {
    @Published private(set) var isSaving = true
    @Published private(set) var saved = 0
    @Published private(set) var total = 0
    @Published private(set) var error: SharedImportStoreError?

    func save(_ providers: [NSItemProvider]) async {
        total = providers.count
        for provider in providers {
            if Task.isCancelled { return }
            if let failure = await Self.store(provider) { error = failure } else { saved += 1 }
        }
        if providers.isEmpty { error = .unsupportedFile }
        isSaving = false
    }

    private static func store(_ provider: NSItemProvider) async -> SharedImportStoreError? {
        let type: UTType = provider.hasItemConformingToTypeIdentifier(UTType.pdf.identifier) ? .pdf : .image
        guard provider.hasItemConformingToTypeIdentifier(type.identifier) else { return .unsupportedFile }
        let suggestedName = provider.suggestedName
        return await withCheckedContinuation { continuation in
            _ = provider.loadFileRepresentation(forTypeIdentifier: type.identifier) { url, _ in
                if let url {
                    let size = (try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0
                    if size > SharedImportStore.maximumBytes {
                        return continuation.resume(returning: .fileTooLarge)
                    }
                    if let result = Self.enqueueFile(at: url, name: suggestedName ?? url.lastPathComponent, type: type) {
                        return continuation.resume(returning: result)
                    }
                }
                _ = provider.loadDataRepresentation(forTypeIdentifier: type.identifier) { data, _ in
                    guard let data else { return continuation.resume(returning: .unsupportedFile) }
                    let prepared = type == .image ? Self.downsampleIfNeeded(data) : data
                    continuation.resume(returning: enqueue(prepared, name: suggestedName ?? "", type: type))
                }
            }
        }
    }

    private nonisolated static func enqueueFile(at url: URL, name: String, type: UTType) -> SharedImportStoreError?? {
        autoreleasepool {
            guard let raw = try? Data(contentsOf: url, options: [.mappedIfSafe]) else { return nil }
            let prepared = type == .image ? downsampleIfNeeded(raw) : raw
            return .some(enqueue(prepared, name: name, type: type))
        }
    }

    /// Prevents huge camera RAW/HEIC images from hitting the Share Extension ~120 MB memory ceiling.
    private nonisolated static func downsampleIfNeeded(_ data: Data, maxBytes: Int = 8_000_000) -> Data {
        guard data.count > maxBytes,
              let source = CGImageSourceCreateWithData(data as CFData, nil) else { return data }
        let opts: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 2800
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, opts as CFDictionary) else { return data }
        let output = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(output, UTType.jpeg.identifier as CFString, 1, nil) else {
            return data
        }
        CGImageDestinationAddImage(dest, cgImage, [kCGImageDestinationLossyCompressionQuality as String: 0.88] as CFDictionary)
        return CGImageDestinationFinalize(dest) ? (output as Data) : data
    }

    private nonisolated static func enqueue(_ data: Data, name: String, type: UTType) -> SharedImportStoreError? {
        do {
            try SharedImportStore.enqueue(data: data, fileName: name, typeIdentifier: type.identifier)
            return nil
        } catch {
            return (error as? SharedImportStoreError) ?? .encryptionFailed
        }
    }
}

private struct ShareView: View {
    @ObservedObject var state: ShareState
    let prefs: SharedExtensionPreferences
    let onCancel: () -> Void
    let onClose: () -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let accent = prefs.accent(for: scheme)
        VStack(spacing: 20) {
            Spacer()
            if state.isSaving {
                ProgressView().controlSize(.large).tint(accent)
                Text(prefs.localized("share_saving")).font(.title3.weight(.bold))
            } else {
                Image(systemName: state.saved > 0 ? "checkmark.shield.fill" : "exclamationmark.triangle.fill")
                    .font(.system(size: 52, weight: .semibold))
                    .foregroundStyle(state.saved > 0 ? accent : .orange)
                    .accessibilityHidden(true)
                VStack(spacing: 8) {
                    Text(title).font(.title2.weight(.bold))
                    if state.saved > 0 {
                        Text(prefs.localized("share_saved_next")).foregroundStyle(.secondary)
                    }
                    if let error = state.error {
                        Text(prefs.localized(error.messageKey)).foregroundStyle(.secondary)
                    }
                }
            }
            Spacer()
            if state.isSaving {
                Button(role: .cancel, action: onCancel) {
                    Text(prefs.localized("share_cancel"))
                        .font(.headline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, minHeight: 48)
                }
                .buttonStyle(.plain)
            } else {
                Button(action: onClose) {
                    Text(prefs.localized("share_done"))
                        .font(.headline)
                        .foregroundStyle(scheme == .dark ? Color(red: 0.02, green: 0.07, blue: 0.12) : .white)
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .background(accent, in: .rect(cornerRadius: 8))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("share.done")
            }
        }
        .multilineTextAlignment(.center)
        .padding(24)
        .frame(maxWidth: 520, maxHeight: .infinity)
        .frame(maxWidth: .infinity)
        .background(prefs.background(for: scheme))
        .preferredColorScheme(prefs.colorScheme)
        .environment(\.locale, prefs.locale)
        .onChange(of: state.isSaving) { _, isSaving in
            if !isSaving { AccessibilityNotification.ScreenChanged().post() }
        }
    }

    private var title: String {
        guard state.saved > 0 else { return prefs.localized("share_failed") }
        guard state.saved < state.total else { return prefs.localized("share_saved") }
        return String(format: prefs.localized("share_saved_some"), state.saved, state.total)
    }
}
