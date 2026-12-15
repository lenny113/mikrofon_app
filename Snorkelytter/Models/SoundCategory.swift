import Foundation

/// A kind of sound the app can tell apart. Events and exports store the id as a
/// string, so new categories can be added here without changing the database.
struct SoundCategory: Hashable, Identifiable {
    /// Stable id, also used as the class name in exported training data.
    let id: String
    let name: String
    let question: String
    let symbol: String
    /// Class names in Apple's built-in classifier that map to this category.
    /// Empty means it can only be chosen by hand when reviewing (e.g. noise).
    let appleIdentifiers: [String]

    var isDetectable: Bool { !appleIdentifiers.isEmpty }

    static let snoring = SoundCategory(
        id: "snoring", name: "Snorking", question: "Er dette snorking?",
        symbol: "zzz", appleIdentifiers: ["snoring"]
    )
    static let talking = SoundCategory(
        id: "talking", name: "Prating", question: "Er dette prating i søvne?",
        symbol: "bubble.left.fill", appleIdentifiers: ["speech", "whispering"]
    )
    static let cough = SoundCategory(
        id: "cough", name: "Hoste", question: "Er dette hoste?",
        symbol: "lungs.fill", appleIdentifiers: ["cough"]
    )
    static let noise = SoundCategory(
        id: "noise", name: "Støy / annet", question: "Er dette støy?",
        symbol: "waveform.path", appleIdentifiers: []
    )

    static let all: [SoundCategory] = [.snoring, .talking, .cough, .noise]
    static var detectable: [SoundCategory] { all.filter(\.isDetectable) }

    static func named(_ id: String) -> SoundCategory {
        all.first { $0.id == id }
            ?? SoundCategory(id: id, name: id, question: "Er dette \(id)?", symbol: "questionmark", appleIdentifiers: [])
    }

    // MARK: Which categories to listen for (Innstillinger)

    static let enabledKey = "enabledSoundCategories"
    static let defaultEnabledIDs: Set<String> = [snoring.id, talking.id, cough.id]

    static func enabledIDs(in defaults: UserDefaults = .standard) -> Set<String> {
        guard let stored = defaults.string(forKey: enabledKey) else { return defaultEnabledIDs }
        return Set(stored.split(separator: ",").map(String.init))
    }

    static func setEnabledIDs(_ ids: Set<String>, in defaults: UserDefaults = .standard) {
        defaults.set(ids.sorted().joined(separator: ","), forKey: enabledKey)
    }

    /// Detectable categories that are switched on. Falls back to snoring so the
    /// app never listens for nothing.
    static func enabled(in defaults: UserDefaults = .standard) -> [SoundCategory] {
        let ids = enabledIDs(in: defaults)
        let result = detectable.filter { ids.contains($0.id) }
        return result.isEmpty ? [.snoring] : result
    }
}
