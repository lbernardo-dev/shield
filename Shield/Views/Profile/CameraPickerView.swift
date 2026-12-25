import AVFoundation
import SwiftUI
import UIKit

// MARK: - CameraPickerView

struct CameraPickerView: View {
    @Binding var image: UIImage?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Environment(\.openURL) private var openURL
    @State private var authorizationStatus = AVCaptureDevice.authorizationStatus(for: .video)

    private var strings: LanguageManager { .shared }

    var body: some View {
        Group {
            if !UIImagePickerController.isSourceTypeAvailable(.camera) {
                UIKitCameraPicker(image: $image, useLibrary: true)
            } else {
                switch authorizationStatus {
                case .authorized:
                    UIKitCameraPicker(image: $image, useLibrary: false)
                case .notDetermined:
                    ZStack {
                        ShieldTheme.pageBackground(scheme).ignoresSafeArea()
                        ProgressView()
                            .tint(ShieldTheme.accentColor(scheme))
                    }
                    .task {
                        _ = await AVCaptureDevice.requestAccess(for: .video)
                        authorizationStatus = AVCaptureDevice.authorizationStatus(for: .video)
                    }
                case .denied, .restricted:
                    NavigationStack {
                        ZStack {
                            SeasonalThemeBackdrop()
                            ShieldStateView(
                                kind: .error,
                                mood: .listening,
                                title: strings.capture("capture_camera_denied_title"),
                                message: strings.capture("capture_camera_denied_message"),
                                actionLabel: strings.capture("capture_open_settings")
                            ) {
                                if let url = URL(string: UIApplication.openSettingsURLString) {
                                    openURL(url)
                                }
                            }
                            .padding(ShieldTheme.s5)
                        }
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button(strings.common("common_close"), systemImage: "xmark") { dismiss() }
                            }
                        }
                    }
                @unknown default:
                    UIKitCameraPicker(image: $image, useLibrary: true)
                }
            }
        }
    }
}

private struct UIKitCameraPicker: UIViewControllerRepresentable {
    @Binding var image: UIImage?
    let useLibrary: Bool
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.overrideUserInterfaceStyle = scheme == .dark ? .dark : .light
        picker.view.tintColor = UIColor(ShieldTheme.accentColor(scheme))
        if !useLibrary && UIImagePickerController.isSourceTypeAvailable(.camera) {
            picker.sourceType = .camera
            picker.cameraDevice = .front
            picker.allowsEditing = true
        } else {
            picker.sourceType = .photoLibrary
            picker.allowsEditing = true
        }
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {
        uiViewController.overrideUserInterfaceStyle = scheme == .dark ? .dark : .light
        uiViewController.view.tintColor = UIColor(ShieldTheme.accentColor(scheme))
    }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: UIKitCameraPicker

        init(_ parent: UIKitCameraPicker) { self.parent = parent }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            if let edited = info[.editedImage] as? UIImage {
                parent.image = edited
            } else if let original = info[.originalImage] as? UIImage {
                parent.image = original
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}
