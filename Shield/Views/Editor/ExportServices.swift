import SwiftUI
import UIKit
import PDFKit
import ImageIO
import UniformTypeIdentifiers

enum ExportSensitiveElementCounter {
    static func remaining(in document: DocumentItem, redactionsByPage: [Int: [Redaction]], pages: Set<Int>? = nil) -> Int {
        visible(in: document, redactionsByPage: redactionsByPage, pages: pages).count
    }

    static func visible(
        in document: DocumentItem, redactionsByPage: [Int: [Redaction]], pages: Set<Int>? = nil
    ) -> [OCRSensitiveEntity] {
        (document.fields.ocrPageEvidence ?? []).filter { pages?.contains($0.pageIndex) ?? true }.flatMap { page in
            let pageRedactions = redactionsByPage[page.pageIndex] ?? []
            return page.entities.filter { entity in
                let observations = page.observations.filter { entity.evidenceIDs.contains($0.id) }
                guard !observations.isEmpty else { return false }
                return !observations.allSatisfy { AutoRedactions.hides($0.boundingRect, by: pageRedactions) }
            }
        }
    }
    static func visibleRectsByPage(
        in document: DocumentItem, redactionsByPage: [Int: [Redaction]], pages: Set<Int>? = nil
    ) -> [Int: [CGRect]] {
        var result: [Int: [CGRect]] = [:]
        for page in (document.fields.ocrPageEvidence ?? []) where pages?.contains(page.pageIndex) ?? true {
            let pageRedactions = redactionsByPage[page.pageIndex] ?? []
            var rects: [CGRect] = []
            for entity in page.entities {
                let observations = page.observations.filter { entity.evidenceIDs.contains($0.id) }
                guard !observations.isEmpty,
                      !observations.allSatisfy({ AutoRedactions.hides($0.boundingRect, by: pageRedactions) }) else { continue }
                rects.append(contentsOf: observations.map { $0.boundingRect.insetBy(dx: -0.008, dy: -0.004).intersection(CGRect(x: 0, y: 0, width: 1, height: 1)) })
            }
            if !rects.isEmpty { result[page.pageIndex] = rects }
        }
        return result
    }
}

/// What the exported copy will still show, in the terms the person has to decide on.
struct ExportVisibilityAudit: Equatable {
    let unviewedPages: [Int]
    let visibleFields: Int
    let visibleKinds: [OCRSensitiveEntityKind]
    let visibleRectsByPage: [Int: [CGRect]]
    let maskCount: Int

    init(document: DocumentItem, redactionsByPage: [Int: [Redaction]], pages: [Int]) {
        unviewedPages = pages.filter { page in
            !document.viewedPageIndices.contains(page) && (redactionsByPage[page] ?? []).isEmpty
        }
        let pageSet = Set(pages)
        let visibleEntities = ExportSensitiveElementCounter.visible(
            in: document, redactionsByPage: redactionsByPage, pages: pageSet)
        visibleFields = visibleEntities.count
        let seenKinds = Set(visibleEntities.map(\.kind))
        visibleKinds = OCRSensitiveEntityKind.allCases.filter(seenKinds.contains)
        visibleRectsByPage = ExportSensitiveElementCounter.visibleRectsByPage(
            in: document, redactionsByPage: redactionsByPage, pages: pageSet)
        maskCount = pages.reduce(0) { $0 + (redactionsByPage[$1]?.count ?? 0) }
    }

    var needsConfirmation: Bool { !unviewedPages.isEmpty || visibleFields > 0 || maskCount == 0 }
}

// MARK: - ExportEngine

enum ExportEngine {
    enum ExportError: LocalizedError {
        case noPages
        case sourceUnavailable(page: Int)
        case protectedPDF
        case cancelled
        case imageEncodingFailed
        case verificationFailed

