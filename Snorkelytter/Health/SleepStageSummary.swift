import Foundation

/// One sleep segment from Apple Health, as plain values (no HealthKit types),
/// so the math can be unit tested.
struct SleepSegment: Equatable {
    enum Stage: Equatable {
        case inBed, awake, asleepUnspecified, core, deep, rem
    }

    let stage: Stage
    let start: Date
    let end: Date
    /// App that wrote it, e.g. Garmin Connect or the iPhone itself.
    let source: String
}

/// Minutes per sleep stage for one night.
struct SleepStageSummary: Equatable {
    var asleep: Double = 0
    var deep: Double = 0
    var rem: Double = 0
    var core: Double = 0
    var awake: Double = 0
    var source: String?

    /// Adds up the segments inside the window. When several apps wrote sleep for the
    /// same night (e.g. Garmin and the iPhone), only the one with most sleep is used,
    /// so the night isn't counted twice. Returns nil when there is no sleep.
    static func summarize(_ segments: [SleepSegment], from windowStart: Date, to windowEnd: Date) -> SleepStageSummary? {
        let inside = segments.compactMap { segment -> SleepSegment? in
            let start = max(segment.start, windowStart)
            let end = min(segment.end, windowEnd)
            guard end > start else { return nil }
            return SleepSegment(stage: segment.stage, start: start, end: end, source: segment.source)
        }

        let bySource = Dictionary(grouping: inside, by: \.source)
        let summaries = bySource.map { source, segments in summary(of: segments, source: source) }
        let best = summaries.max { a, b in a.asleep < b.asleep || (a.asleep == b.asleep && (a.source ?? "") > (b.source ?? "")) }
        guard let best, best.asleep > 0 else { return nil }
        return best
    }

    private static func summary(of segments: [SleepSegment], source: String) -> SleepStageSummary {
        var result = SleepStageSummary(source: source)
        for segment in segments {
            let minutes = segment.end.timeIntervalSince(segment.start) / 60
            switch segment.stage {
            case .inBed: break
            case .awake: result.awake += minutes
            case .asleepUnspecified: result.asleep += minutes
            case .core: result.core += minutes; result.asleep += minutes
            case .deep: result.deep += minutes; result.asleep += minutes
            case .rem: result.rem += minutes; result.asleep += minutes
            }
        }
        return result
    }
}
