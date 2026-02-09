import Foundation
import Vision

enum BarcodeType: String, CaseIterable, Codable, Identifiable {
    case code128
    case code39
    case code93
    case ean13
    case ean8
    case upcA
    case upcE
    case itf
    case codabar
    case pdf417
    case qr
    case aztec
    case dataMatrix

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .code128: "Code 128"
        case .code39: "Code 39"
        case .code93: "Code 93"
        case .ean13: "EAN-13"
        case .ean8: "EAN-8"
        case .upcA: "UPC-A"
        case .upcE: "UPC-E"
        case .itf: "ITF"
        case .codabar: "Codabar"
        case .pdf417: "PDF417"
        case .qr: "QR Code"
        case .aztec: "Aztec"
        case .dataMatrix: "Data Matrix"
        }
    }

    var isLinear: Bool {
        switch self {
        case .qr, .aztec, .dataMatrix: false
        default: true
        }
    }

    var systemImage: String {
        isLinear ? "barcode" : "qrcode"
    }

    var inputHint: String {
        switch self {
        case .ean13: "Enter 13 digits"
        case .ean8: "Enter 8 digits"
        case .upcA: "Enter 12 digits"
        case .upcE: "Enter 6–8 digits"
        case .code128: "Letters, digits, or symbols"
        case .code39: "A–Z, 0–9, - . $ / + % space"
        case .code93: "A–Z and 0–9"
        case .itf: "Even number of digits"
        case .codabar: "0–9 and - $ : / . +"
        case .qr, .aztec, .pdf417, .dataMatrix: "Any text, URL, or number"
        }
    }

    // MARK: - CIFilter generation

    var ciFilterName: String? {
        switch self {
        case .code128: "CICode128BarcodeGenerator"
        case .qr: "CIQRCodeGenerator"
        case .aztec: "CIAztecCodeGenerator"
        case .pdf417: "CIPDF417BarcodeGenerator"
        default: nil
        }
    }

    var canGenerate: Bool {
        ciFilterName != nil || fallbackType != nil
    }

    /// Types without a native CIFilter fall back to Code 128
    var fallbackType: BarcodeType? {
        if ciFilterName != nil { return nil }
        switch self {
        case .code39, .code93, .ean13, .ean8, .upcA, .upcE, .itf, .codabar:
            return .code128
        default:
            return nil
        }
    }

    // MARK: - Vision symbology mapping

    var vnSymbology: VNBarcodeSymbology {
        switch self {
        case .code128: .code128
        case .code39: .code39
        case .code93: .code93
        case .ean13: .ean13
        case .ean8: .ean8
        case .upcA: .ean13   // UPC-A is a subset of EAN-13
        case .upcE: .upce
        case .itf: .itf14
        case .codabar: .codabar
        case .pdf417: .pdf417
        case .qr: .qr
        case .aztec: .aztec
        case .dataMatrix: .dataMatrix
        }
    }

    static func from(vnSymbology sym: VNBarcodeSymbology) -> BarcodeType? {
        switch sym {
        case .code128:                                          return .code128
        case .code39, .code39Checksum,
             .code39FullASCII, .code39FullASCIIChecksum:        return .code39
        case .code93, .code93i:                                 return .code93
        case .ean13:                                            return .ean13
        case .ean8:                                             return .ean8
        case .upce:                                             return .upcE
        case .itf14, .i2of5, .i2of5Checksum:                   return .itf
        case .codabar:                                          return .codabar
        case .pdf417, .microPDF417:                             return .pdf417
        case .qr, .microQR:                                     return .qr
        case .aztec:                                            return .aztec
        case .dataMatrix:                                       return .dataMatrix
        default:                                                return nil
        }
    }

    // MARK: - Grouping for picker

    static var linearTypes: [BarcodeType] {
        allCases.filter(\.isLinear)
    }

    static var matrixTypes: [BarcodeType] {
        allCases.filter { !$0.isLinear }
    }

    // MARK: - Auto-detection from input value

    /// Infer the most likely barcode type from user input.
    static func detect(from input: String) -> BarcodeType {
        let trimmed = input.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return .code128 }

        let isAllDigits = trimmed.allSatisfy(\.isNumber)

        // URL-like → QR
        let lower = trimmed.lowercased()
        if lower.hasPrefix("http://") || lower.hasPrefix("https://") ||
           lower.hasPrefix("www.") {
            return .qr
        }

        // Very long text → QR (most 1D types can't hold this much)
        if trimmed.count > 80 { return .qr }

        // Digit-only strings: match by length to common standards
        if isAllDigits {
            switch trimmed.count {
            case 13: return .ean13
            case 8:  return .ean8
            case 12: return .upcA
            case 6, 7: return .upcE
            case 14: return .itf
            default: return .code128
            }
        }

        // Contains characters outside Code 39 set → Code 128
        let code39Set = CharacterSet.uppercaseLetters
            .union(.decimalDigits)
            .union(CharacterSet(charactersIn: "-.$/+% "))
        if trimmed.unicodeScalars.allSatisfy({ code39Set.contains($0) }) &&
           trimmed == trimmed.uppercased() && trimmed.count <= 43 {
            return .code39
        }

        return .code128
    }
}