        var errorDescription: String? {
            switch self {
            case .noPages: LanguageManager.backgroundText("editor_export_err_no_pages", table: "Editor")
            case .sourceUnavailable(let page): LanguageManager.backgroundText("editor_export_err_load_image", table: "Editor", page + 1)
            case .protectedPDF: LanguageManager.backgroundText("editor_export_err_protected_pdf", table: "Editor")
            case .cancelled: LanguageManager.backgroundText("editor_export_err_cancelled", table: "Editor")
            case .imageEncodingFailed: LanguageManager.backgroundText("editor_export_err_encode_image", table: "Editor")
            case .verificationFailed: LanguageManager.backgroundText("editor_export_err_verification", table: "Editor")
            }
        }
    }

    static func exportAsPDF(
        doc: DocumentItem,
        pageRedactions: [Int: [Redaction]],
        watermark: Watermark?,
        scale: CGFloat,
        remainingDetectedSensitiveElements: Int = 0,
        unviewedPages: [Int] = [],
        progress: @escaping (Double) -> Void = { _ in }
    ) async throws -> SecurePDFExport {
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("maskid_protected_\(UUID().uuidString).pdf")

        do {
            let pageFiles = doc.pageFileNames ?? [doc.imageFileName].compactMap { $0 }
            let sourcePDF: PDFDocument?
            let vectorPage: UIImage?
            let expectedPageCount: Int

            // Prefer the retained PDF source so imported pages are rendered at
            // the requested export scale and keep their visible crop geometry.
            // Scan-review transforms are already baked into pageFiles; until
            // those transforms can be applied to PDFPage directly, use that
            // reviewed image representation whenever a transform is present.
            let hasReviewedPageTransforms = doc.pageTransforms.contains { $0 != .identity }
            let retainedSourcePDF: PDFDocument? = {
                guard doc.sourceType == .pdf,
                      !hasReviewedPageTransforms,
                      let sourceFileName = doc.sourceFileName,
                      let pdfData = AppState.loadSourceData(fileName: sourceFileName, isVaulted: doc.isVaulted),
                      let pdfDocument = PDFDocument(data: pdfData),
                      pageFiles.isEmpty || pdfDocument.pageCount == pageFiles.count else { return nil }
                return pdfDocument
            }()

            if let retainedSourcePDF {
                guard !retainedSourcePDF.isLocked else { throw ExportError.protectedPDF }
                sourcePDF = retainedSourcePDF
                vectorPage = nil
                expectedPageCount = retainedSourcePDF.pageCount
            } else if !pageFiles.isEmpty {
                sourcePDF = nil
                vectorPage = nil
                expectedPageCount = pageFiles.count
            } else {
                let pageSize = CGSize(width: 595, height: 595 / 1.6)
                sourcePDF = nil
                vectorPage = await MainActor.run { renderVectorDoc(doc: doc, size: pageSize) }
                expectedPageCount = 1
            }

            guard expectedPageCount > 0 else { throw ExportError.noPages }

            var generationError: ExportError?
            var outputPageSizes: [CGSize] = []
            let defaultBounds = CGRect(x: 0, y: 0, width: 595, height: 842)
            let pdfRenderer = UIGraphicsPDFRenderer(bounds: defaultBounds)
            try pdfRenderer.writePDF(to: tempURL) { ctx in
                for pageIndex in 0..<expectedPageCount {
                    if Task.isCancelled {
                        generationError = .cancelled
                        return
                    }

                    autoreleasepool {
                        let sourceAndRect: (UIImage, CGRect)?
                        if let sourcePDF,
                           let page = sourcePDF.page(at: pageIndex) {
                            let pageSize = PDFPageDisplayGeometry.size(of: page)
                            var sourceImage = renderPDFPage(page: page, size: pageSize, scale: scale)
                            if let adjustment = doc.imageAdjustment {
                                sourceImage = applyImageAdjustment(sourceImage, store: adjustment) ?? sourceImage
                            }
                            sourceAndRect = (sourceImage, CGRect(origin: .zero, size: pageSize))
                        } else if !pageFiles.isEmpty,
                                  pageFiles.indices.contains(pageIndex) {
                            if var sourceImage = AppState.loadImage(
                                fileName: pageFiles[pageIndex],
                                isVaulted: doc.isVaulted
                            ) {
                                if let adjustment = doc.imageAdjustment {
                                    sourceImage = applyImageAdjustment(sourceImage, store: adjustment) ?? sourceImage
                                }
                                let pageWidth: CGFloat = 595
                                let aspectRatio = max(sourceImage.size.width / max(sourceImage.size.height, 1), 0.01)
                                let pageRect = CGRect(x: 0, y: 0, width: pageWidth, height: pageWidth / aspectRatio)
                                sourceAndRect = (sourceImage, pageRect)
                            } else {
                                sourceAndRect = nil
                            }
                        } else if let vectorPage {
                            let pageRect = CGRect(x: 0, y: 0, width: 595, height: 595 / 1.6)
                            sourceAndRect = (vectorPage, pageRect)
                        } else {
                            sourceAndRect = nil
                        }

                        guard let (sourceImage, pageRect) = sourceAndRect,
                              let flattenedPage = compositePageImage(
                                sourceImage: sourceImage,
                                redactions: pageRedactions[pageIndex] ?? [],
                                watermark: watermark,
                                pageSize: pageRect.size,
                                rasterScale: scale
                              ) else {
                            generationError = .sourceUnavailable(page: pageIndex)
                            return
                        }

                        outputPageSizes.append(pageRect.size)
                        ctx.beginPage(withBounds: pageRect, pageInfo: [:])
                        flattenedPage.draw(in: pageRect)
                        progress(Double(pageIndex + 1) / Double(expectedPageCount))
                    }

                    if generationError != nil { return }
                }
            }
            if let generationError { throw generationError }
            try FileManager.default.setAttributes(
                [.protectionKey: FileProtectionType.complete],
                ofItemAtPath: tempURL.path
            )

            let normalizedCount = pageRedactions.values
                .flatMap { $0 }
                .count(where: { $0.style.isVisualObfuscation })
            var report = await ExportVerifier.verifyPDF(
                at: tempURL,
                expectedPageCount: expectedPageCount,
                expectedPageSizes: outputPageSizes,
                normalizedVisualObfuscations: normalizedCount,
                redactionRectsByPage: pageRedactions.mapValues { $0.map(\.rect) },
                redactionsApplied: pageRedactions.values.reduce(0) { $0 + $1.count },
                watermarkApplied: watermark != nil,
                remainingDetectedSensitiveElements: remainingDetectedSensitiveElements
            )
            guard report.isVerified else { throw ExportError.verificationFailed }
            report.unviewedPages = unviewedPages
            return SecurePDFExport(url: tempURL, report: report)
        } catch {
            try? FileManager.default.removeItem(at: tempURL)
            throw error
        }
    }

