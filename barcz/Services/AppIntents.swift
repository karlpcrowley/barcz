import AppIntents
import SwiftData

struct AddBarcodeIntent: AppIntent {
    static var title: LocalizedStringResource = "Add Barcode"
    static var description: LocalizedStringResource = "Add a new barcode card to barcz"
    static var openAppWhenRun = true

    func perform() async throws -> some IntentResult {
        return .result()
    }
}

struct ViewFavoritesIntent: AppIntent {
    static var title: LocalizedStringResource = "View Favorites"
    static var description: LocalizedStringResource = "Show your favorite cards"
    static var openAppWhenRun = true

    func perform() async throws -> some IntentResult {
        return .result()
    }
}

struct SearchCardIntent: AppIntent {
    static var title: LocalizedStringResource = "Search Card"
    static var description: LocalizedStringResource = "Find a card by name or barcode"
    static var openAppWhenRun = true

    @Parameter(title: "Search Query")
    var query: String

    func perform() async throws -> some IntentResult {
        return .result()
    }
}
