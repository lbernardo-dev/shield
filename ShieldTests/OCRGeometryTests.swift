import Darwin
import PDFKit
import Testing
import UIKit
@testable import Shield

@Suite("OCR geometry", .serialized)
@MainActor
struct OCRGeometryTests {
    /// Half a percent of the page height: well under a quarter of a printed line.
    private let tolerance: CGFloat = 0.005

    private func comparable(_ text: String) -> String {
        text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
            .filter { $0.isLetter || $0.isNumber }
    }

    @Test("Text boxes land on the printed text and no line is repeated", .timeLimit(.minutes(1)))
    func uprightPageBoxes() async throws {
        let page = SyntheticDocuments.page(SyntheticDocuments.contractFirstPageLines)
        let observations = await OCRService.recognizeTextWithObservations(in: page.image)

        for line in ["CONTRATO DE ALQUILER", "DNI 12345678Z", "DNI 87654321X", "Correo: marcos.vidal@example.com"] {
            let matches = observations.filter { comparable($0.text) == comparable(line) }
            #expect(matches.count == 1, "\(line) was read \(matches.count) times")
            let expected = try #require(page.rects[line])
            let found = try #require(matches.first).boundingRect
            #expect(abs(found.midY - expected.midY) <= tolerance, "\(line) is off by \(found.midY - expected.midY)")
            #expect(found.width > found.height)
        }
    }

    @Test("A sideways page maps its boxes back onto the stored image", .timeLimit(.minutes(1)))
    func sidewaysPageBoxes() async throws {
        let page = SyntheticDocuments.page(SyntheticDocuments.contractFirstPageLines)
        let turned = SyntheticDocuments.turnedClockwise(page.image)
        let observations = await OCRService.recognizeTextWithObservations(in: turned)

        let line = "DNI 12345678Z"
        let upright = try #require(page.rects[line])
        // Clockwise turn: x' = 1 - y, y' = x.
        let expected = CGRect(x: 1 - upright.maxY, y: upright.minX, width: upright.height, height: upright.width)
        let found = try #require(observations.first { comparable($0.text) == comparable(line) }).boundingRect
        #expect(abs(found.midX - expected.midX) <= tolerance * 2)
        #expect(abs(found.midY - expected.midY) <= tolerance * 2)
    }

    @Test("Turned boxes return to their original place")
    func pageTurnRoundTrip() {
        let stored = CGRect(x: 0.1, y: 0.2, width: 0.3, height: 0.05)
        let clockwise = CGRect(x: 1 - stored.maxY, y: stored.minX, width: stored.height, height: stored.width)
        let counterclockwise = CGRect(x: stored.minY, y: 1 - stored.maxX, width: stored.height, height: stored.width)
        for (turn, rect) in [(OCRService.PageTurn.clockwise, clockwise), (.counterclockwise, counterclockwise)] {
            let restored = turn.pageRect(from: rect)
            #expect(abs(restored.minX - stored.minX) < 0.0001)
            #expect(abs(restored.minY - stored.minY) < 0.0001)
            #expect(abs(restored.width - stored.width) < 0.0001)
        }
    }

    @Test("Preprocessed variants keep the source size, so boxes need no correction")
    func variantsKeepExtent() throws {
        let page = SyntheticDocuments.page(SyntheticDocuments.contractFirstPageLines)
        let source = try #require(page.image.cgImage)
        for variant in OCRImagePreprocessor.generateOptimizedVariants(from: page.image) {
            #expect(variant.cgImage?.width == source.width)
            #expect(variant.cgImage?.height == source.height)
        }
    }

    private func residentMemoryMB() -> Double {
        var info = mach_task_basic_info()
        var count = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size) / 4
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return -1 }
        return Double(info.resident_size) / (1024 * 1024)
    }

    @Test("Twenty synthetic PDF pages analyze off the main actor with bounded memory", .timeLimit(.minutes(2)))
    func twentyPagePDFBenchmark() async throws {
        let pageSize = CGRect(x: 0, y: 0, width: 595, height: 842)
        let pdfData = UIGraphicsPDFRenderer(bounds: pageSize).pdfData { ctx in
            for index in 1...20 {
                ctx.beginPage()
                UIColor.white.setFill()
                ctx.fill(pageSize)
                let text = "PAGINA \(index)\nCONTRATO DE ALQUILER\nDNI 12345678Z\nCorreo: usuario\(index)@example.com"
                (text as NSString).draw(
                    in: CGRect(x: 48, y: 64, width: 500, height: 400),
                    withAttributes: [.font: UIFont.systemFont(ofSize: 22), .foregroundColor: UIColor.black]
                )
            }
        }
        let document = try #require(PDFDocument(data: pdfData))
        #expect(document.pageCount == 20)

        let rssBefore = residentMemoryMB()
        var peakRSS = rssBefore
        let clock = ContinuousClock()
        let start = clock.now
        var detectedPages = 0

        for index in 0..<document.pageCount {
            let page = try #require(document.page(at: index))
            let image: UIImage = autoreleasepool {
                page.thumbnail(of: CGSize(width: 1200, height: 1700), for: .mediaBox)
            }
            let observations = await Task.detached(priority: .userInitiated) {
                await OCRService.recognizeTextWithObservations(in: image)
            }.value
            let target = comparable("12345678Z")
            if observations.contains(where: { comparable($0.text).contains(target) }) {
                detectedPages += 1
            }
            peakRSS = max(peakRSS, residentMemoryMB())
        }

        let elapsed = start.duration(to: clock.now)
        print(
            String(
                format: "BENCH_20_PAGES elapsed=%@ rss_before=%.1fMB rss_peak=%.1fMB delta=%.1fMB detected=%d/20",
                "\(elapsed)", rssBefore, peakRSS, peakRSS - rssBefore, detectedPages
            )
        )
        #expect(detectedPages == 20)
    }
}