    private static func compositePageImage(
        sourceImage: UIImage,
        redactions: [Redaction],
        watermark: Watermark?,
        pageSize: CGSize,
        rasterScale: CGFloat
    ) -> UIImage? {
        let format = UIGraphicsImageRendererFormat()
        format.scale = max(1, rasterScale)
        let renderer = UIGraphicsImageRenderer(size: pageSize, format: format)

        let securedRedactions = redactions.map { redaction in
            var secured = redaction
            secured.style = redaction.style.secureExportStyle
            return secured
        }

        return renderer.image { ctx in
            let rect = CGRect(origin: .zero, size: pageSize)
            sourceImage.draw(in: rect)
            // Under the masks, so each mask stays solid and can be checked as such.
            if let wm = watermark {
                drawWatermarkCG(context: ctx.cgContext, in: rect, watermark: wm)
            }
            for r in securedRedactions {
                let rRect = CGRect(
                    x: r.rect.origin.x * pageSize.width, y: r.rect.origin.y * pageSize.height,
                    width: r.rect.width * pageSize.width, height: r.rect.height * pageSize.height
                )
                drawRedactionCG(context: ctx.cgContext, rect: rRect, style: r.style)
            }
        }
    }

    nonisolated static let sharedCIContext = CIContext(options: [.useSoftwareRenderer: false])
    private static let maxExportPixelDimension: CGFloat = 4096

