import SwiftUI

@main
struct GenbaCalcProApp: App {
    let persistenceController = PersistenceController.shared

    @AppStorage("hapticFeedbackEnabled") private var hapticFeedbackEnabled = true

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
                .environment(\.hapticFeedbackEnabled, hapticFeedbackEnabled)
        }
    }
}
