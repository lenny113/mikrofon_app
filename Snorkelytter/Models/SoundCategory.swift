import Foundation

/// A kind of sound the app can listen for. Only snoring today, but events and
/// exports store the id as a string, so new categories (talking in sleep,
/// coughing, ...) can be added here without changing the database.
struct SoundCategory: Hashable, Identifiable {
    /// Stable id, also used as the class name in exported training data.
    let id: String
    let name: String
    let question: String

    static let snoring = SoundCategory(id: "snoring", name: "Snorking", question: "Er dette snorking?")

    static let all: [SoundCategory] = [.snoring]

    static func named(_ id: String) -> SoundCategory {
        all.first { $0.id == id } ?? SoundCategory(id: id, name: id, question: "Er dette \(id)?")
    }
}
