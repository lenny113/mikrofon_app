import Foundation

/// How much of a night the app was actually listening. Pure logic, unit tested.
enum ListeningCoverage {
    /// If the app was closed during the night, we don't know when the night ended.
    /// We use the time the app was opened again, but never more than this after bedtime.
    static let maxNightLength: TimeInterval = 14 * 60 * 60

    /// Below this, the night is shown with a warning.
    static let warningThreshold = 0.9

    /// Share of the night (0–1) that was covered. `nil` when unknown (old nights).
    static func fraction(listened: TimeInterval?, from start: Date, to end: Date) -> Double? {
        guard let listened else { return nil }
        let night = end.timeIntervalSince(start)
        guard night > 0 else { return listened > 0 ? 1 : 0 }
        return min(max(listened / night, 0), 1)
    }

    /// End time for a night where the app was closed before "Stopp" was pressed.
    static func endOfAbandonedNight(start: Date, now: Date) -> Date {
        min(now, start.addingTimeInterval(maxNightLength))
    }

    /// Adds the time since `since` to `total`, ignoring clock jumps backwards.
    static func adding(since: Date, to total: TimeInterval, now: Date) -> TimeInterval {
        total + max(0, now.timeIntervalSince(since))
    }
}
