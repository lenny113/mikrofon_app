import Foundation

/// The user's answer to "Is this <sound>?". Stored as a string so it survives
/// app updates, and exported together with the audio for training a model later.
enum ReviewLabel: String, Codable, CaseIterable, Identifiable {
    case unreviewed
    case snoring        // "Ja": it is the detected sound
    case notSnoring     // "Nei": something else
    case someoneElse    // "Noen andre": the sound, but from another person

    var id: String { rawValue }

    /// The answers shown as buttons.
    static let choices: [ReviewLabel] = [.snoring, .notSnoring, .someoneElse]

    var title: String {
        switch self {
        case .unreviewed: "Ikke vurdert"
        case .snoring: "Ja"
        case .notSnoring: "Nei"
        case .someoneElse: "Noen andre"
        }
    }

    var symbol: String {
        switch self {
        case .unreviewed: "questionmark.circle"
        case .snoring: "checkmark.circle.fill"
        case .notSnoring: "xmark.circle.fill"
        case .someoneElse: "person.2.fill"
        }
    }

    /// Class name used in exported training data, e.g. "snoring", "not_snoring",
    /// "snoring_other_person". `nil` for clips that have not been answered.
    func trainingLabel(for sound: String) -> String? {
        switch self {
        case .unreviewed: nil
        case .snoring: sound
        case .notSnoring: "not_\(sound)"
        case .someoneElse: "\(sound)_other_person"
        }
    }
}
