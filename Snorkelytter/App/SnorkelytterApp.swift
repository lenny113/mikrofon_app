import SwiftUI
import SwiftData

@main
struct SnorkelytterApp: App {
    @State private var sleep = SleepController.shared
    @State private var player = ClipPlayer()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(sleep)
                .environment(player)
                .task { sleep.closeOrphanedSessions() }
        }
        .modelContainer(Persistence.container)
    }
}
