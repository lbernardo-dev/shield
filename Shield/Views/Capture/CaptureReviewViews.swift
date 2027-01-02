import SwiftUI
import Vision
import UIKit
import CoreImage
import CoreImage.CIFilterBuiltins

// MARK: - Scan Review + Image Adjustments

enum ScanFilterPreset: String, CaseIterable, Identifiable, Sendable {
    case original
    case auto
    case blackWhite
    case highContrast

    var id: String { rawValue }

    func label() -> String {
        switch self {
        case .original: return LanguageManager.shared.capture("capture_filter_original")
        case .auto: return LanguageManager.shared.capture("capture_filter_auto")
        case .blackWhite: return LanguageManager.shared.capture("capture_black_white")
        case .highContrast: return LanguageManager.shared.capture("capture_high_contrast")
        }
    }
}

enum ScanAdjustmentPreset: String, CaseIterable, Identifiable {
    case document
    case photo
    case grayscale

    var id: String { rawValue }

    func label() -> String {
        switch self {
        case .document: return LanguageManager.shared.capture("capture_document")
        case .photo: return LanguageManager.shared.capture("capture_photo")
        case .grayscale: return LanguageManager.shared.capture("capture_grayscale_strong")
        }
    }

    func adjustment() -> ScanPageAdjustment {
        switch self {
        case .document:
            return ScanPageAdjustment(
                filterPreset: .auto,
                straightenDegrees: 0,
                rotationDegrees: 0,
                perspectiveTopInset: 0,
                perspectiveBottomInset: 0,
                perspectiveSkew: 0,
                perspectiveTopYOffset: 0,
                perspectiveBottomYOffset: 0,
                cropLeft: 0,
                cropRight: 0,
                cropTop: 0,
                cropBottom: 0,
                brightness: 0.02,
                contrast: 1.25,
                sharpness: 0.4,
                noiseReduction: 0.02
            )
        case .photo:
            return ScanPageAdjustment(
                filterPreset: .original,
                straightenDegrees: 0,
                rotationDegrees: 0,
                perspectiveTopInset: 0,
                perspectiveBottomInset: 0,
                perspectiveSkew: 0,
                perspectiveTopYOffset: 0,
                perspectiveBottomYOffset: 0,
                cropLeft: 0,
                cropRight: 0,
                cropTop: 0,
                cropBottom: 0,
                brightness: 0,
                contrast: 1.08,
                sharpness: 0.18,
                noiseReduction: 0
            )
        case .grayscale:
            return ScanPageAdjustment(
                filterPreset: .highContrast,
                straightenDegrees: 0,
                rotationDegrees: 0,
                perspectiveTopInset: 0,
                perspectiveBottomInset: 0,
                perspectiveSkew: 0,
                perspectiveTopYOffset: 0,
                perspectiveBottomYOffset: 0,
                cropLeft: 0,
                cropRight: 0,
                cropTop: 0,
                cropBottom: 0,
                brightness: 0.05,
                contrast: 1.52,
                sharpness: 0.6,
                noiseReduction: 0.03
            )
        }
    }
}

struct ScanPageAdjustment: Equatable, Sendable {
    var filterPreset: ScanFilterPreset = .auto
    var straightenDegrees: Double = 0
    var rotationDegrees: Double = 0
    var perspectiveTopInset: Double = 0
    var perspectiveBottomInset: Double = 0
    var perspectiveSkew: Double = 0
    var perspectiveTopYOffset: Double = 0
    var perspectiveBottomYOffset: Double = 0
    var quad: ScanQuad? = nil
    var cropLeft: Double = 0
    var cropRight: Double = 0
    var cropTop: Double = 0
    var cropBottom: Double = 0
    var brightness: Double = 0
    var contrast: Double = 1.0
    var sharpness: Double = 0
    var noiseReduction: Double = 0

    static let `default` = ScanPageAdjustment()

    var hasAdjustments: Bool {
        self != .default
    }

    /// Takes colour and light from another adjustment and keeps this page's own crop and rotation.
    func withLook(of other: ScanPageAdjustment) -> ScanPageAdjustment {
        var result = self
        result.filterPreset = other.filterPreset
        result.brightness = other.brightness
        result.contrast = other.contrast
        result.sharpness = other.sharpness
        result.noiseReduction = other.noiseReduction
        return result
    }
}

extension ScanPageAdjustment {
    init(documentTransform transform: DocumentPageTransform) {
        self.init(
            filterPreset: ScanFilterPreset(rawValue: transform.filterPreset) ?? .original,
            straightenDegrees: transform.straightenDegrees,
            rotationDegrees: transform.rotationDegrees,
            perspectiveTopInset: transform.perspectiveTopInset,
            perspectiveBottomInset: transform.perspectiveBottomInset,
            perspectiveSkew: transform.perspectiveSkew,
            perspectiveTopYOffset: transform.perspectiveTopYOffset,
            perspectiveBottomYOffset: transform.perspectiveBottomYOffset,
            quad: transform.quad.map {
                ScanQuad(
                    topLeft: $0.topLeft,
                    topRight: $0.topRight,
                    bottomLeft: $0.bottomLeft,
                    bottomRight: $0.bottomRight
                )
            },
            cropLeft: transform.cropLeft,
            cropRight: transform.cropRight,
            cropTop: transform.cropTop,
            cropBottom: transform.cropBottom,
            brightness: transform.brightness,
            contrast: transform.contrast,
            sharpness: transform.sharpness,
            noiseReduction: transform.noiseReduction
        )
    }

    var documentTransform: DocumentPageTransform {
        DocumentPageTransform(
            filterPreset: filterPreset.rawValue,
            straightenDegrees: straightenDegrees,
            rotationDegrees: rotationDegrees,
            perspectiveTopInset: perspectiveTopInset,
            perspectiveBottomInset: perspectiveBottomInset,
            perspectiveSkew: perspectiveSkew,
            perspectiveTopYOffset: perspectiveTopYOffset,
            perspectiveBottomYOffset: perspectiveBottomYOffset,
            quad: quad.map {
                DocumentNormalizedQuad(
                    topLeft: $0.topLeft,
                    topRight: $0.topRight,
                    bottomLeft: $0.bottomLeft,
                    bottomRight: $0.bottomRight
                )
            },
            cropLeft: cropLeft,
            cropRight: cropRight,
            cropTop: cropTop,
            cropBottom: cropBottom,
            brightness: brightness,
            contrast: contrast,
            sharpness: sharpness,
            noiseReduction: noiseReduction
        )
    }
}

