import AppIntents

/// «Start søvn» kan kjøres fra Snarveier-appen, f.eks. i en automasjon
/// («Når Søvn-fokus slås på» eller «Når laderen kobles til»).
struct StartSleepIntent: AppIntent {
    static var title: LocalizedStringResource = "Start søvn"
    static var description = IntentDescription("Begynner å lytte etter snorking og andre lyder.")
    /// iOS krever at appen er i forgrunnen når mikrofonen slås på.
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        try await SleepController.shared.start()
        return .result(dialog: "Lytter. God natt!")
    }
}

struct StopSleepIntent: AppIntent {
    static var title: LocalizedStringResource = "Stopp søvn"
    static var description = IntentDescription("Slutter å lytte og lagrer natten.")

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let clips = SleepController.shared.clipsTonight
        SleepController.shared.stop()
        return .result(dialog: "God morgen! \(clips) klipp å se gjennom.")
    }
}

struct SnorkeShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StartSleepIntent(),
            phrases: [
                "Start søvn i \(.applicationName)",
                "Start \(.applicationName)",
            ],
            shortTitle: "Start søvn",
            systemImageName: "moon.zzz.fill"
        )
        AppShortcut(
            intent: StopSleepIntent(),
            phrases: [
                "Stopp søvn i \(.applicationName)",
                "Stopp \(.applicationName)",
            ],
            shortTitle: "Stopp søvn",
            systemImageName: "sun.max.fill"
        )
    }
}
