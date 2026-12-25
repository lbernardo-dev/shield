import SwiftUI
import UniformTypeIdentifiers

/// Saves what is shared, encrypted, and says how it went. A share extension cannot open its app,
/// so the last step is told to the person instead of pretending it happened.
final class ShareViewController: UIViewController {
    private let state = ShareState()

    override func viewDidLoad() {
        super.viewDidLoad()
        let host = UIHostingController(rootView: ShareView(state: state) { [weak self] in
            self?.extensionContext?.completeRequest(returningItems: nil)
        })
        addChild(host)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(host.view)
        host.didMove(toParent: self)

        let providers = (extensionContext?.inputItems ?? [])
            .compactMap { $0 as? NSExtensionItem }
            .flatMap { $0.attachments ?? [] }
        Task { await state.save(providers) }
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
        // One at a time: an extension has little memory and each file is encrypted whole.
        for provider in providers {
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
            // The temporary file avoids holding a second copy; some providers only offer bytes.
            _ = provider.loadFileRepresentation(forTypeIdentifier: type.identifier) { url, _ in
                if let url {
                    let size = (try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0
                    if size > SharedImportStore.maximumBytes {
                        return continuation.resume(returning: .fileTooLarge)
                    }
                    if let data = try? Data(contentsOf: url, options: [.mappedIfSafe]) {
                        return continuation.resume(
                            returning: enqueue(data, name: suggestedName ?? url.lastPathComponent, type: type))
                    }
                }
                _ = provider.loadDataRepresentation(forTypeIdentifier: type.identifier) { data, _ in
                    continuation.resume(returning: enqueue(data ?? Data(), name: suggestedName ?? "", type: type))
                }
            }
        }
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
    let onClose: () -> Void

    private let accent = Color(red: 0.13, green: 0.78, blue: 0.85)

    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            if state.isSaving {
                ProgressView().controlSize(.large)
                Text("share_saving").font(.title3.weight(.bold))
            } else {
                Image(systemName: state.saved > 0 ? "checkmark.shield.fill" : "exclamationmark.triangle.fill")
                    .font(.system(size: 52, weight: .semibold))
                    .foregroundStyle(state.saved > 0 ? accent : .orange)
                    .accessibilityHidden(true)
                VStack(spacing: 8) {
                    Text(title).font(.title2.weight(.bold))
                    if state.saved > 0 {
                        Text("share_saved_next").foregroundStyle(.secondary)
                    }
                    if let error = state.error {
                        Text(NSLocalizedString(error.messageKey, comment: "")).foregroundStyle(.secondary)
                    }
                }
            }
            Spacer()
            if !state.isSaving {
                Button(action: onClose) {
                    Text("share_done")
                        .font(.headline)
                        .foregroundStyle(Color(red: 0.02, green: 0.07, blue: 0.12))
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .background(accent, in: .rect(cornerRadius: 16))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("share.done")
            }
        }
        .multilineTextAlignment(.center)
        .padding(24)
        .frame(maxWidth: 520, maxHeight: .infinity)
        .frame(maxWidth: .infinity)
        .background(Color(.systemBackground))
        .onChange(of: state.isSaving) { _, isSaving in
            if !isSaving { AccessibilityNotification.ScreenChanged().post() }
        }
    }

    private var title: String {
        guard state.saved > 0 else { return NSLocalizedString("share_failed", comment: "") }
        guard state.saved < state.total else { return NSLocalizedString("share_saved", comment: "") }
        return String(format: NSLocalizedString("share_saved_some", comment: ""), state.saved, state.total)
    }
}
