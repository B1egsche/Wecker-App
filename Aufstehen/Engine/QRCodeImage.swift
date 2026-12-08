import UIKit
import CoreImage
import CoreImage.CIFilterBuiltins

/// Erzeugt das QR-Code-Bild – auch als DIN-A4-Seite zum Ausdrucken.
enum QRCodeImage {
    static func make(_ text: String, scale: CGFloat = 10) -> UIImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage?.transformed(by: CGAffineTransform(scaleX: scale, y: scale)),
              let cgImage = CIContext().createCGImage(output, from: output.extent)
        else {
            return nil
        }
        return UIImage(cgImage: cgImage)
    }

    /// DIN-A4-Seite (150 dpi) mit großem QR-Code und kurzem Hinweis.
    static func printablePage(_ text: String) -> UIImage? {
        guard let code = make(text, scale: 24) else { return nil }
        let page = CGSize(width: 1240, height: 1754)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true

        return UIGraphicsImageRenderer(size: page, format: format).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: page))
            context.cgContext.interpolationQuality = .none

            let side: CGFloat = 900
            code.draw(in: CGRect(x: (page.width - side) / 2, y: 330, width: side, height: side))

            drawCentered("Wecker aus? Hier scannen.", y: 170, size: 72, weight: .bold, color: .black, page: page)
            drawCentered("Ins Bad hängen – nicht neben das Bett legen.", y: 1300, size: 40, weight: .regular, color: .darkGray, page: page)
        }
    }

    private static func drawCentered(_ text: String, y: CGFloat, size: CGFloat, weight: UIFont.Weight, color: UIColor, page: CGSize) {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: size, weight: weight),
            .foregroundColor: color,
        ]
        let string = text as NSString
        let textSize = string.size(withAttributes: attributes)
        string.draw(at: CGPoint(x: (page.width - textSize.width) / 2, y: y), withAttributes: attributes)
    }
}