    static func imageDataStrippingMetadata(_ image: UIImage, compressionQuality: CGFloat = 0.92) -> Data? {
        guard let cgImage = image.cgImage else { return nil }
        let mutableData = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(mutableData, UTType.jpeg.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(dest, cgImage, [kCGImageDestinationLossyCompressionQuality as String: compressionQuality] as CFDictionary)
        guard CGImageDestinationFinalize(dest) else { return nil }
        return mutableData as Data
    }

    static func exportAsImage(
        doc: DocumentItem,
        imageFileName: String?,
        redactions: [Redaction],
        watermark: Watermark?,
        scale: CGFloat,
        remainingDetectedSensitiveElements: Int = 0,
        unviewedPages: [Int] = []
    ) async throws -> SecureImageExport {
        var sourceImage = imageFileName.flatMap {
            AppState.loadImage(fileName: $0, isVaulted: doc.isVaulted)
        }
        if let adj = doc.imageAdjustment, let img = sourceImage {
            sourceImage = applyImageAdjustment(img, store: adj) ?? img
        }

        let baseSize: CGSize
        if let img = sourceImage {
            baseSize = img.size
        } else {
            baseSize = CGSize(width: 800, height: 500)
        }
        let rawWidth = baseSize.width * scale
        let rawHeight = baseSize.height * scale
        let longestSide = max(rawWidth, rawHeight, 1)
        let clampRatio = min(1, maxExportPixelDimension / longestSide)
        let scaledSize = CGSize(width: rawWidth * clampRatio, height: rawHeight * clampRatio)

        let vectorImage: UIImage? = sourceImage == nil ? await MainActor.run {
            renderVectorDoc(doc: doc, size: scaledSize)
        } : nil

        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: scaledSize, format: format)

        let securedRedactions = redactions.map { redaction in
            var secured = redaction
            secured.style = redaction.style.secureExportStyle
            return secured
        }

        let baseImage = renderer.image { ctx in
            let rect = CGRect(origin: .zero, size: scaledSize)
            let cgCtx = ctx.cgContext

            if let img = sourceImage {
                img.draw(in: CGRect(origin: .zero, size: scaledSize))
            } else if let img = vectorImage {
                img.draw(in: rect)
            }
            if let wm = watermark {
                drawWatermarkCG(context: cgCtx, in: rect, watermark: wm)
            }

            for r in securedRedactions {
                let redactRect = CGRect(
                    x: r.rect.origin.x * scaledSize.width,
                    y: r.rect.origin.y * scaledSize.height,
                    width: r.rect.width * scaledSize.width,
                    height: r.rect.height * scaledSize.height
                )
                drawRedactionCG(context: cgCtx, rect: redactRect, style: r.style)
            }
        }

        guard let data = imageDataStrippingMetadata(baseImage) else {
            throw ExportError.imageEncodingFailed
        }

        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("maskid_protected_\(UUID().uuidString).jpg")

        do {
            try data.write(to: tempURL, options: [.atomic, .completeFileProtection])
            var report = await ExportVerifier.verifyImage(
                at: tempURL,
                redactionRectsByPage: [0: redactions.map(\.rect)],
                redactionsApplied: redactions.count,
                normalizedVisualObfuscations: redactions.count(where: { $0.style.isVisualObfuscation }),
                watermarkApplied: watermark != nil,
                remainingDetectedSensitiveElements: remainingDetectedSensitiveElements
            )
            guard report.isVerified else { throw ExportError.verificationFailed }
            report.unviewedPages = unviewedPages
            return SecureImageExport(url: tempURL, report: report)
        } catch {
            try? FileManager.default.removeItem(at: tempURL)
            throw error
        }
    }

