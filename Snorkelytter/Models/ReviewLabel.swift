import Foundation

/// The user's answer to "Is this <sound>?". Stored as a string so it survives
/// app updates, and exported together with the audio for training a model later.
///
/// Raw values are kept from the first version (when only snoring existed), so
/// `snoring` means "yes, it is the detected sound" and `notSnoring` means "no".
enum ReviewLabel: String, Codable, CaseIterable, Identifiable {
    case unreviewed
    case snoring        // "Ja": it is the detected sound
    case notSnoring     // "Nei": something else (see `SnoreEvent.correctedSound`)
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

    /// Which sound it really was, from the user's point of view.
    /// `nil` when unknown (not answered, or "no" without saying what it was)
    /// and for "someone else" (it was not the user).
    func actualSound(detected: String, corrected: String?) -> String? {
        switch self {
        case .unreviewed, .snoring: detected
        case .notSnoring: corrected
        case .someoneElse: nil
        }
    }

    /// Class name used in exported training data, e.g. "snoring", "talking",
    /// "not_snoring", "snoring_other_person". `nil` for clips without an answer.
    func trainingLabel(for sound: String, corrected: String? = nil) -> String? {
        switch self {
        case .unreviewed: nil
        case .snoring: sound
        case .notSnoring: corrected ?? "not_\(sound)"
        case .someoneElse: "\(sound)_other_person"
        }
    }
}
