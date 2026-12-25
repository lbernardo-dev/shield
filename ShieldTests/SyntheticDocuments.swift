import UIKit

/// Synthetic pages with known text positions. Every person, number and address is invented.
enum SyntheticDocuments {
    struct Line {
        let text: String
        let y: CGFloat
        var size: CGFloat = 30
        var weight: UIFont.Weight = .regular
    }

    struct Page {
        let image: UIImage
        /// Normalized, top-left origin rectangle where each line was drawn.
        let rects: [String: CGRect]
    }

    static let pageSize = CGSize(width: 1_240, height: 1_754)

    static let contractFirstPageLines = [
        Line(text: "CONTRATO DE ALQUILER", y: 110, size: 44, weight: .bold),
        Line(text: "En Valencia, a 12/03/2026, reunidos:", y: 250),
        Line(text: "Arrendadora: Lucía Ferrer Montes", y: 340),
        Line(text: "DNI 12345678Z", y: 410),
        Line(text: "Fecha de nacimiento: 14/02/1980", y: 480),
        Line(text: "Domicilio: Calle del Olmo 27, 46003 Valencia", y: 550),
        Line(text: "Arrendatario: Marcos Vidal Peña", y: 700),
        Line(text: "DNI 87654321X", y: 770),
        Line(text: "Fecha de nacimiento: 30/11/1991", y: 840),
        Line(text: "Correo: marcos.vidal@example.com", y: 910),
        Line(text: "Teléfono: +34 612 345 678", y: 980)
    ]

    static let contractSecondPageLines = [
        Line(text: "FORMA DE PAGO", y: 110, size: 44, weight: .bold),
        Line(text: "IBAN ES91 2100 0418 4502 0005 1332 a nombre de la arrendadora", y: 260),
        Line(text: "Tarjeta 4111 1111 1111 1111 12/28", y: 350),
        Line(text: "La renta mensual se abona los cinco primeros días.", y: 440)
    ]

    static func page(_ lines: [Line], size: CGSize = pageSize) -> Page {
        var rects: [String: CGRect] = [:]
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let image = UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            for line in lines {
                let attributes: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: line.size, weight: line.weight),
                    .foregroundColor: UIColor.black
                ]
                let text = line.text as NSString
                let measured = text.size(withAttributes: attributes)
                let origin = CGPoint(x: 110, y: line.y)
                text.draw(at: origin, withAttributes: attributes)
                rects[line.text] = CGRect(
                    x: origin.x / size.width,
                    y: origin.y / size.height,
                    width: measured.width / size.width,
                    height: measured.height / size.height
                )
            }
        }
        return Page(image: image, rects: rects)
    }

    /// The same page as if the sheet had been photographed sideways.
    static func turnedClockwise(_ image: UIImage) -> UIImage {
        let size = CGSize(width: image.size.height, height: image.size.width)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            context.cgContext.translateBy(x: size.width, y: 0)
            context.cgContext.rotate(by: .pi / 2)
            image.draw(at: .zero)
        }
    }

    static func qrCode(payload: String, side: CGFloat = 1_000) -> UIImage {
        let filter = CIFilter(name: "CIQRCodeGenerator", parameters: ["inputMessage": Data(payload.utf8)])!
        let code = filter.outputImage!
        let scaled = code.transformed(by: CGAffineTransform(
            scaleX: side * 0.4 / code.extent.width,
            y: side * 0.4 / code.extent.height
        ))
        let cgImage = CIContext().createCGImage(scaled, from: scaled.extent)!
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(x: 0, y: 0, width: side, height: side))
            UIImage(cgImage: cgImage).draw(in: CGRect(x: side * 0.5, y: side * 0.1, width: side * 0.4, height: side * 0.4))
        }
    }
}