    @MainActor
    static func renderVectorDoc(doc: DocumentItem, size: CGSize) -> UIImage? {
        let view = DocumentView(
            kind: doc.kind,
            size: size,
            fields: doc.fields,
            redactions: [],
            watermark: nil,
            imageFileName: doc.imageFileName,
            isVaulted: doc.isVaulted
        )
        let renderer = ImageRenderer(content: view)
        renderer.scale = 3.0
        return renderer.uiImage
    }

    nonisolated static func applyImageAdjustment(_ image: UIImage, store: ImageAdjustmentStore) -> UIImage? {
        guard let cg = image.cgImage else { return image }
        var ci = CIImage(cgImage: cg)
        let ctx = sharedCIContext

        let ext = ci.extent
        let cropLeft = ext.width * CGFloat(store.cropLeft)
        let cropRight = ext.width * CGFloat(store.cropRight)
        let cropTop = ext.height * CGFloat(store.cropTop)
        let cropBottom = ext.height * CGFloat(store.cropBottom)
        let cropRect = CGRect(
            x: ext.minX + cropLeft,
            y: ext.minY + cropBottom,
            width: max(20, ext.width - cropLeft - cropRight),
            height: max(20, ext.height - cropTop - cropBottom)
        )
        ci = ci.cropped(to: cropRect)

        let colorFilter = CIFilter.colorControls()
        colorFilter.inputImage = ci
        colorFilter.brightness = Float(store.brightness)
        colorFilter.contrast = Float(store.contrast)
        colorFilter.saturation = Float(store.saturation)
        ci = colorFilter.outputImage ?? ci

        if store.sharpness > 0.001 {
            let sharpen = CIFilter.sharpenLuminance()
            sharpen.inputImage = ci
            sharpen.sharpness = Float(store.sharpness)
            sharpen.radius = 0.8
            ci = sharpen.outputImage ?? ci
        }

        guard let outCG = ctx.createCGImage(ci, from: ci.extent) else { return image }
        var result = UIImage(cgImage: outCG)

        if abs(store.rotation) > 0.001 {
            result = rotateUIImage(result, degrees: store.rotation) ?? result
        }

        if store.flipHorizontal || store.flipVertical {
            result = flipUIImage(result, h: store.flipHorizontal, v: store.flipVertical) ?? result
        }

        return result
    }

