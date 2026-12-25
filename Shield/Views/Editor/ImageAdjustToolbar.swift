import SwiftUI

// MARK: - ImageAdjustToolbar

/// Turn, straighten and improve the page. One control at a time, so the document stays visible.
struct ImageAdjustToolbar: View {
    @ObservedObject var vm: EditorViewModel
    let onOpenScanReview: () -> Void

    @State private var control = Control.brightness
    @State private var adjustmentBaseline: ImageAdjustment? = nil

    enum Control: String, CaseIterable, Identifiable {
        case brightness, contrast, saturation, sharpness, crop_top, crop_bottom, crop_left, crop_right
        var id: String { rawValue }

        var title: String {
            let strings = LanguageManager.shared
            switch self {
            case .crop_top, .crop_bottom, .crop_left, .crop_right:
                let side = rawValue.replacingOccurrences(of: "crop_", with: "")
                return strings.editor("editor_adjust_crop") + ": " + strings.editor("editor_adjust_\(side)")
            default: return strings.editor("editor_adjust_\(rawValue)")
            }
        }

        var icon: String {
            switch self {
            case .brightness: "sun.max"
            case .contrast: "circle.lefthalf.filled"
            case .saturation: "paintpalette"
            case .sharpness: "wand.and.rays"
            default: "crop"
            }
        }

        var path: WritableKeyPath<ImageAdjustment, Double> {
            switch self {
            case .brightness: \.brightness
            case .contrast: \.contrast
            case .saturation: \.saturation
            case .sharpness: \.sharpness
            case .crop_top: \.cropTop
            case .crop_bottom: \.cropBottom
            case .crop_left: \.cropLeft
            case .crop_right: \.cropRight
            }
        }

        var range: ClosedRange<Double> {
            switch self {
            case .brightness: -0.5...0.5
            case .contrast: 0.5...2
            case .saturation: 0...2
            case .sharpness: 0...1
            default: 0...0.4
            }
        }
    }

    private var strings: LanguageManager { .shared }

    private var value: Binding<Double> {
        Binding(
            get: { vm.imageAdjustment[keyPath: control.path] },
            set: {
                if adjustmentBaseline == nil {
                    adjustmentBaseline = vm.imageAdjustment
                }
                var adjustment = vm.imageAdjustment
                adjustment[keyPath: control.path] = $0
                vm.updateAdjustment(adjustment, deferGeometryReview: true)
            }
        )
    }

    var body: some View {
        VStack(spacing: ShieldTheme.s2) {
            DockSlider(
                title: control.title, value: value, range: control.range,
                neutral: ImageAdjustment.default[keyPath: control.path]
            ) { editing in
                if editing {
                    if adjustmentBaseline == nil {
                        adjustmentBaseline = vm.imageAdjustment
                    }
                } else {
                    if let baseline = adjustmentBaseline {
                        vm.commitAdjustment(baseline)
                        adjustmentBaseline = nil
                    } else {
                        vm.commitCurrentStateToHistory()
                    }
                }
            }

            DockChips {
                    if !vm.imageAdjustment.isDefault {
                        ToolChip(title: strings.common("common_reset"), icon: "arrow.counterclockwise") {
                            vm.resetAdjustment()
                        }
                    }
                    ToolChip(title: strings.editor("editor_adjust_rotate_90"), icon: "rotate.right") {
                        vm.rotateImage90CW()
                    }
                    ForEach(Control.allCases) { item in
                        ToolChip(title: item.title, icon: item.icon, state: item == control ? .selected : .normal) {
                            control = item
                        }
                    }
                    ToolChip(title: strings.editor("editor_adjust_flip_h"), icon: "arrow.left.and.right") {
                        vm.flipImageHorizontal()
                    }
                    ToolChip(title: strings.editor("editor_adjust_flip_v"), icon: "arrow.up.and.down") {
                        vm.flipImageVertical()
                    }
                    ToolChip(
                        title: strings.capture("capture_adjustments"), icon: "camera.filters", action: onOpenScanReview)
            }
        }
    }
}
