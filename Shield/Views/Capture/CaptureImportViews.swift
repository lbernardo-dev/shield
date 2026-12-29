import SwiftUI
import VisionKit
import PhotosUI
import UniformTypeIdentifiers
import UIKit

// MARK: - DocumentScannerView (VisionKit wrapper)

struct DocumentScannerView: UIViewControllerRepresentable {
    var onScan: ([UIImage]) -> Void
    var onCancel: () -> Void
    var onError: () -> Void
    @Environment(\.colorScheme) private var scheme

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let vc = VNDocumentCameraViewController()
        vc.delegate = context.coordinator
        vc.overrideUserInterfaceStyle = scheme == .dark ? .dark : .light
        vc.view.tintColor = UIColor(ShieldTheme.accentColor(scheme))
        return vc
    }

    func updateUIViewController(_ uiViewController: VNDocumentCameraViewController, context: Context) {
        uiViewController.overrideUserInterfaceStyle = scheme == .dark ? .dark : .light
        uiViewController.view.tintColor = UIColor(ShieldTheme.accentColor(scheme))
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        let parent: DocumentScannerView

        init(_ parent: DocumentScannerView) {
            self.parent = parent
        }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
            guard scan.pageCount > 0 else {
                parent.onCancel()
                return
            }

            var images: [UIImage] = []
            images.reserveCapacity(scan.pageCount)
            for i in 0..<scan.pageCount {
                images.append(scan.imageOfPage(at: i))
            }
            parent.onScan(images)
        }

        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
            parent.onCancel()
        }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) {
            parent.onError()
        }
    }
}

// MARK: - DocumentScannerOverlayView

struct DocumentScannerOverlayView: View {
    let documentType: ScanDocumentType
    let showGuide: Bool
    let lang: AppLanguage
    var onScan: ([UIImage]) -> Void
    var onCancel: () -> Void
    var onError: () -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ZStack {
            DocumentScannerView(onScan: onScan, onCancel: onCancel, onError: onError)
                .ignoresSafeArea()

            if showGuide && documentType != .freeform {
                GeometryReader { geo in
                    let maxW = geo.size.width * 0.84
                    let maxH = geo.size.height * 0.62
                    let rawH = maxW / max(documentType.aspectRatio, 0.1)
                    let frameH = min(rawH, maxH)
                    let frameW = frameH * documentType.aspectRatio
                    let offsetX = (geo.size.width - frameW) / 2
                    let offsetY = max(72, (geo.size.height - frameH) / 2)

                    ZStack {
                        GuideFrameCutout(
                            frameRect: CGRect(x: offsetX, y: offsetY, width: frameW, height: frameH)
                        )
                        .fill(Color.black.opacity(0.45))
                        .ignoresSafeArea()

                        GuideFrameBorder(
                            x: offsetX, y: offsetY, w: frameW, h: frameH, scheme: scheme
                        )

                        if !documentType.fieldHints.isEmpty {
                            ForEach(Array(documentType.fieldHints.enumerated()), id: \.offset) { _, hint in
                                let hx = offsetX + hint.normRect.origin.x * frameW
                                let hy = offsetY + hint.normRect.origin.y * frameH
                                let hw = hint.normRect.width * frameW
                                let hh = hint.normRect.height * frameH

                                ZStack(alignment: .topLeading) {
                                    Rectangle()
                                        .strokeBorder(
                                            Color.white.opacity(0.45),
                                            style: StrokeStyle(lineWidth: 1, dash: [4, 3])
                                        )
                                        .frame(width: hw, height: hh)

                                    Text(hint.label)
                                        .shieldFont(9, weight: .bold)
                                        .foregroundColor(.white.opacity(0.9))
                                        .padding(.horizontal, 4)
                                        .padding(.vertical, 2)
                                        .background(Color.black.opacity(0.6))
                                        .clipShape(RoundedRectangle(cornerRadius: 3))
                                        .offset(y: -16)
                                }
                                .position(x: hx + hw / 2, y: hy + hh / 2)
                            }
                        }

                        VStack(spacing: 4) {
                            Text(documentType.label(lang: lang))
                                .shieldFont(14, weight: .bold)
                                .foregroundStyle(ShieldTheme.onHighlight)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 5)
                                .background(ShieldTheme.highlight, in: .rect(cornerRadius: ShieldTheme.rSM))

                            Text(LanguageManager.shared.t("capture_align_hint", table: "Capture"))
                                .shieldFont(12)
                                .foregroundColor(.white.opacity(0.85))
                        }
                        .position(x: geo.size.width / 2, y: max(36, offsetY - 40))
                    }
                }
                .allowsHitTesting(false)
            }
        }
    }
}

nonisolated private struct GuideFrameCutout: Shape {
    let frameRect: CGRect

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addRect(rect)
        path.addRoundedRect(in: frameRect, cornerSize: CGSize(width: 12, height: 12))
        return path
    }
}

extension GuideFrameCutout {
    func fill(_ content: some ShapeStyle) -> some View {
        self.fill(content, style: FillStyle(eoFill: true))
    }
}

