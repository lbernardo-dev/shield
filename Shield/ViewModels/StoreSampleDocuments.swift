#if DEBUG
import UIKit

/// Invented documents, drawn in full, for the App Store pictures (`-aso-store`).
/// Nothing here belongs to a real person and none of it copies an official design.
@MainActor
enum StoreSampleDocuments {
    static let isEnabled = ProcessInfo.processInfo.arguments.contains("-aso-store")

    private static let ink = UIColor(red: 0.07, green: 0.12, blue: 0.20, alpha: 1)
    private static let soft = UIColor(red: 0.36, green: 0.42, blue: 0.50, alpha: 1)

    static func documents(_ language: AppLanguage) -> [DocumentItem] {
        let es = language == .es
        let now = Date()
        return [
            identity(es, id: "aso-identity", date: now),
            contract(es, date: now.addingTimeInterval(-86_400)),
            payslip(es, date: now.addingTimeInterval(-2 * 86_400)),
            passport(es, date: now.addingTimeInterval(-5 * 86_400)),
            paper(es, id: "aso-bank", file: "statement", es ? "Extracto bancario" : "Bank statement", .finance, now.addingTimeInterval(-9 * 86_400)),
            paper(es, id: "aso-medical", file: "medical", es ? "Informe médico" : "Medical report", .health, now.addingTimeInterval(-14 * 86_400)),
            paper(es, id: "aso-deed", file: "deed", es ? "Escritura de la casa" : "House deed", .work, now.addingTimeInterval(-30 * 86_400)),
        ]
    }

    // MARK: Identity card

    private static func identity(_ es: Bool, id: String, date: Date) -> DocumentItem {
        let page = Page(name: "store-identity.jpg", size: CGSize(width: 1600, height: 1010))
        page.draw { page in
            page.gradient(UIColor(red: 0.90, green: 0.95, blue: 0.97, alpha: 1), UIColor(red: 0.97, green: 0.92, blue: 0.86, alpha: 1))
            page.waves(UIColor(red: 0.30, green: 0.52, blue: 0.66, alpha: 0.16))
            page.fill(CGRect(x: 0, y: 0, width: 1600, height: 126), UIColor(red: 0.13, green: 0.25, blue: 0.47, alpha: 1))
            page.text(es ? "DOCUMENTO DE IDENTIDAD" : "IDENTITY CARD", at: CGPoint(x: 60, y: 34), size: 52, weight: .bold, color: .white)
            page.text(es ? "MUESTRA" : "SAMPLE", at: CGPoint(x: 1330, y: 44), size: 38, weight: .semibold, color: UIColor.white.withAlphaComponent(0.8))
            page.portrait(CGRect(x: 60, y: 176, width: 360, height: 470))
            page.field("name", es ? "APELLIDOS Y NOMBRE" : "SURNAME AND NAME", es ? "SOLER VEGA, ALBA" : "RIVERS, ALEX", .fullName, x: 480, y: 176, size: 52)
            page.field("birth", es ? "NACIMIENTO" : "DATE OF BIRTH", "14/03/1990", .dateOfBirth, x: 480, y: 312)
            page.field("expiry", es ? "VÁLIDO HASTA" : "VALID UNTIL", "12/11/2031", .expirationDate, x: 1000, y: 312)
            page.field("number", es ? "NÚMERO" : "NUMBER", es ? "00000000T" : "D4829-0017", .documentNumber, x: 480, y: 440)
            page.field("support", es ? "SOPORTE" : "SUPPORT NO.", "XYZ000417", .supportNumber, x: 1000, y: 440)
            page.field("address", es ? "DOMICILIO" : "ADDRESS", es ? "C. INVENTADA 12, 3.º B" : "12 MADE-UP STREET", .address, x: 480, y: 568)
            page.signature(CGRect(x: 90, y: 682, width: 300, height: 74))
            page.mrz(es ? ["IDXXX000417<<<00000000T<<<<<<<", "SOLER<VEGA<<ALBA<<<<<<<<<<<<<<"] : ["IDXXX000417<<<D48290017<<<<<<<", "RIVERS<<ALEX<<<<<<<<<<<<<<<<<<"], y: 796)
        }
        var item = page.item(
            id: id, title: es ? "DNI" : "ID card", category: .identity, date: date,
            covered: ["photo", "birth", "expiry", "support", "address", "signature", "mrz"])
        item.isFavorite = true
        let day = Date().formatted(.dateTime.day().month(.abbreviated).year().locale(Locale(identifier: es ? "es" : "en")))
        item.watermark = Watermark(text: es ? "Solo para Hotel Sol · \(day)" : "Only for Northside Lettings · \(day)", opacity: 0.24, recipient: es ? "Hotel Sol" : "Northside Lettings")
        return item
    }

    // MARK: Passport

