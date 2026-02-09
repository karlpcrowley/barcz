import SwiftUI
import UIKit

/// Renders a barcode image from a value and type using CIFilter.
struct BarcodeImageView: View {
    let value: String
    let type: BarcodeType

    var body: some View {
        if let image = BarcodeGenerator.generate(value: value, type: type) {
            Image(uiImage: image)
                .interpolation(.none)
                .resizable()
                .scaledToFit()
        } else {
            ContentUnavailableView {
                Label("Cannot Render", systemImage: type.systemImage)
            } description: {
                Text(value)
                    .font(.system(.caption, design: .monospaced))
            }
        }
    }
}

#Preview {
    VStack(spacing: 30) {
        BarcodeImageView(value: "1234567890", type: .code128)
            .frame(height: 100)
        BarcodeImageView(value: "https://example.com", type: .qr)
            .frame(height: 200)
    }
    .padding()
}
