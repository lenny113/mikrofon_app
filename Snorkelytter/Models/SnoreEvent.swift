import Foundation
import SwiftData

/// Et kort lydklipp rundt en snorkeperiode.
@Model
final class SnoreEvent {
    var startedAt: Date
    var duration: TimeInterval
    /// Høyeste sikkerhet (0–1) fra klassifiseringen i klippet.
    var peakConfidence: Double
    /// Filnavn i `ClipStore.directory`.
    var fileName: String
    var labelRaw: String = ReviewLabel.unreviewed.rawValue
    /// Which sound the detector was listening for (see `SoundCategory`).
    /// Always "snoring" today; lets us add more sound types later.
    var detectedSound: String = SoundCategory.snoring.id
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
            reviewedAt = newValue == .unreviewed ? nil : .now
        }
    }

    var hasAudio: Bool { audioDeletedAt == nil }

    var category: SoundCategory { SoundCategory.named(detectedSound) }

    var fileURL: URL { ClipStore.url(for: fileName) }
}