    private static func passport(_ es: Bool, date: Date) -> DocumentItem {
        let page = Page(name: "store-passport.jpg", size: CGSize(width: 1500, height: 1050))
        page.draw { page in
            page.gradient(UIColor(red: 0.98, green: 0.93, blue: 0.90, alpha: 1), UIColor(red: 0.90, green: 0.93, blue: 0.98, alpha: 1))
            page.waves(UIColor(red: 0.66, green: 0.30, blue: 0.34, alpha: 0.14))
            page.text(es ? "PASAPORTE · MUESTRA" : "PASSPORT · SAMPLE", at: CGPoint(x: 60, y: 48), size: 50, weight: .bold, color: UIColor(red: 0.50, green: 0.13, blue: 0.20, alpha: 1))
            page.portrait(CGRect(x: 60, y: 160, width: 380, height: 490))
            page.field("name", es ? "NOMBRE" : "NAME", es ? "ALBA SOLER VEGA" : "ALEX RIVERS", .fullName, x: 500, y: 160, size: 50)
            page.field("number", es ? "PASAPORTE N.º" : "PASSPORT NO.", "XX0000417", .documentNumber, x: 500, y: 300)
            page.field("birth", es ? "NACIMIENTO" : "DATE OF BIRTH", "14/03/1990", .dateOfBirth, x: 500, y: 440)
            page.field("expiry", es ? "CADUCA" : "EXPIRES", "03/09/2034", .expirationDate, x: 980, y: 440)
            page.mrz(["P<XXXSOLER<VEGA<<ALBA<<<<<<<<<", "XX00004170XXX9003142F3409034<<"], y: 820)
        }
        var item = page.item(
            id: "aso-passport", title: es ? "Pasaporte" : "Passport", category: .travel, date: date,
            covered: ["photo", "number", "birth", "mrz"])
        item.fields.expires = "03/09/2034"
        item.isVaulted = true
        return item.stored(page)
    }

    // MARK: Papers

    private static func contract(_ es: Bool, date: Date) -> DocumentItem {
        let name = es ? "Alba Soler Vega" : "Alex Rivers"
        let bodies = es
            ? ["Doña \(name), con documento 00000000T, alquila la vivienda de la calle Inventada 12.",
               "La renta de 850 € se paga el día 5 de cada mes. Alba Soler Vega entrega una fianza.",
               "Leído y conforme, firma Alba Soler Vega en la ciudad de Muestra."]
            : ["\(name), with document D4829-0017, rents the flat at 12 Made-up Street.",
               "The rent of 850 is paid on day 5 of each month. Alex Rivers pays a deposit.",
               "Read and agreed, signed by Alex Rivers in the city of Sample."]
        let pages = bodies.enumerated().map { index, body in
            let page = Page(name: "store-contract-\(index + 1).jpg", size: CGSize(width: 1240, height: 1754))
            page.draw { page in
                page.fill(CGRect(origin: .zero, size: page.size), .white)
                page.text(es ? "CONTRATO DE ALQUILER" : "RENTAL AGREEMENT", at: CGPoint(x: 110, y: 120), size: 58, weight: .bold)
                page.text(es ? "Página \(index + 1) de 3" : "Page \(index + 1) of 3", at: CGPoint(x: 110, y: 204), size: 32, color: soft)
                page.paragraph("\(index + 1). " + body, in: CGRect(x: 110, y: 320, width: 1020, height: 400), size: 46)
                page.lines(from: 720, count: 11)
                if index == 2 { page.signature(CGRect(x: 660, y: 1420, width: 420, height: 150)) }
            }
            return page
        }
        var item = DocumentItem(
            id: "aso-rental", kind: .photo, title: es ? "Contrato de alquiler" : "Rental agreement", category: .work, date: date,
            redactionCount: 9, imageFileName: pages[0].name, pageFileNames: pages.map(\.name))
        item.pageRedactions = [DocumentPageRedactions(pageIndex: 2, redactions: [Redaction(rect: pages[2].rects["signature"]!)])]
        return item
    }

    private static func payslip(_ es: Bool, date: Date) -> DocumentItem {
        let page = Page(name: "store-payslip.jpg", size: CGSize(width: 1240, height: 1754))
        page.draw { page in
            page.fill(CGRect(origin: .zero, size: page.size), .white)
            page.text(es ? "NÓMINA · MUESTRA" : "PAYSLIP · SAMPLE", at: CGPoint(x: 110, y: 120), size: 58, weight: .bold)
            page.field("name", es ? "NOMBRE" : "NAME", es ? "ALBA SOLER VEGA" : "ALEX RIVERS", .fullName, x: 110, y: 260)
            page.field("iban", es ? "CUENTA" : "ACCOUNT", "XX00 0000 0000 0417", .iban, x: 110, y: 400)
            page.lines(from: 600, count: 14)
        }
        return page.item(
            id: "aso-payslip", title: es ? "Nómina de abril" : "April payslip", category: .work, date: date, covered: ["iban"])
    }