struct ScanQuad: Equatable, Sendable {
    var topLeft: CGPoint
    var topRight: CGPoint
    var bottomLeft: CGPoint
    var bottomRight: CGPoint

    static let identity = ScanQuad(
        topLeft: CGPoint(x: 0.05, y: 0.05),
        topRight: CGPoint(x: 0.95, y: 0.05),
        bottomLeft: CGPoint(x: 0.05, y: 0.95),
        bottomRight: CGPoint(x: 0.95, y: 0.95)
    )
}

nonisolated enum ScanImageProcessor {
    static let context = CIContext(options: [.useSoftwareRenderer: false])

    static func apply(_ image: UIImage, adjustment: ScanPageAdjustment, previewMaxDimension: CGFloat? = nil) -> UIImage? {
        guard let cg = image.cgImage else { return image }
        var ci = CIImage(cgImage: cg)

        if let previewMaxDimension, previewMaxDimension > 0 {
            let extent = ci.extent
            let longestSide = max(extent.width, extent.height)
            if longestSide > previewMaxDimension {
                let scale = previewMaxDimension / longestSide
                ci = ci.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
            }
        }

        ci = applyPreset(ci, preset: adjustment.filterPreset)

        if abs(adjustment.straightenDegrees) > 0.001 {
            let angle = adjustment.straightenDegrees * .pi / 180
            ci = ci.applyingFilter("CIStraightenFilter", parameters: [kCIInputAngleKey: angle])
        }

        if hasPerspectiveAdjustments(adjustment) {
            ci = applyPerspective(ci, adjustment: adjustment)
        }

        let extent = ci.extent
        let left = extent.width * adjustment.cropLeft
        let right = extent.width * adjustment.cropRight
        let top = extent.height * adjustment.cropTop
        let bottom = extent.height * adjustment.cropBottom
        let cropRect = CGRect(
            x: extent.minX + left,
            y: extent.minY + bottom,
            width: max(20, extent.width - left - right),
            height: max(20, extent.height - top - bottom)
        )
        ci = ci.cropped(to: cropRect)

        let color = CIFilter.colorControls()
        color.inputImage = ci
        color.brightness = Float(adjustment.brightness)
        color.contrast = Float(adjustment.contrast)
        color.saturation = 1.0
        ci = color.outputImage ?? ci

        if adjustment.sharpness > 0.001 {
            let sharpen = CIFilter.sharpenLuminance()
            sharpen.inputImage = ci
            sharpen.sharpness = Float(adjustment.sharpness)
            sharpen.radius = 0.8
            ci = sharpen.outputImage ?? ci
        }

        if adjustment.noiseReduction > 0.001 {
            let noise = CIFilter.noiseReduction()
            noise.inputImage = ci
            noise.noiseLevel = Float(adjustment.noiseReduction)
            noise.sharpness = 0.4
            ci = noise.outputImage ?? ci
        }

        guard let out = context.createCGImage(ci, from: ci.extent) else { return nil }
        let rendered = UIImage(cgImage: out)

        if abs(adjustment.rotationDegrees) < 0.001 { return rendered }
        return rotate(image: rendered, degrees: adjustment.rotationDegrees)
    }

    private static func applyPreset(_ image: CIImage, preset: ScanFilterPreset) -> CIImage {
        switch preset {
        case .original:
            return image
        case .auto:
            let color = CIFilter.colorControls()
            color.inputImage = image
            color.saturation = 0
            color.brightness = 0.03
            color.contrast = 1.16
            return color.outputImage ?? image
        case .blackWhite:
            let mono = CIFilter.colorControls()
            mono.inputImage = image
            mono.saturation = 0
            mono.brightness = 0.05
            mono.contrast = 1.32
            return mono.outputImage ?? image
        case .highContrast:
            let color = CIFilter.colorControls()
            color.inputImage = image
            color.saturation = 0
            color.brightness = 0.08
            color.contrast = 1.55
            return color.outputImage ?? image
        }
    }

    private static func hasPerspectiveAdjustments(_ adjustment: ScanPageAdjustment) -> Bool {
        adjustment.quad != nil ||
        abs(adjustment.perspectiveTopInset) > 0.0001 ||
        abs(adjustment.perspectiveBottomInset) > 0.0001 ||
        abs(adjustment.perspectiveSkew) > 0.0001 ||
        abs(adjustment.perspectiveTopYOffset) > 0.0001 ||
        abs(adjustment.perspectiveBottomYOffset) > 0.0001
    }

    private static func applyPerspective(_ image: CIImage, adjustment: ScanPageAdjustment) -> CIImage {
        let extent = image.extent
        guard extent.width > 10, extent.height > 10 else { return image }

        if let quad = adjustment.quad {
            let w = extent.width
            let h = extent.height
            let filter = CIFilter.perspectiveCorrection()
            filter.inputImage = image
            filter.topLeft = CGPoint(x: extent.minX + quad.topLeft.x * w, y: extent.minY + (1 - quad.topLeft.y) * h)
            filter.topRight = CGPoint(x: extent.minX + quad.topRight.x * w, y: extent.minY + (1 - quad.topRight.y) * h)
            filter.bottomLeft = CGPoint(x: extent.minX + quad.bottomLeft.x * w, y: extent.minY + (1 - quad.bottomLeft.y) * h)
            filter.bottomRight = CGPoint(x: extent.minX + quad.bottomRight.x * w, y: extent.minY + (1 - quad.bottomRight.y) * h)
            return filter.outputImage ?? image
        }

        let width = extent.width
        let height = extent.height

        let topInset = width * CGFloat(clamp(adjustment.perspectiveTopInset, min: 0, max: 0.42))
        let bottomInset = width * CGFloat(clamp(adjustment.perspectiveBottomInset, min: 0, max: 0.42))
        let skew = width * CGFloat(clamp(adjustment.perspectiveSkew, min: -0.2, max: 0.2))
        let topYOffset = height * CGFloat(clamp(adjustment.perspectiveTopYOffset, min: 0, max: 0.3))
        let bottomYOffset = height * CGFloat(clamp(adjustment.perspectiveBottomYOffset, min: 0, max: 0.3))

        var topLeftX = extent.minX + topInset + max(0, skew)
        var topRightX = extent.maxX - topInset + min(0, skew)
        var bottomLeftX = extent.minX + bottomInset - min(0, skew)
        var bottomRightX = extent.maxX - bottomInset - max(0, skew)

        let minGap = width * 0.25
        if topRightX - topLeftX < minGap {
            let cx = (topRightX + topLeftX) * 0.5
            topLeftX = cx - minGap * 0.5
            topRightX = cx + minGap * 0.5
        }
        if bottomRightX - bottomLeftX < minGap {
            let cx = (bottomRightX + bottomLeftX) * 0.5
            bottomLeftX = cx - minGap * 0.5
            bottomRightX = cx + minGap * 0.5
        }

        let topY = extent.maxY - topYOffset
        let bottomY = extent.minY + bottomYOffset
        guard topY - bottomY > height * 0.25 else { return image }

        let filter = CIFilter.perspectiveCorrection()
        filter.inputImage = image
        filter.topLeft = CGPoint(x: topLeftX, y: topY)
        filter.topRight = CGPoint(x: topRightX, y: topY)
        filter.bottomLeft = CGPoint(x: bottomLeftX, y: bottomY)
        filter.bottomRight = CGPoint(x: bottomRightX, y: bottomY)
        return filter.outputImage ?? image
    }

    private static func clamp(_ value: Double, min: Double, max: Double) -> Double {
        Swift.max(min, Swift.min(max, value))
    }

    private static func rotate(image: UIImage, degrees: Double) -> UIImage? {
        let radians = CGFloat(degrees * .pi / 180)
        let oldSize = image.size
        let rotatedBounds = CGRect(origin: .zero, size: oldSize)
            .applying(CGAffineTransform(rotationAngle: radians))
        let newSize = CGSize(width: abs(rotatedBounds.width), height: abs(rotatedBounds.height))

        let format = UIGraphicsImageRendererFormat()
        format.scale = image.scale
        format.opaque = false
        return UIGraphicsImageRenderer(size: newSize, format: format).image { ctx in
            let cgCtx = ctx.cgContext
            cgCtx.translateBy(x: newSize.width * 0.5, y: newSize.height * 0.5)
            cgCtx.rotate(by: radians)
            image.draw(in: CGRect(x: -oldSize.width / 2, y: -oldSize.height / 2, width: oldSize.width, height: oldSize.height))
        }
    }
}

