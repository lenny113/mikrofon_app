import Foundation
import SwiftData

/// A short audio clip around a detected sound (snoring, talking, ...).
/// The type keeps its original name so existing nights in the database still load.
@Model
final class SnoreEvent {
    var startedAt: Date
    var duration: TimeInterval
    /// Høyeste sikkerhet (0–1) fra klassifiseringen i klippet.
    var peakConfidence: Double
    /// Filnavn i `ClipStore.directory`.
    var fileName: String
    var labelRaw: String = ReviewLabel.unreviewed.rawValue
    /// Which sound the detector heard most in the clip (a `SoundCategory` id).
    var detectedSound: String = SoundCategory.snoring.id
    /// What it really was, when the user answered "Nei" and picked another sound.
    var correctedSound: String?
    /// When the user last answered. Used to delete "no" clips after a grace period.
    var reviewedAt: Date?
    /// Set when the audio file has been deleted (the answer is kept for statistics).
    var audioDeletedAt: Date?
    var session: SleepSession?

    init(startedAt: Date, duration: TimeInterval, peakConfidence: Double, fileName: String) {
        self.startedAt = startedAt
        self.duration = duration
        self.peakConfidence = peakConfidence
        self.fileName = fileName
    }

    var label: ReviewLabel {
        get { ReviewLabel(rawValue: labelRaw) ?? .unreviewed }
        set {
            labelRaw = newValue.rawValue
            if newValue != .notSnoring { correctedSound = nil }
            reviewedAt = newValue == .unreviewed ? nil : .now
        }
    }

    var hasAudio: Bool { audioDeletedAt == nil }

    var category: SoundCategory { SoundCategory.named(detectedSound) }

    /// The user's view of what this sound was (see `ReviewLabel.actualSound`).
    var actualSound: String? { label.actualSound(detected: detectedSound, corrected: correctedSound) }

    var fileURL: URL { ClipStore.url(for: fileName) }
}