    private static func paper(
        _ es: Bool, id: String, file: String, _ title: String, _ category: DocumentCategory, _ date: Date
    ) -> DocumentItem {
        let page = Page(name: "store-\(file).jpg", size: CGSize(width: 1240, height: 1754))
        page.draw { page in
            page.fill(CGRect(origin: .zero, size: page.size), .white)
            page.fill(CGRect(x: 0, y: 0, width: 1240, height: 90), UIColor(red: 0.17, green: 0.28, blue: 0.72, alpha: 1))
            page.text(title.uppercased(), at: CGPoint(x: 110, y: 160), size: 58, weight: .bold)
            page.field("name", es ? "NOMBRE" : "NAME", es ? "ALBA SOLER VEGA" : "ALEX RIVERS", .fullName, x: 110, y: 280)
            page.field("iban", es ? "CUENTA" : "ACCOUNT", "XX00 0000 0000 0417", .iban, x: 110, y: 400)
            page.lines(from: 580, count: 14)
        }
        var item = page.item(
            id: id, title: title, category: category, date: date, covered: ["name", "iban"])
        item.isVaulted = true
        return item.stored(page)
    }

    // MARK: - Drawing

    @MainActor
    final class Page {
        let name: String
        let size: CGSize
        private(set) var rects: [String: CGRect] = [:]
        private var texts: [(kind: OCRSensitiveEntityKind, text: String, rect: CGRect)] = []
        private var image = UIImage()
        private var context: CGContext!

        init(name: String, size: CGSize) {
            self.name = name
            self.size = size
        }

        func draw(_ body: (Page) -> Void) {
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            image = UIGraphicsImageRenderer(size: size, format: format).image { renderer in
                context = renderer.cgContext
                body(self)
            }
            context = nil
            save(isVaulted: false)
        }

        func save(isVaulted: Bool) {
            let url = AppState.resolveImageURL(fileName: name, isVaulted: isVaulted)
            try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            if let data = image.jpegData(compressionQuality: 0.94) { try? SecureFileStore.shared.write(data, to: url) }
        }

        func item(id: String, title: String, category: DocumentCategory, date: Date, covered: [String]) -> DocumentItem {
            var fields = DocumentFields.empty
            let evidence = texts.map { OCRTextEvidence(pageIndex: 0, text: $0.text, boundingRect: $0.rect, confidence: 0.98) }
            fields.ocrPageEvidence = [OCRPageEvidence(
                pageIndex: 0, observations: evidence,
                entities: zip(texts, evidence).map { text, line in
                    OCRSensitiveEntity(kind: text.kind, value: text.text, pageIndex: 0, evidenceIDs: [line.id], confidence: 0.98)
                })]
            fields.ocrPageTexts = [texts.map(\.text).joined(separator: "\n")]
            fields.ocrFullText = fields.ocrPageTexts?.first
            fields.ocrFaceSuggestions = []
            fields.ocrFaceSuggestionsRevision = OCRService.faceSuggestionRevision
            let masks = covered.compactMap { rects[$0] }.map { Redaction(rect: $0, style: .block, isSuggested: true) }
            return DocumentItem(
                id: id, kind: .photo, title: title, category: category, date: date, redactionCount: masks.count,
                imageFileName: name, pageFileNames: [name], fields: fields,
                pageRedactions: [DocumentPageRedactions(pageIndex: 0, redactions: masks)])
        }

        func fill(_ rect: CGRect, _ color: UIColor) {
            color.setFill()
            context.fill(rect)
        }

