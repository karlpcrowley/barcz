import UIKit
import CoreImage
import CoreImage.CIFilterBuiltins

enum BarcodeGenerator {

    private static let context = CIContext()

    /// Generate a barcode UIImage for the given value and type.
    static func generate(value: String, type: BarcodeType, size: CGSize = CGSize(width: 600, height: 200)) -> UIImage? {
        let effectiveType = type.ciFilterName != nil ? type : (type.fallbackType ?? type)
        guard let filterName = effectiveType.ciFilterName,
              let data = value.data(using: .utf8),
              let filter = CIFilter(name: filterName) else { return nil }

        filter.setValue(data, forKey: "inputMessage")

        if filterName == "CIQRCodeGenerator" {
            filter.setValue("M", forKey: "inputCorrectionLevel")
        }

        guard let ciImage = filter.outputImage else { return nil }

        let is2D = !effectiveType.isLinear
        let targetSize = is2D ? CGSize(width: size.width, height: size.width) : size
        let scaleX = targetSize.width / ciImage.extent.width
        let scaleY = targetSize.height / ciImage.extent.height
        let scale = is2D ? min(scaleX, scaleY) : scaleX

        let transformed: CIImage
        if is2D {
            transformed = ciImage.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        } else {
            transformed = ciImage.transformed(by: CGAffineTransform(scaleX: scaleX, y: scaleY))
        }

        guard let cgImage = context.createCGImage(transformed, from: transformed.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}
