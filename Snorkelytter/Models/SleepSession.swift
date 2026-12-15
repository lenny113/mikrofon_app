import Foundation
import SwiftData

/// Én natt (fra du trykker «Start søvn» til du stopper).
@Model
final class SleepSession {
    var startedAt: Date
    var endedAt: Date?

    @Relationship(deleteRule: .cascade, inverse: \SnoreEvent.session)
    var events: [SnoreEvent] = []

    init(startedAt: Date = .now) {
        self.startedAt = startedAt
    }

    var sortedEvents: [SnoreEvent] {
        events.sorted { $0.startedAt < $1.startedAt }
    }

    var duration: TimeInterval {
        (endedAt ?? .now).timeIntervalSince(startedAt)
    }

    var unreviewedCount: Int {
        events.filter { $0.label == .unreviewed }.count
    }

    /// Seconds of the user's own snoring: confirmed or not yet reviewed.
    var likelySnoreSeconds: TimeInterval {
        seconds(of: SoundCategory.snoring.id)
    }

    func seconds(of sound: String) -> TimeInterval {
        events
            .filter { $0.actualSound == sound }
            .reduce(0) { $0 + $1.duration }
    }
}
