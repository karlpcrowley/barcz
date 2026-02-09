import SwiftUI
import Vision
import VisionKit

/// Wraps DataScannerViewController for live camera barcode scanning.
struct BarcodeScannerView: View {
    @Environment(\.dismiss) private var dismiss
    var onScan: (String, BarcodeType?) -> Void

    @State private var scannedValue: String?
    @State private var scannedType: BarcodeType?
    @State private var showConfirmation = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ZStack {
                if DataScannerViewController.isSupported {
                    DataScannerRepresentable(
                        onBarcodeDetected: { value, type in
                            guard scannedValue == nil else { return }
                            scannedValue = value
                            scannedType = type
                            showConfirmation = true
                        }
                    )
                    .ignoresSafeArea()
                } else {
                    ContentUnavailableView(
                        "Camera Not Available",
                        systemImage: "camera.fill",
                        description: Text("Barcode scanning requires a device with a camera.")
                    )
                }
            }
            .navigationTitle("Scan Barcode")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .tint(.white)
                }
            }
            .toolbarBackground(.hidden, for: .navigationBar)
            .alert("Barcode Found", isPresented: $showConfirmation) {
                Button("Use This") {
                    if let value = scannedValue {
                        onScan(value, scannedType)
                    }
                    dismiss()
                }
                Button("Scan Again", role: .cancel) {
                    scannedValue = nil
                    scannedType = nil
                }
            } message: {
                if let value = scannedValue {
                    Text("\(scannedType?.displayName ?? "Barcode"): \(value)")
                }
            }
        }
    }
}

// MARK: - UIViewControllerRepresentable

private struct DataScannerRepresentable: UIViewControllerRepresentable {
    var onBarcodeDetected: (String, BarcodeType?) -> Void

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let scanner = DataScannerViewController(
            recognizedDataTypes: [.barcode()],
            qualityLevel: .balanced,
            recognizesMultipleItems: false,
            isHighFrameRateTrackingEnabled: false,
            isHighlightingEnabled: true
        )
        scanner.delegate = context.coordinator
        return scanner
    }

    func updateUIViewController(_ controller: DataScannerViewController, context: Context) {
        if !controller.isScanning {
            try? controller.startScanning()
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onBarcodeDetected: onBarcodeDetected)
    }

    class Coordinator: NSObject, DataScannerViewControllerDelegate {
        var onBarcodeDetected: (String, BarcodeType?) -> Void

        init(onBarcodeDetected: @escaping (String, BarcodeType?) -> Void) {
            self.onBarcodeDetected = onBarcodeDetected
        }

        func dataScanner(
            _ dataScanner: DataScannerViewController,
            didAdd addedItems: [RecognizedItem],
            allItems: [RecognizedItem]
        ) {
            guard let item = addedItems.first else { return }
            if case .barcode(let barcode) = item {
                let value = barcode.payloadStringValue ?? ""
                let type = BarcodeType.from(vnSymbology: barcode.observation.symbology)
                guard !value.isEmpty else { return }
                onBarcodeDetected(value, type)
            }
        }
    }
}