    nonisolated private static func rotateUIImage(_ image: UIImage, degrees: Double) -> UIImage? {
        let radians = CGFloat(degrees * .pi / 180)
        let rotatedRect = CGRect(origin: .zero, size: image.size)
            .applying(CGAffineTransform(rotationAngle: radians)).integral
        let format = UIGraphicsImageRendererFormat()
        format.scale = image.scale
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: rotatedRect.size, format: format)
        return renderer.image { ctx in
            let cgCtx = ctx.cgContext
            cgCtx.translateBy(x: rotatedRect.midX, y: rotatedRect.midY)
            cgCtx.rotate(by: radians)
            image.draw(in: CGRect(
                x: -image.size.width / 2,
                y: -image.size.height / 2,
                width: image.size.width,
                height: image.size.height
            ))
        }
    }

    nonisolated private static func flipUIImage(_ image: UIImage, h: Bool, v: Bool) -> UIImage? {
        let format = UIGraphicsImageRendererFormat()
        format.scale = image.scale
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: image.size, format: format)
        return renderer.image { ctx in
            let cgCtx = ctx.cgContext
            cgCtx.translateBy(x: h ? image.size.width : 0, y: v ? image.size.height : 0)
            cgCtx.scaleBy(x: h ? -1 : 1, y: v ? -1 : 1)
            image.draw(at: .zero)
        }
    }

    private static func renderPDFPage(page: PDFPage, size: CGSize, scale: CGFloat) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = max(1, scale)
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            let cgCtx = ctx.cgContext
            cgCtx.saveGState()
            cgCtx.translateBy(x: 0, y: size.height)
            cgCtx.scaleBy(x: 1, y: -1)
            page.draw(with: .cropBox, to: cgCtx)
            cgCtx.restoreGState()
        }
    }

    private static func drawRedactionCG(context: CGContext, rect: CGRect, style: MaskStyle) {
        switch style {
        case .blockWhite:
            context.setFillColor(UIColor.white.cgColor)
            context.fill(rect)
        default:
            context.setFillColor(UIColor.black.cgColor)
            context.fill(rect)
        }

        if style == .secure {
            context.saveGState()
            context.clip(to: rect)
            context.setFillColor(UIColor(Color(hex: "FFD60A")).cgColor)
            let dotSize: CGFloat = 1.6
            let spacing: CGFloat = 8
            var dotX = rect.minX + 2
            while dotX < rect.maxX {
                var dotY = rect.minY + 2
                while dotY < rect.maxY {
                    let dotRect = CGRect(
                        x: dotX - dotSize / 2,
                        y: dotY - dotSize / 2,
                        width: dotSize,
                        height: dotSize
                    )
                    context.fillEllipse(in: dotRect)
                    dotY += spacing
                }
                dotX += spacing
            }
            context.restoreGState()
        }

        if style == .redactedTag {
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.monospacedSystemFont(ofSize: min(rect.height * 0.5, 14), weight: .bold),
                .foregroundColor: UIColor(Color(hex: "FFD60A"))
            ]
            let text = LanguageManager.shared.model("model_mask_redacted_label") as NSString
            let textSize = text.size(withAttributes: attrs)
            text.draw(at: CGPoint(
                x: rect.midX - textSize.width / 2,
                y: rect.midY - textSize.height / 2
            ), withAttributes: attrs)
        }

        if style == .diagonal {
            context.setFillColor(UIColor(Color(hex: "FFD60A")).cgColor)
            var x = rect.minX
            while x < rect.maxX + rect.height {
                let path = UIBezierPath()
                path.move(to: CGPoint(x: x, y: rect.minY))
                path.addLine(to: CGPoint(x: x + 3, y: rect.minY))
                path.addLine(to: CGPoint(x: x + 3 - rect.height, y: rect.maxY))
                path.addLine(to: CGPoint(x: x - rect.height, y: rect.maxY))
                path.close()
                context.saveGState()
                context.clip(to: rect)
                path.fill()
                context.restoreGState()
                x += 6
            }
        }
    }

    private static func drawWatermarkCG(context: CGContext, in rect: CGRect, watermark: Watermark) {
        let layout = WatermarkLayout.cached(text: watermark.text, size: rect.size, isRepeating: watermark.isRepeating)
        let attributes: [NSAttributedString.Key: Any] = [
            .font: layout.font,
            .foregroundColor: UIColor(watermark.color).withAlphaComponent(CGFloat(watermark.opacity))
        ]
        context.saveGState()
        context.translateBy(x: rect.midX, y: rect.midY)
        context.rotate(by: WatermarkLayout.angle * .pi / 180)
        for center in layout.centers {
            (watermark.text as NSString).draw(
                at: CGPoint(x: center.x - layout.textSize.width / 2, y: center.y - layout.textSize.height / 2),
                withAttributes: attributes)
        }
        context.restoreGState()
    }
}

// MARK: - ShareSheetView

struct ShareSheetView: UIViewControllerRepresentable {
    let items: [Any]
    @Environment(\.colorScheme) private var scheme

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let vc = UIActivityViewController(activityItems: items, applicationActivities: nil)
        vc.overrideUserInterfaceStyle = scheme == .dark ? .dark : .light
        vc.view.tintColor = UIColor(ShieldTheme.accentColor(scheme))
        return vc
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {
        uiViewController.overrideUserInterfaceStyle = scheme == .dark ? .dark : .light
        uiViewController.view.tintColor = UIColor(ShieldTheme.accentColor(scheme))
    }
}