struct FourPointPerspectiveEditor: View {
    private enum Corner {
        case topLeft
        case topRight
        case bottomLeft
        case bottomRight
    }

    @Binding var quad: ScanQuad
    let imageSize: CGSize
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Path { path in
                    let tl = point(quad.topLeft, in: geo.size)
                    let tr = point(quad.topRight, in: geo.size)
                    let bl = point(quad.bottomLeft, in: geo.size)
                    let br = point(quad.bottomRight, in: geo.size)
                    path.move(to: tl)
                    path.addLine(to: tr)
                    path.addLine(to: br)
                    path.addLine(to: bl)
                    path.closeSubpath()
                }
                .stroke(ShieldTheme.accentColor(scheme), style: StrokeStyle(lineWidth: 2, dash: [6, 3]))

                handle(position: point(quad.topLeft, in: geo.size)) { location in
                    update(.topLeft, with: location, in: geo.size)
                }
                handle(position: point(quad.topRight, in: geo.size)) { location in
                    update(.topRight, with: location, in: geo.size)
                }
                handle(position: point(quad.bottomLeft, in: geo.size)) { location in
                    update(.bottomLeft, with: location, in: geo.size)
                }
                handle(position: point(quad.bottomRight, in: geo.size)) { location in
                    update(.bottomRight, with: location, in: geo.size)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .coordinateSpace(name: "quad-editor")
        }
    }

    private func point(_ normalized: CGPoint, in size: CGSize) -> CGPoint {
        CGPoint(x: normalized.x * size.width, y: normalized.y * size.height)
    }

    private func update(_ corner: Corner, with location: CGPoint, in size: CGSize) {
        guard size.width > 1, size.height > 1 else { return }

        let normalized = CGPoint(
            x: clamp(location.x / size.width, lower: 0, upper: 1),
            y: clamp(location.y / size.height, lower: 0, upper: 1)
        )

        quad = constrainedQuad(for: corner, target: normalized)
    }

    private func constrainedQuad(for corner: Corner, target: CGPoint) -> ScanQuad {
        let margin: CGFloat = 0.04
        var next = quad

        switch corner {
        case .topLeft:
            next.topLeft = CGPoint(
                x: clamp(target.x, lower: 0, upper: next.topRight.x - margin),
                y: clamp(target.y, lower: 0, upper: next.bottomLeft.y - margin)
            )
        case .topRight:
            next.topRight = CGPoint(
                x: clamp(target.x, lower: next.topLeft.x + margin, upper: 1),
                y: clamp(target.y, lower: 0, upper: next.bottomRight.y - margin)
            )
        case .bottomLeft:
            next.bottomLeft = CGPoint(
                x: clamp(target.x, lower: 0, upper: next.bottomRight.x - margin),
                y: clamp(target.y, lower: next.topLeft.y + margin, upper: 1)
            )
        case .bottomRight:
            next.bottomRight = CGPoint(
                x: clamp(target.x, lower: next.bottomLeft.x + margin, upper: 1),
                y: clamp(target.y, lower: next.topRight.y + margin, upper: 1)
            )
        }

        return next
    }

    private func clamp(_ value: CGFloat, lower: CGFloat, upper: CGFloat) -> CGFloat {
        let minValue = Swift.min(lower, upper)
        let maxValue = Swift.max(lower, upper)
        return Swift.max(minValue, Swift.min(maxValue, value))
    }

    private func handle(position: CGPoint, onDrag: @escaping (CGPoint) -> Void) -> some View {
        Circle()
            .fill(ShieldTheme.accentColor(scheme))
            .strokeBorder(.white, lineWidth: 3)
            .frame(width: 26, height: 26)
            .shadow(color: .black.opacity(0.35), radius: 3, y: 1)
            .frame(width: 48, height: 48)
            .contentShape(.rect)
            .position(position)
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .named("quad-editor"))
                    .onChanged { onDrag($0.location) }
            )
            // Finding the edges and the four crop controls do the same without dragging.
            .accessibilityHidden(true)
    }
}

// MARK: - Scan review tools

