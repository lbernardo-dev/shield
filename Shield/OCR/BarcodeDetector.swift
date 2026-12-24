import UIKit
import Vision

// MARK: - BarcodeDetectionItem

nonisolated struct BarcodeDetectionItem: Identifiable, Sendable {
    let id: String
    let symbology: String
    let payload: String?
    let normalizedRect: CGRect // 0..1 in standard top-left coordinate system

    init(id: String = UUID().uuidString, symbology: String, payload: String?, normalizedRect: CGRect) {
        self.id = id
        self.symbology = symbology
        self.payload = payload
        self.normalizedRect = normalizedRect
    }

    var isHighRisk: Bool {
        symbology.contains("PDF417") || symbology.contains("QR") || symbology.contains("Aztec") || symbology.contains("DataMatrix")
    }
}

// MARK: - BarcodeDetector

nonisolated enum BarcodeDetector {
    /// Runs on the caller's thread; call it from a background task.
    nonisolated static func detectBarcodes(in image: UIImage) -> [BarcodeDetectionItem] {
        guard let cgImage = image.cgImage else { return [] }
        let request = VNDetectBarcodesRequest()
        let wanted: [VNBarcodeSymbology] = [
            .qr, .microQR, .pdf417, .microPDF417, .aztec, .dataMatrix,
            .code128, .code39, .code93, .ean13, .ean8, .itf14, .upce
        ]
        let handler = VNImageRequestHandler(
            cgImage: cgImage,
            orientation: OCRService.visionOrientation(for: image.imageOrientation)
        )
        // The first revision needs no neural engine, so it still works where the current one cannot run.
        let revisions = [VNDetectBarcodesRequest.currentRevision, VNDetectBarcodesRequestRevision1]
        let succeeded = revisions.contains { revision in
            request.revision = revision
            let supported = (try? request.supportedSymbologies()) ?? []
            request.symbologies = wanted.filter(supported.contains)
            return (try? handler.perform([request])) != nil
        }
        guard succeeded else { return [] }
        return (request.results ?? []).map { code in
            let box = code.boundingBox
            return BarcodeDetectionItem(
                symbology: code.symbology.rawValue.replacingOccurrences(of: "VNBarcodeSymbology", with: ""),
                payload: code.payloadStringValue,
                normalizedRect: CGRect(x: box.minX, y: 1 - box.maxY, width: box.width, height: box.height)
            )
        }
    }
}
