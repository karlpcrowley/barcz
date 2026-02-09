import SwiftUI

struct CardShareData: Codable {
    let name: String
    let barcodeValue: String
    let barcodeType: String
    let notes: String
    let expiryDate: Date?

    init(from card: BarcodeCard) {
        self.name = card.name
        self.barcodeValue = card.barcodeValue
        self.barcodeType = card.barcodeType.rawValue
        self.notes = card.notes
        self.expiryDate = card.expiryDate
    }
}

enum CardShareManager {

    /// Generate a shareable text representation of the card.
    static func shareText(from card: BarcodeCard) -> String {
        var text = "🎫 \(card.name)\n"
        text += "Barcode: \(card.barcodeValue)\n"
        text += "Type: \(card.barcodeType.displayName)\n"

        if let expiryDate = card.expiryDate {
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            text += "Expires: \(formatter.string(from: expiryDate))\n"
        }

        if !card.notes.isEmpty {
            text += "\nNotes: \(card.notes)\n"
        }

        text += "\nShared from barcz"
        return text
    }

    /// Encode card data for sharing (can be QR'd, messaged, etc.).
    static func encodeCard(_ card: BarcodeCard) -> String? {
        let shareData = CardShareData(from: card)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601

        guard let data = try? encoder.encode(shareData),
              let json = String(data: data, encoding: .utf8) else {
            return nil
        }
        return json
    }

    /// Decode shared card data.
    static func decodeCard(from json: String) -> BarcodeCard? {
        guard let data = json.data(using: .utf8) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        guard let shareData = try? decoder.decode(CardShareData.self, from: data) else {
            return nil
        }

        let type = BarcodeType(rawValue: shareData.barcodeType) ?? .code128
        let card = BarcodeCard(
            name: shareData.name,
            barcodeValue: shareData.barcodeValue,
            barcodeType: type,
            notes: shareData.notes,
            expiryDate: shareData.expiryDate
        )
        return card
    }

    /// Present the system share sheet for a card.
    static func share(_ card: BarcodeCard, from viewController: UIViewController) {
        let text = shareText(from: card)
        let activityViewController = UIActivityViewController(activityItems: [text], applicationActivities: nil)
        viewController.present(activityViewController, animated: true)
    }
}
