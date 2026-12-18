import SwiftUI
import SwiftData

@main
struct SnorkelytterApp: App {
    @State private var sleep = SleepController.shared
    @State private var player = ClipPlayer()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(sleep)
                .environment(player)
                .task { sleep.closeOrphanedSessions() }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                ClipCleanup.run(in: Persistence.container.mainContext)
            }
        }
        .modelContainer(Persistence.container)
    }
}