private enum ScanPanel: String, CaseIterable, Identifiable {
    case look, crop, turn, light, pages
    var id: String { rawValue }
    var title: String { LanguageManager.shared.capture("capture_panel_\(rawValue)") }

    var icon: String {
        switch self {
        case .look: "sparkles"
        case .crop: "crop"
        case .turn: "rotate.right"
        case .light: "sun.max"
        case .pages: "square.stack"
        }
    }

    var controls: [ScanControl] {
        switch self {
        case .crop: [.top, .bottom, .left, .right]
        case .turn: [.straighten, .topPerspective, .bottomPerspective, .skew, .topTrim, .bottomTrim]
        case .light: [.brightness, .contrast, .sharpness, .noise]
        case .look, .pages: []
        }
    }
}

private enum ScanControl: String, Identifiable {
    case top, bottom, left, right
    case straighten, topPerspective, bottomPerspective, skew, topTrim, bottomTrim
    case brightness, contrast, sharpness, noise
    var id: String { rawValue }

    var title: String {
        let key = switch self {
        case .top: "capture_top"
        case .bottom: "capture_bottom"
        case .left: "capture_left"
        case .right: "capture_right"
        case .straighten: "capture_straighten"
        case .topPerspective: "capture_top_perspective"
        case .bottomPerspective: "capture_bottom_perspective"
        case .skew: "capture_horizontal_skew"
        case .topTrim: "capture_top_vertical_trim"
        case .bottomTrim: "capture_bottom_vertical_trim"
        case .brightness: "capture_brightness"
        case .contrast: "capture_contrast"
        case .sharpness: "capture_sharpness"
        case .noise: "capture_noise_reduction"
        }
        return LanguageManager.shared.capture(key)
    }

    var icon: String {
        switch self {
        case .top: "arrow.down.to.line"
        case .bottom: "arrow.up.to.line"
        case .left: "arrow.right.to.line"
        case .right: "arrow.left.to.line"
        case .straighten: "level"
        case .topPerspective, .bottomPerspective: "perspective"
        case .skew: "skew"
        case .topTrim, .bottomTrim: "arrow.up.and.down"
        case .brightness: "sun.max"
        case .contrast: "circle.lefthalf.filled"
        case .sharpness: "wand.and.rays"
        case .noise: "circle.dotted"
        }
    }

    var path: WritableKeyPath<ScanPageAdjustment, Double> {
        switch self {
        case .top: \.cropTop
        case .bottom: \.cropBottom
        case .left: \.cropLeft
        case .right: \.cropRight
        case .straighten: \.straightenDegrees
        case .topPerspective: \.perspectiveTopInset
        case .bottomPerspective: \.perspectiveBottomInset
        case .skew: \.perspectiveSkew
        case .topTrim: \.perspectiveTopYOffset
        case .bottomTrim: \.perspectiveBottomYOffset
        case .brightness: \.brightness
        case .contrast: \.contrast
        case .sharpness: \.sharpness
        case .noise: \.noiseReduction
        }
    }

    var range: ClosedRange<Double> {
        switch self {
        case .top, .bottom, .left, .right: 0...0.35
        case .straighten: -25...25
        case .topPerspective, .bottomPerspective: 0...0.3
        case .skew: -0.16...0.16
        case .topTrim, .bottomTrim: 0...0.25
        case .brightness: -0.3...0.3
        case .contrast: 0.7...1.8
        case .sharpness: 0...1.5
        case .noise: 0...0.08
        }
    }
}

