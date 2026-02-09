import SwiftUI
import SwiftData

struct ContentView: View {
    var body: some View {
        CardListView()
    }
}

#Preview {
    ContentView()
        .modelContainer(for: BarcodeCard.self, inMemory: true)
}
