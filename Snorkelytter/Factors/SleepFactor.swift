import Foundation

/// Something done before bed that may affect snoring (late meal, alcohol, ...).
/// Stored on the night as a comma-separated list of ids, so new factors can be
/// added here without changing the database.
struct SleepFactor: Hashable, Identifiable {
    let id: String
    let name: String
    let symbol: String

    static let lateMeal = SleepFactor(id: "late_meal", name: "Spist sent", symbol: "fork.knife")
    static let alcohol = SleepFactor(id: "alcohol", name: "Alkohol", symbol: "wineglass.fill")
    static let exercise = SleepFactor(id: "exercise", name: "Trent", symbol: "figure.run")
    static let caffeine = SleepFactor(id: "caffeine", name: "Koffein", symbol: "cup.and.saucer.fill")
    static let stress = SleepFactor(id: "stress", name: "Stresset", symbol: "bolt.heart.fill")
    static let congestion = SleepFactor(id: "congestion", name: "Tett nese", symbol: "allergens")

    static let all: [SleepFactor] = [.lateMeal, .alcohol, .exercise, .caffeine, .stress, .congestion]

    static func named(_ id: String) -> SleepFactor {
        all.first { $0.id == id } ?? SleepFactor(id: id, name: id, symbol: "tag")
    }

    // MARK: Storage as a single string

    static func decode(_ raw: String) -> Set<String> {
        Set(raw.split(separator: ",").map(String.init).filter { !$0.isEmpty })
    }

    static func encode(_ ids: Set<String>) -> String {
        ids.sorted().joined(separator: ",")
    }
}