struct ScanReviewView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let pages: [UIImage]
    let initialAdjustments: [ScanPageAdjustment]?
    var onCancel: () -> Void
    var onConfirm: ([UIImage], Bool, [DocumentPageTransform]) -> Void

    init(
        pages: [UIImage],
        initialAdjustments: [ScanPageAdjustment]? = nil,
        onCancel: @escaping () -> Void,
        onConfirm: @escaping ([UIImage], Bool, [DocumentPageTransform]) -> Void
    ) {
        self.pages = pages
        self.initialAdjustments = initialAdjustments
        self.onCancel = onCancel
        self.onConfirm = onConfirm
    }

    @State private var selectedPage = 0
    @State private var adjustments: [ScanPageAdjustment] = []
    @State private var applying = false
    @State private var panel = ScanPanel.look
    @State private var control = ScanControl.brightness
    @State private var showQuadEditor = false
    /// Result of the last action when the page itself does not show it.
    @State private var feedback: String?
    @State private var processedImage: UIImage? = nil
    @State private var processingTask: Task<Void, Never>? = nil
    @State private var applyingTask: Task<Void, Never>? = nil
    @State private var isProcessingImage = false
    @State private var isAdjustingSlider = false
    @State private var renderSequence = 0

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if pages.count > 1 { pageBar }
                previewArea
                dock.fixedSize(horizontal: false, vertical: true)
            }
            .background(ShieldTheme.pageBackground(scheme))
            .disabled(applying)
            .overlay {
                if applying {
                    VStack(spacing: ShieldTheme.s3) {
                        CharacterSpot(mood: .working, size: 104, alwaysUnlessHidden: true) {
                            EmptyView()
                        }
                        ProgressView()
                            .tint(ShieldTheme.accentColor(scheme))
                        Text(LanguageManager.shared.capture("capture_processing"))
                            .shieldFont(15, weight: .semibold)
                            .foregroundStyle(ShieldTheme.primary(scheme))
                    }
                    .padding(ShieldTheme.s5)
                    .printedCard()
                }
            }
            .navigationTitle(LanguageManager.shared.capture("capture_enhance_title"))
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden()
            .toolbar {
                scanReviewToolbar
            }
            .toolbarBackground(ShieldTheme.pageBackground(scheme), for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .tint(ShieldTheme.accentColor(scheme))
        }
        .background(ShieldTheme.pageBackground(scheme).ignoresSafeArea())
        .preferredColorScheme(appState.requestedScheme)
        .onAppear(perform: setupInitialState)
        .onChange(of: selectedPage) {
            feedback = nil
            showQuadEditor = false
            updateProcessedImage()
            autoDetectPerspectiveIfNeeded(for: selectedPage)
        }
        .onChange(of: adjustments) { updateProcessedImage() }
        .onChange(of: showQuadEditor) { updateProcessedImage() }
        .onDisappear {
            processingTask?.cancel()
            applyingTask?.cancel()
        }
    }

    @ToolbarContentBuilder
    private var scanReviewToolbar: some ToolbarContent {
        if #available(iOS 26.0, *) {
            ToolbarItem(placement: .cancellationAction) {
                DockIconAction(LanguageManager.shared.capture("capture_cancel"), icon: "xmark") {
                    cancelReview()
                }
                .accessibilityIdentifier("scanReview.cancel")
            }
            .sharedBackgroundVisibility(.hidden)
        } else {
            ToolbarItem(placement: .cancellationAction) {
                DockIconAction(LanguageManager.shared.capture("capture_cancel"), icon: "xmark") {
                    cancelReview()
                }
                .accessibilityIdentifier("scanReview.cancel")
            }
        }

        if #available(iOS 27.1, *) {
            ToolbarItem(placement: .topBarPinnedTrailing) {
                scanReviewPrimaryAction
            }
        } else {
            ToolbarItem(placement: .confirmationAction) {
                scanReviewPrimaryAction
            }
        }
    }

    private var scanReviewPrimaryAction: some View {
        Button {
            if showQuadEditor {
                applyManualCrop()
            } else {
                applyAndContinue()
            }
        } label: {
            Text(showQuadEditor
                ? LanguageManager.shared.common("common_apply")
                : LanguageManager.shared.common("common_continue"))
                .fontWeight(.semibold)
                .foregroundStyle(ShieldTheme.accentText)
        }
        .buttonStyle(.borderedProminent)
        .tint(ShieldTheme.accent(scheme))
        .disabled(applying)
        .accessibilityIdentifier(showQuadEditor ? "scanReview.apply" : "scanReview.continue")
    }

    private var strings: LanguageManager { .shared }

    private var pageBar: some View {
        HStack(spacing: 0) {
            pageButton("editor_previous_page", icon: "chevron.left", to: selectedPage - 1)
            Text(strings.editor("editor_page_indicator", selectedPage + 1, pages.count))
                .shieldFont(14, weight: .semibold)
                .monospacedDigit()
                .foregroundStyle(ShieldTheme.primary(scheme))
            pageButton("editor_next_page", icon: "chevron.right", to: selectedPage + 1)
        }
        .frame(maxWidth: .infinity)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }

    private func pageButton(_ key: String, icon: String, to page: Int) -> some View {
        Button { selectedPage = page } label: {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .medium))
                .frame(width: 44, height: 44)
                .contentShape(.rect)
        }
        .foregroundStyle(pages.indices.contains(page) ? ShieldTheme.primary(scheme) : ShieldTheme.quaternary(scheme))
        .disabled(!pages.indices.contains(page))
        .accessibilityLabel(strings.editor(key))
    }

    private func setupInitialState() {
        selectedPage = 0
        showQuadEditor = false

        if let initial = initialAdjustments, initial.count == pages.count {
            adjustments = initial
        } else {
            adjustments = Array(repeating: .default, count: pages.count)
        }

        updateProcessedImage()
        autoDetectPerspectiveIfNeeded(for: selectedPage)
    }

    private func updateProcessedImage() {
        processingTask?.cancel()

        let image = pages[safe: selectedPage] ?? pages.first ?? UIImage()
        let adjustment = adjustments[safe: selectedPage] ?? .default

        if showQuadEditor {
            processedImage = image
            isProcessingImage = false
            return
        }

        let sequence = renderSequence + 1
        renderSequence = sequence
        isProcessingImage = true
        let previewDimension: CGFloat? = isAdjustingSlider ? 1400 : nil
        let task = Task {
            let result = await Task.detached(priority: .userInitiated) {
                ScanImageProcessor.apply(image, adjustment: adjustment, previewMaxDimension: previewDimension)
            }.value

            let wasCancelled = Task.isCancelled
            await MainActor.run {
                if !wasCancelled, sequence == renderSequence {
                    processedImage = result ?? image
                }
                if sequence == renderSequence {
                    isProcessingImage = false
                }
            }
        }
        processingTask = task
    }

    private var previewArea: some View {
        let image = pages[safe: selectedPage] ?? pages.first ?? UIImage()
        let preview = processedImage ?? image

        return ZStack {
            GeometryReader { geo in
                let availableSize = CGSize(
                    width: max(0, geo.size.width - 32),
                    height: max(0, geo.size.height - 32)
                )
                let previewRect = aspectFitRect(for: preview.size, in: availableSize)

                Group {
                    if preview.size.width > 0, preview.size.height > 0 {
                        ZStack {
                            Rectangle()
                                .fill(ShieldTheme.cardBackground(scheme))
                                .frame(width: previewRect.width, height: previewRect.height)

                            Image(uiImage: preview)
                                .resizable()
                                .interpolation(.high)
                                .antialiased(true)
                                .aspectRatio(contentMode: .fit)
                                .frame(width: previewRect.width, height: previewRect.height)
                                .accessibilityLabel(LanguageManager.shared.capture("capture_review_preview_label"))
                                .accessibilityIdentifier("scanReview.preview.image")

                            if showQuadEditor {
                                let currentQuad = Binding<ScanQuad>(
                                    get: { adjustments[safe: selectedPage]?.quad ?? .identity },
                                    set: { newQuad in
                                        if selectedPage < adjustments.count {
                                            adjustments[selectedPage].quad = newQuad
                                        }
                                    }
                                )
                                FourPointPerspectiveEditor(quad: currentQuad, imageSize: preview.size)
                                    .frame(width: previewRect.width, height: previewRect.height)
                            }
                        }
                        .frame(width: previewRect.width, height: previewRect.height)
                        .background {
                            Rectangle().fill(ShieldTheme.outline(scheme)).padding(-ShieldTheme.edge)
                        }
                        .position(x: geo.size.width / 2, y: geo.size.height / 2)
                    } else {
                        VStack(spacing: ShieldTheme.s3) {
                            CharacterSpot(mood: .working, size: 112, alwaysUnlessHidden: true) {
                                EmptyView()
                            }
                            ProgressView()
                                .tint(ShieldTheme.accentColor(scheme))
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .accessibilityIdentifier("scanReview.preview.loading")
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // MARK: Tools

    private var current: ScanPageAdjustment { adjustments[safe: selectedPage] ?? .default }

    private var dock: some View {
        VStack(spacing: 0) {
            DockTabs(
                items: ScanPanel.allCases.filter { $0 != .pages || pages.count > 1 },
                selected: panel, title: \.title, icon: \.icon,
                identifier: { "scanReview.panel.\($0.rawValue)" }
            ) { item in
                if showQuadEditor { applyManualCrop() }
                feedback = nil
                panel = item
                if let first = item.controls.first { control = first }
            }
            Group {
                if showQuadEditor {
                    cornersPanel
                } else {
                    switch panel {
                    case .look: lookPanel
                    case .crop, .turn, .light: controlPanel
                    case .pages: pagesPanel
                    }
                }
            }
            .dockPanel()
            .id(showQuadEditor ? "corners" : panel.rawValue)
            .transition(.opacity)
            .dockTray()
        }
        .animation(reduceMotion ? nil : ShieldMotion.state, value: panel)
        .animation(reduceMotion ? nil : ShieldMotion.state, value: showQuadEditor)
    }

    private var lookPanel: some View {
        VStack(spacing: ShieldTheme.s2) {
            DockHeader(
                strings.capture("capture_look_title"),
                detail: feedback ?? strings.capture("capture_look_detail")
            ) {
                HStack(spacing: ShieldTheme.s2) {
                    if adjustments.contains(where: \.hasAdjustments) {
                        Menu {
                            Button(strings.capture("capture_reset_page"), action: resetCurrentPage)
                            if pages.count > 1 {
                                Button(strings.capture("capture_reset_all"), action: resetAllPages)
                            }
                        } label: {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(ShieldTheme.primary(scheme))
                                .frame(width: 44, height: 44)
                                .background(ShieldTheme.rowBackground(scheme), in: .rect(cornerRadius: ShieldTheme.rSM))
                        }
                        .accessibilityLabel(strings.capture("capture_reset"))
                    }
                    if pages.count > 1 {
                        DockIconAction(strings.capture("capture_apply_all_pages"), icon: "square.on.square") {
                            applyLookToAllPages()
                        }
                    }
                }
            }
            DockChips {
                ForEach([ScanFilterPreset.auto, .original]) { filterChip($0) }
                ForEach(ScanAdjustmentPreset.allCases) { preset in
                    ToolChip(
                        title: preset.label(),
                        icon: preset == .document ? "doc.text" : preset == .photo ? "photo" : "circle.righthalf.filled",
                        state: current.withLook(of: preset.adjustment()) == current ? .selected : .normal
                    ) { applyLook(preset.adjustment(), name: preset.rawValue) }
                }
                ForEach([ScanFilterPreset.blackWhite, .highContrast]) { filterChip($0) }
            }
        }
    }

    private func filterChip(_ filter: ScanFilterPreset) -> some View {
        let look = ScanPageAdjustment(filterPreset: filter)
        let icon = switch filter {
        case .auto: "sparkles"
        case .original: "circle"
        case .blackWhite: "circle.lefthalf.filled"
        case .highContrast: "circle.fill"
        }
        return ToolChip(
            title: filter.label(), icon: icon,
            state: current.withLook(of: look) == current ? .selected : .normal
        ) { applyLook(look, name: filter.rawValue) }
    }

    private var controlPanel: some View {
        VStack(spacing: ShieldTheme.s2) {
            if let feedback {
                DockHeader(feedback) {
                    DockIconAction(strings.common("common_close"), icon: "xmark") { self.feedback = nil }
                }
            } else {
                DockSlider(
                    title: control.title, value: binding(control.path), range: control.range,
                    neutral: ScanPageAdjustment.default[keyPath: control.path]
                ) { editing in
                    isAdjustingSlider = editing
                    if !editing { updateProcessedImage() }
                }
            }
            DockChips {
                if panel == .crop {
                    ToolChip(
                        title: strings.capture("capture_auto_perspective"), icon: "viewfinder",
                        action: detectPerspectiveForCurrentPage)
                    ToolChip(
                        title: strings.capture("capture_manual_perspective"), icon: "skew",
                        state: current.quad == nil ? .normal : .done
                    ) {
                        if current.quad == nil, adjustments.indices.contains(selectedPage) {
                            adjustments[selectedPage].quad = .identity
                        }
                        feedback = nil
                        showQuadEditor = true
                    }
                }
                if panel == .turn {
                    ToolChip(title: strings.capture("capture_rotate_left"), icon: "rotate.left") {
                        rotateCurrentPage(by: -90)
                    }
                    ToolChip(title: strings.capture("capture_rotate_right"), icon: "rotate.right") {
                        rotateCurrentPage(by: 90)
                    }
                }
                ForEach(panel.controls) { item in
                    ToolChip(title: item.title, icon: item.icon, state: item == control ? .selected : .normal) {
                        feedback = nil
                        control = item
                    }
                }
            }
        }
    }

    private var cornersPanel: some View {
        DockHeader(
            strings.capture("capture_corners_title"), detail: strings.capture("capture_drag_perspective_hint")
        ) {
            HStack(spacing: ShieldTheme.s2) {
                DockIconAction(strings.capture("capture_reset"), icon: "arrow.counterclockwise", action: removeCorners)
                DockAction(strings.common("common_apply"), icon: "checkmark", action: applyManualCrop)
            }
        }
    }

    private var pagesPanel: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(spacing: ShieldTheme.s3) {
                ForEach(pages.indices, id: \.self) { index in
                    let isCurrent = index == selectedPage
                    Button { selectedPage = index } label: {
                        VStack(spacing: 4) {
                            Image(uiImage: pages[index])
                                .resizable()
                                .scaledToFill()
                                .frame(width: 54, height: 70)
                                .clipShape(.rect(cornerRadius: ShieldTheme.rXS))
                                .overlay {
                                    RoundedRectangle(cornerRadius: ShieldTheme.rXS).strokeBorder(
                                        isCurrent ? ShieldTheme.accentColor(scheme) : ShieldTheme.line(scheme),
                                        lineWidth: isCurrent ? 2.5 : 1)
                                }
                            Text(index + 1, format: .number)
                                .font(.system(size: 11, weight: isCurrent ? .bold : .medium))
                                .foregroundStyle(
                                    isCurrent ? ShieldTheme.accentColor(scheme) : ShieldTheme.secondary(scheme))
                        }
                    }
                    .buttonStyle(ScaleButtonStyle())
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(strings.editor("editor_page_indicator", index + 1, pages.count))
                    .accessibilityAddTraits(isCurrent ? [.isButton, .isSelected] : .isButton)
                }
            }
            .padding(.horizontal, ShieldTheme.s4)
        }
        .frame(height: 92)
    }

    private func applyLook(_ look: ScanPageAdjustment, name: String) {
        guard adjustments.indices.contains(selectedPage) else { return }
        feedback = nil
        adjustments[selectedPage] = current.withLook(of: look)
        AppState.trackEvent("scan_adjustment_applied", properties: ["mode": "preset", "preset": name])
    }

    private func applyLookToAllPages() {
        let look = current
        adjustments = adjustments.map { $0.withLook(of: look) }
        feedback = strings.capture("capture_apply_all_done")
        AppState.trackEvent("scan_batch_applied", properties: ["pages": String(pages.count)])
    }

    private func removeCorners() {
        if adjustments.indices.contains(selectedPage) {
            adjustments[selectedPage].quad = nil
            adjustments[selectedPage].perspectiveTopInset = 0
            adjustments[selectedPage].perspectiveBottomInset = 0
            adjustments[selectedPage].perspectiveSkew = 0
            adjustments[selectedPage].perspectiveTopYOffset = 0
            adjustments[selectedPage].perspectiveBottomYOffset = 0
        }
        showQuadEditor = false
        updateProcessedImage()
    }

    private func applyAndContinue() {
        guard !applying else { return }
        applying = true
        let pageAdjustments = adjustments
        let sourcePages = pages
        let defaultAdjustment = ScanPageAdjustment.default
        let renderTask = Task.detached(priority: .userInitiated) { () -> [UIImage]? in
            var output: [UIImage] = []
            output.reserveCapacity(sourcePages.count)

            for (idx, page) in sourcePages.enumerated() {
                guard !Task.isCancelled else { return nil }
                let adjustment = pageAdjustments.indices.contains(idx) ? pageAdjustments[idx] : defaultAdjustment
                output.append(ScanImageProcessor.apply(page, adjustment: adjustment) ?? page)
            }
            return output
        }

        applyingTask = Task {
            let output = await withTaskCancellationHandler {
                await renderTask.value
            } onCancel: {
                renderTask.cancel()
            }

            guard let output, !Task.isCancelled else {
                await MainActor.run {
                    applying = false
                    applyingTask = nil
                }
                return
            }

            let hasAdjustments = pageAdjustments.contains { $0.hasAdjustments }
            await MainActor.run {
                guard !Task.isCancelled else {
                    applying = false
                    applyingTask = nil
                    return
                }
                applying = false
                applyingTask = nil
                onConfirm(output, hasAdjustments, pageAdjustments.map(\.documentTransform))
            }
        }
    }

    private func cancelReview() {
        applyingTask?.cancel()
        applyingTask = nil
        processingTask?.cancel()
        processingTask = nil
        applying = false
        onCancel()
    }

    private func resetCurrentPage() {
        guard adjustments.indices.contains(selectedPage) else { return }
        adjustments[selectedPage] = .default
    }

    private func resetAllPages() {
        adjustments = Array(repeating: .default, count: pages.count)
    }

    private func detectPerspectiveForCurrentPage() {
        guard adjustments.indices.contains(selectedPage) else { return }
        guard let image = pages[safe: selectedPage], let cg = image.cgImage else { return }

        let targetPage = selectedPage
        Task {
            let detected = await Task.detached(priority: .userInitiated) {
                Self.detectPerspectiveRect(from: cg)
            }.value
            guard let detected else {
                feedback = strings.capture("capture_corners_not_found")
                return
            }
            feedback = strings.capture("capture_corners_found")
            guard adjustments.indices.contains(targetPage) else { return }
            var adj = adjustments[targetPage]
            adj.perspectiveTopInset = detected.topInset
            adj.perspectiveBottomInset = detected.bottomInset
            adj.perspectiveSkew = detected.skew
            adj.perspectiveTopYOffset = detected.topYOffset
            adj.perspectiveBottomYOffset = detected.bottomYOffset
            adj.quad = detected.quad
            adjustments[targetPage] = sanitizedCrop(adj)
            AppState.trackEvent("scan_adjustment_applied", properties: [
                "mode": "auto_perspective"
            ])
        }
    }

    private func autoDetectPerspectiveIfNeeded(for pageIndex: Int) {
        guard adjustments.indices.contains(pageIndex) else { return }
        let adjustment = adjustments[pageIndex]
        guard adjustment.quad == nil else { return }
        guard adjustment.cropLeft == 0,
              adjustment.cropRight == 0,
              adjustment.cropTop == 0,
              adjustment.cropBottom == 0,
              adjustment.perspectiveTopInset == 0,
              adjustment.perspectiveBottomInset == 0,
              adjustment.perspectiveSkew == 0,
              adjustment.perspectiveTopYOffset == 0,
              adjustment.perspectiveBottomYOffset == 0 else { return }
        guard let image = pages[safe: pageIndex], let cg = image.cgImage else { return }

        Task {
            let detected = await Task.detached(priority: .userInitiated) {
                Self.detectPerspectiveRect(from: cg)
            }.value
            guard let detected else { return }
            guard adjustments.indices.contains(pageIndex) else { return }
            var adj = adjustments[pageIndex]
            guard adj.quad == nil else { return }
            adj.perspectiveTopInset = detected.topInset
            adj.perspectiveBottomInset = detected.bottomInset
            adj.perspectiveSkew = detected.skew
            adj.perspectiveTopYOffset = detected.topYOffset
            adj.perspectiveBottomYOffset = detected.bottomYOffset
            adj.quad = detected.quad
            adjustments[pageIndex] = sanitizedCrop(adj)
            if pageIndex == selectedPage {
                updateProcessedImage()
            }
        }
    }

    private func rotateCurrentPage(by degrees: Double) {
        guard adjustments.indices.contains(selectedPage) else { return }

        var adjustment = adjustments[selectedPage]
        adjustment.rotationDegrees = normalizedRightAngle(adjustment.rotationDegrees + degrees)
        adjustment.quad = nil
        adjustment.perspectiveTopInset = 0
        adjustment.perspectiveBottomInset = 0
        adjustment.perspectiveSkew = 0
        adjustment.perspectiveTopYOffset = 0
        adjustment.perspectiveBottomYOffset = 0
        showQuadEditor = false
        adjustments[selectedPage] = sanitizedCrop(adjustment)
    }

    private func applyManualCrop() {
        guard showQuadEditor else { return }
        isAdjustingSlider = false
        withAnimation(.spring(response: 0.25)) {
            showQuadEditor = false
        }
        updateProcessedImage()
    }

    nonisolated private struct DetectedPerspective: Sendable {
        let topInset: Double
        let bottomInset: Double
        let skew: Double
        let topYOffset: Double
        let bottomYOffset: Double
        let quad: ScanQuad
    }

    nonisolated private static func detectPerspectiveRect(from cgImage: CGImage) -> DetectedPerspective? {
        let request = VNDetectRectanglesRequest()
        request.maximumObservations = 1
        request.minimumConfidence = 0.45
        request.minimumSize = 0.25
        request.quadratureTolerance = 35

        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        do {
            try handler.perform([request])
        } catch {
            return nil
        }

        guard let rect = request.results?.first else { return nil }

        let width = CGFloat(cgImage.width)
        let height = CGFloat(cgImage.height)
        guard width > 10, height > 10 else { return nil }

        let tl = VNImagePointForNormalizedPoint(rect.topLeft, Int(width), Int(height))
        let tr = VNImagePointForNormalizedPoint(rect.topRight, Int(width), Int(height))
        let bl = VNImagePointForNormalizedPoint(rect.bottomLeft, Int(width), Int(height))
        let br = VNImagePointForNormalizedPoint(rect.bottomRight, Int(width), Int(height))

        let normTL = CGPoint(x: tl.x / width, y: tl.y / height)
        let normTR = CGPoint(x: tr.x / width, y: tr.y / height)
        let normBR = CGPoint(x: br.x / width, y: br.y / height)
        let normBL = CGPoint(x: bl.x / width, y: bl.y / height)

        let quadArea = 0.5 * abs(
            (normTL.x * normTR.y - normTR.x * normTL.y) +
            (normTR.x * normBR.y - normBR.x * normTR.y) +
            (normBR.x * normBL.y - normBL.x * normBR.y) +
            (normBL.x * normTL.y - normTL.x * normBL.y)
        )

        // Reject rects that cover less than 35% of the image (internal features like SIM chip, logo, etc.)
        guard quadArea >= 0.35 else { return nil }

        let leftTopInset = max(0, tl.x / width)
        let rightTopInset = max(0, (width - tr.x) / width)
        let leftBottomInset = max(0, bl.x / width)
        let rightBottomInset = max(0, (width - br.x) / width)

        let topInset = staticClamp((leftTopInset + rightTopInset) * 0.5, min: 0, max: 0.3)
        let bottomInset = staticClamp((leftBottomInset + rightBottomInset) * 0.5, min: 0, max: 0.3)

        let topMid = (tl.x + tr.x) * 0.5
        let bottomMid = (bl.x + br.x) * 0.5
        let skew = staticClamp((topMid - bottomMid) / width, min: -0.16, max: 0.16)

        let topY = (tl.y + tr.y) * 0.5
        let bottomY = (bl.y + br.y) * 0.5
        let topYOffset = staticClamp((height - topY) / height, min: 0, max: 0.25)
        let bottomYOffset = staticClamp(bottomY / height, min: 0, max: 0.25)

        let quad = ScanQuad(
            topLeft: CGPoint(x: staticClamp(tl.x / width, min: 0, max: 1), y: staticClamp(1.0 - tl.y / height, min: 0, max: 1)),
            topRight: CGPoint(x: staticClamp(tr.x / width, min: 0, max: 1), y: staticClamp(1.0 - tr.y / height, min: 0, max: 1)),
            bottomLeft: CGPoint(x: staticClamp(bl.x / width, min: 0, max: 1), y: staticClamp(1.0 - bl.y / height, min: 0, max: 1)),
            bottomRight: CGPoint(x: staticClamp(br.x / width, min: 0, max: 1), y: staticClamp(1.0 - br.y / height, min: 0, max: 1))
        )

        return DetectedPerspective(
            topInset: topInset,
            bottomInset: bottomInset,
            skew: skew,
            topYOffset: topYOffset,
            bottomYOffset: bottomYOffset,
            quad: quad
        )
    }

    nonisolated private static func staticClamp(_ value: CGFloat, min: CGFloat, max: CGFloat) -> Double {
        Double(Swift.max(min, Swift.min(max, value)))
    }

    private func binding<T>(_ keyPath: WritableKeyPath<ScanPageAdjustment, T>) -> Binding<T> {
        Binding(
            get: { adjustments[safe: selectedPage]?[keyPath: keyPath] ?? ScanPageAdjustment.default[keyPath: keyPath] },
            set: { newValue in
                guard adjustments.indices.contains(selectedPage) else { return }
                var adj = adjustments[selectedPage]
                adj[keyPath: keyPath] = newValue
                adjustments[selectedPage] = sanitizedCrop(adj)
            }
        )
    }

    private func sanitizedCrop(_ adjustment: ScanPageAdjustment) -> ScanPageAdjustment {
        var a = adjustment
        let h = a.cropLeft + a.cropRight
        if h > 0.8 {
            let scale = 0.8 / h
            a.cropLeft *= scale
            a.cropRight *= scale
        }
        let v = a.cropTop + a.cropBottom
        if v > 0.8 {
            let scale = 0.8 / v
            a.cropTop *= scale
            a.cropBottom *= scale
        }
        return a
    }

    private func normalizedRightAngle(_ value: Double) -> Double {
        let normalized = value.truncatingRemainder(dividingBy: 360)
        switch normalized {
        case ..<(-225): return normalized + 360
        case -225..<(-135): return -180
        case -135..<(-45): return -90
        case -45..<45: return 0
        case 45..<135: return 90
        case 135..<225: return 180
        default: return normalized - 360
        }
    }

    private func aspectFitRect(for imageSize: CGSize, in containerSize: CGSize) -> CGRect {
        guard imageSize.width > 0,
              imageSize.height > 0,
              containerSize.width > 0,
              containerSize.height > 0 else {
            return CGRect(origin: .zero, size: containerSize)
        }

        let scale = min(containerSize.width / imageSize.width, containerSize.height / imageSize.height)
        let fittedSize = CGSize(width: imageSize.width * scale, height: imageSize.height * scale)

        return CGRect(
            x: (containerSize.width - fittedSize.width) * 0.5,
            y: (containerSize.height - fittedSize.height) * 0.5,
            width: fittedSize.width,
            height: fittedSize.height
        )
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