private struct GuideFrameBorder: View {
    let x: CGFloat
    let y: CGFloat
    let w: CGFloat
    let h: CGFloat
    let scheme: ColorScheme

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: ShieldTheme.rMD)
                .stroke(ShieldTheme.highlight, lineWidth: 2)
                .frame(width: w, height: h)
                .position(x: x + w / 2, y: y + h / 2)

            ForEach(corners, id: \.self) { corner in
                cornerTick(at: corner)
            }
        }
    }

    private var corners: [String] { ["tl", "tr", "bl", "br"] }

    private func cornerTick(at corner: String) -> some View {
        let len: CGFloat = 22
        let tl = corner == "tl"
        let tr = corner == "tr"
        let bl = corner == "bl"
        let cx: CGFloat = (tl || bl) ? x : x + w
        let cy: CGFloat = (tl || tr) ? y : y + h
        let hDir: CGFloat = (tl || bl) ? 1 : -1
        let vDir: CGFloat = (tl || tr) ? 1 : -1

        return ZStack {
            Path { p in
                p.move(to: CGPoint(x: cx, y: cy))
                p.addLine(to: CGPoint(x: cx + hDir * len, y: cy))
            }
            .stroke(ShieldTheme.highlight, lineWidth: 3)

            Path { p in
                p.move(to: CGPoint(x: cx, y: cy))
                p.addLine(to: CGPoint(x: cx, y: cy + vDir * len))
            }
            .stroke(ShieldTheme.highlight, lineWidth: 3)
        }
    }
}

// MARK: - PhotoPickerView (PhotosUI wrapper)

struct PhotoPickerView: UIViewControllerRepresentable {
    var onPick: ([UIImage]) -> Void
    var onCancel: () -> Void
    var onError: (CaptureImportError) -> Void
    @Environment(\.colorScheme) private var scheme

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var config = PHPickerConfiguration()
        config.filter = .images
        config.selectionLimit = CaptureImportLimits.production.maximumPages
        config.preferredAssetRepresentationMode = .compatible
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = context.coordinator
        picker.overrideUserInterfaceStyle = scheme == .dark ? .dark : .light
        picker.view.tintColor = UIColor(ShieldTheme.accentColor(scheme))
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {
        uiViewController.overrideUserInterfaceStyle = scheme == .dark ? .dark : .light
        uiViewController.view.tintColor = UIColor(ShieldTheme.accentColor(scheme))
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let parent: PhotoPickerView

        init(_ parent: PhotoPickerView) {
            self.parent = parent
        }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            guard !results.isEmpty else {
                parent.onCancel()
                return
            }

            Task { [weak self] in
                var orderedImages: [UIImage] = []
                orderedImages.reserveCapacity(results.count)
                var failedToLoadImage = false

                for result in results {
                    guard !Task.isCancelled else { return }
                    if let image = await Self.loadImage(from: result.itemProvider) {
                        orderedImages.append(image)
                    } else {
                        failedToLoadImage = true
                    }
                }

                guard let self else { return }
                guard !failedToLoadImage else {
                    parent.onError(.photoReadFailed)
                    return
                }
                if orderedImages.isEmpty {
                    parent.onCancel()
                } else {
                    parent.onPick(orderedImages)
                }
            }
        }

        private static func loadImage(from provider: NSItemProvider) async -> UIImage? {
            let typeIdentifier = UTType.image.identifier
            if provider.hasItemConformingToTypeIdentifier(typeIdentifier),
               let data = await withCheckedContinuation({ continuation in
                provider.loadDataRepresentation(forTypeIdentifier: typeIdentifier) { data, _ in
                    continuation.resume(returning: data)
                }
               }),
               let image = CaptureImportPipeline.downsampleImage(
                    data: data,
                    maximumDimension: CaptureImportLimits.production.maximumPixelDimension
               ) {
                return image
            }

            guard provider.canLoadObject(ofClass: UIImage.self) else { return nil }
            return await loadUIImage(from: provider)
        }

        private static func loadUIImage(from provider: NSItemProvider) async -> UIImage? {
            await withCheckedContinuation { continuation in
                provider.loadObject(ofClass: UIImage.self) { object, _ in
                    continuation.resume(returning: object as? UIImage)
                }
            }
        }
    }
}

// MARK: - FilesPickerView (UIDocumentPickerViewController wrapper)

struct FilesPickerView: UIViewControllerRepresentable {
    var allowsMultipleSelection = true
    var onPick: ([URL]) -> Void
    var onCancel: () -> Void
    @Environment(\.colorScheme) private var scheme

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let types: [UTType] = [.pdf, .image, .jpeg, .png, .tiff]
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: types)
        picker.delegate = context.coordinator
        picker.allowsMultipleSelection = allowsMultipleSelection
        picker.overrideUserInterfaceStyle = scheme == .dark ? .dark : .light
        picker.view.tintColor = UIColor(ShieldTheme.accentColor(scheme))
        return picker
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {
        uiViewController.overrideUserInterfaceStyle = scheme == .dark ? .dark : .light
        uiViewController.view.tintColor = UIColor(ShieldTheme.accentColor(scheme))
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    class Coordinator: NSObject, UIDocumentPickerDelegate {
        let parent: FilesPickerView

        init(_ parent: FilesPickerView) {
            self.parent = parent
        }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            guard !urls.isEmpty else {
                parent.onCancel()
                return
            }
            parent.onPick(urls)
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            parent.onCancel()
        }
    }
}

// MARK: - Image Normalization

extension UIImage {
    nonisolated func normalizedForShield() -> UIImage {
        if self.imageOrientation == .up && self.cgImage != nil {
            return self
        }
        let format = UIGraphicsImageRendererFormat()
        format.scale = self.scale
        let renderer = UIGraphicsImageRenderer(size: self.size, format: format)
        return renderer.image { _ in
            self.draw(in: CGRect(origin: .zero, size: self.size))
        }
    }
}
