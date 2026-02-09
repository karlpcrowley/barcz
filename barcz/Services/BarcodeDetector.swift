import Vision
import UIKit

struct DetectedBarcode: Identifiable {
    let id = UUID()
    let value: String
    let type: BarcodeType
}

enum BarcodeDetector {

    /// Detect barcodes in a UIImage using the Vision framework.
    static func detect(in image: UIImage) async -> [DetectedBarcode] {
        guard let cgImage = image.cgImage else { return [] }
        return await detect(in: cgImage)
    }

    /// Detect barcodes in a CGImage.
    static func detect(in cgImage: CGImage) async -> [DetectedBarcode] {
        await withCheckedContinuation { continuation in
            let request = VNDetectBarcodesRequest { request, _ in
                guard let results = request.results as? [VNBarcodeObservation] else {
                    continuation.resume(returning: [])
                    return
                }
                let barcodes = results.compactMap { obs -> DetectedBarcode? in
                    guard let payload = obs.payloadStringValue else { return nil }
                    let type = BarcodeType.from(vnSymbology: obs.symbology) ?? .code128
                    return DetectedBarcode(value: payload, type: type)
                }
                continuation.resume(returning: barcodes)
            }
            request.symbologies = BarcodeType.allCases.map(\.vnSymbology)
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            try? handler.perform([request])
        }
    }
}
