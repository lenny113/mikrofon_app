import Foundation
import SwiftData

/// One night (from "Start søvn" until it is stopped).
@Model
final class SleepSession {
    var startedAt: Date
    var endedAt: Date?

    /// Seconds the microphone was actually listening. `nil` for nights recorded
    /// before this was tracked.
    var listenedSeconds: Double?
    /// Last time we know the app was listening (updated every minute).
    var lastHeartbeat: Date?
    /// True when the app was closed (or crashed) before "Stopp" was pressed.
    var endedUnexpectedly: Bool = false

    /// Ids of `SleepFactor`s chosen before bed.
    var factorsRaw: String = ""
    /// False when the evening questions were skipped (so "none chosen" means unknown).
    var factorsAnswered: Bool = false

    /// "Hvor uthvilt er du?" 1–5, answered in the morning.
    var restedScore: Int?
    /// True once the morning question was answered or skipped.
    var restedAnswered: Bool = false

    /// Sleep from Apple Health (e.g. synced from a Garmin watch), in minutes.
    /// `nil` until fetched, or when Health has no data for the night.
    var healthAsleepMinutes: Double?
    var healthDeepMinutes: Double?
    var healthREMMinutes: Double?
    var healthCoreMinutes: Double?
    var healthAwakeMinutes: Double?
    /// Name of the app that wrote the sleep data (e.g. "Connect").
    var healthSource: String?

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

    var factorIDs: Set<String> {
        get { SleepFactor.decode(factorsRaw) }
        set { factorsRaw = SleepFactor.encode(newValue) }
    }

    var factors: [SleepFactor] {
        SleepFactor.all.filter { factorIDs.contains($0.id) }
    }

    /// Share of the night the app was listening (0–1), or `nil` if unknown.
    var coverage: Double? {
        ListeningCoverage.fraction(listened: listenedSeconds, from: startedAt, to: endedAt ?? .now)
    }
}