        func gradient(_ from: UIColor, _ to: UIColor) {
            let gradient = CGGradient(colorsSpace: nil, colors: [from.cgColor, to.cgColor] as CFArray, locations: nil)!
            context.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: size.width, y: size.height), options: [])
        }

        func waves(_ color: UIColor) {
            color.setStroke()
            for row in stride(from: 90.0, to: Double(size.height), by: 22) {
                let path = UIBezierPath()
                path.move(to: CGPoint(x: 0, y: row))
                for x in stride(from: 0.0, through: Double(size.width), by: 20) {
                    path.addLine(to: CGPoint(x: x, y: row + 22 * sin(x / 90 + row / 60)))
                }
                path.lineWidth = 2
                path.stroke()
            }
        }

        @discardableResult
        func text(_ text: String, at point: CGPoint, size: CGFloat, weight: UIFont.Weight = .regular, color: UIColor = ink) -> CGRect {
            let attributes: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color]
            (text as NSString).draw(at: point, withAttributes: attributes)
            return CGRect(origin: point, size: (text as NSString).size(withAttributes: attributes))
        }

        func paragraph(_ text: String, in rect: CGRect, size: CGFloat) {
            let style = NSMutableParagraphStyle()
            style.lineSpacing = 18
            (text as NSString).draw(in: rect, withAttributes: [
                .font: UIFont.systemFont(ofSize: size), .foregroundColor: ink, .paragraphStyle: style,
            ])
        }

        func lines(from top: CGFloat, count: Int) {
            for row in 0..<count {
                let width = [1020, 960, 1000, 700][row % 4]
                fill(CGRect(x: 110, y: Int(top) + row * 58, width: width, height: 16), UIColor(white: 0.86, alpha: 1))
            }
        }

        func field(
            _ key: String, _ label: String, _ value: String, _ kind: OCRSensitiveEntityKind, x: CGFloat, y: CGFloat, size: CGFloat = 46
        ) {
            text(label, at: CGPoint(x: x, y: y), size: 25, weight: .semibold, color: soft)
            let rect = text(value, at: CGPoint(x: x, y: y + 38), size: size, weight: .bold)
            record(key, rect.insetBy(dx: -14, dy: 4))
            texts.append((kind, value, normalized(rect.insetBy(dx: -8, dy: 4))))
        }

        func mrz(_ rows: [String], y: CGFloat) {
            fill(CGRect(x: 0, y: y - 24, width: size.width, height: size.height - y + 24), UIColor.white.withAlphaComponent(0.78))
            let attributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.monospacedSystemFont(ofSize: 66, weight: .medium), .foregroundColor: ink,
                .kern: (size.width - 120) / 30 - 66 * 0.6,
            ]
            for (index, row) in rows.enumerated() {
                (row as NSString).draw(at: CGPoint(x: 60, y: y + CGFloat(index) * 88), withAttributes: attributes)
            }
            let rect = CGRect(x: 40, y: y - 4, width: size.width - 80, height: 180)
            record("mrz", rect)
            texts.append((.mrz, rows.joined(separator: "\n"), normalized(rect.insetBy(dx: 4, dy: 4))))
        }

        func signature(_ rect: CGRect) {
            let path = UIBezierPath()
            path.move(to: CGPoint(x: rect.minX + 10, y: rect.midY + 10))
            for step in 0..<5 {
                let x = rect.minX + 10 + CGFloat(step) * rect.width / 5
                path.addCurve(
                    to: CGPoint(x: x + rect.width / 5, y: rect.midY + CGFloat(step % 2) * 14),
                    controlPoint1: CGPoint(x: x + rect.width / 12, y: rect.minY - 20),
                    controlPoint2: CGPoint(x: x + rect.width / 9, y: rect.maxY + 24))
            }
            UIColor(red: 0.12, green: 0.20, blue: 0.55, alpha: 1).setStroke()
            path.lineWidth = 5
            path.stroke()
            record("signature", rect.insetBy(dx: -16, dy: -10))
        }

        /// A drawn bust, so that no real face appears in the pictures.
        func portrait(_ rect: CGRect) {
            context.saveGState()
            UIBezierPath(roundedRect: rect, cornerRadius: 14).addClip()
            fill(rect, UIColor(red: 0.74, green: 0.83, blue: 0.88, alpha: 1))
            UIColor(red: 0.20, green: 0.27, blue: 0.40, alpha: 1).setFill()
            UIBezierPath(ovalIn: CGRect(x: rect.midX - rect.width * 0.46, y: rect.maxY - rect.height * 0.30, width: rect.width * 0.92, height: rect.height * 0.6)).fill()
            UIColor(red: 0.30, green: 0.20, blue: 0.16, alpha: 1).setFill()
            UIBezierPath(ovalIn: CGRect(x: rect.midX - rect.width * 0.29, y: rect.minY + rect.height * 0.13, width: rect.width * 0.58, height: rect.height * 0.56)).fill()
            UIColor(red: 0.93, green: 0.76, blue: 0.64, alpha: 1).setFill()
            UIBezierPath(ovalIn: CGRect(x: rect.midX - rect.width * 0.21, y: rect.minY + rect.height * 0.22, width: rect.width * 0.42, height: rect.height * 0.44)).fill()
            context.restoreGState()
            record("photo", rect)
        }

        private func record(_ key: String, _ rect: CGRect) { rects[key] = normalized(rect) }

        private func normalized(_ rect: CGRect) -> CGRect {
            CGRect(x: rect.minX / size.width, y: rect.minY / size.height, width: rect.width / size.width, height: rect.height / size.height)
        }
    }
}

private extension DocumentItem {
    /// The Vault keeps its files apart.
    @MainActor
    func stored(_ page: StoreSampleDocuments.Page) -> DocumentItem {
        page.save(isVaulted: isVaulted)
        return self
    }
}
#endif
