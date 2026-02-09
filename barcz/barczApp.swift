import SwiftUI
import SwiftData

@main
struct barczApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            BarcodeCard.self,
        ])
        
        // CloudKit-enabled configuration
        let modelConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            cloudKitDatabase: .automatic
        )

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(sharedModelContainer)
    }
}
