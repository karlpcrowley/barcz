import Foundation
import SwiftData

@Model
final class BarcodeCard {
    @Attribute(.unique) var id: UUID
    var name: String
    var barcodeValue: String
    var barcodeTypeRaw: String
    var colorName: String
    var notes: String
    var createdAt: Date
    var isFavorite: Bool
    var expiryDate: Date?

    init(
        name: String,
        barcodeValue: String,
        barcodeType: BarcodeType,
        colorName: String = "blue",
        notes: String = "",
        isFavorite: Bool = false,
        expiryDate: Date? = nil
    ) {
        self.id = UUID()
        self.name = name
        self.barcodeValue = barcodeValue
        self.barcodeTypeRaw = barcodeType.rawValue
        self.colorName = colorName
        self.notes = notes
        self.createdAt = Date()
        self.isFavorite = isFavorite
        self.expiryDate = expiryDate
    }

    var barcodeType: BarcodeType {
        get { BarcodeType(rawValue: barcodeTypeRaw) ?? .code128 }
        set { barcodeTypeRaw = newValue.rawValue }
    }

    /// A card is temporary if it has an expiry date.
    var isTemporary: Bool {
        expiryDate != nil
    }

    /// Whether the temporary card has expired.
    var isExpired: Bool {
        guard let expiryDate else { return false }
        return Date() > expiryDate
    }

    /// Category for grouping in the list.
    var category: CardCategory {
        if isFavorite { return .favorites }
        if isTemporary { return .temporary }
        return .saved
    }
}

enum CardCategory: String, CaseIterable {
    case favorites = "Pinned Cards"
    case saved = "Saved Cards"
    case temporary = "Temporary Cards"

    var displayName: String { rawValue }
    var icon: String {
        switch self {
        case .favorites: "pin.fill"
        case .saved: "creditcard.fill"
        case .temporary: "clock.fill"
        }
    }
}

