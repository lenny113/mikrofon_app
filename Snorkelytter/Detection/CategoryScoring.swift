import Foundation

/// Picks the sound category for a clip from the classifier's scores. Pure logic.
enum CategoryScoring {
    /// Below this, none of the known sounds fit, and the clip is called noise.
    static let minimumConfidence = 0.15

    static func best(_ scores: [String: Double]) -> (sound: String, confidence: Double) {
        let top = scores.max { a, b in a.value < b.value || (a.value == b.value && a.key > b.key) }
        guard let top, top.value >= minimumConfidence else {
            return (SoundCategory.noise.id, top?.value ?? 0)
        }
        return (top.key, top.value)
    }
}
