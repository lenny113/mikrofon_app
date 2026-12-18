import Foundation

/// Snoring per night, as plain values so the math can be unit tested.
struct NightSummary: Equatable, Identifiable {
    let date: Date
    let snoreMinutes: Double
    /// Evening factor ids. Only meaningful when `factorsAnswered` is true.
    var factors: Set<String> = []
    var factorsAnswered = false
    /// "Hvor uthvilt" 1–5, if answered.
    var rested: Int? = nil

    var id: Date { date }
}

/// How rested you felt on the nights with least and most snoring.
struct RestedBySnoring: Equatable {
    let lessSnoring: Double
    let moreSnoring: Double
    let nights: Int
}

/// Average snoring on nights with and without one evening factor.
struct FactorEffect: Equatable, Identifiable {
    let factorID: String
    let withAverage: Double
    let withoutAverage: Double
    let withCount: Int
    let withoutCount: Int

    var id: String { factorID }
}

enum SnoreTrend: Equatable {
    case notEnoughData
    case unchanged
    case better(percent: Int)
    case worse(percent: Int)

    var text: String {
        switch self {
        case .notEnoughData: "Trenger minst 4 netter for å vise utvikling."
        case .unchanged: "Omtrent som før."
        case .better(let percent): "\(percent) % mindre snorking enn før."
        case .worse(let percent): "\(percent) % mer snorking enn før."
        }
    }
}

enum NightStats {
    /// Minimum nights before a trend is shown.
    static let minimumNights = 4
    /// Changes smaller than this (10 %) count as unchanged.
    static let unchangedThreshold = 0.1

    /// Compares the average of the most recent nights (up to `window`) with
    /// the same number of nights just before them.
    static func trend(_ nights: [NightSummary], window: Int = 7) -> SnoreTrend {
        guard nights.count >= minimumNights else { return .notEnoughData }
        let sorted = nights.sorted { $0.date < $1.date }
        let count = min(window, sorted.count / 2)
        let recent = average(sorted.suffix(count))
        let earlier = average(sorted.dropLast(count).suffix(count))

        guard earlier > 0 else {
            return recent > 0 ? .worse(percent: 100) : .unchanged
        }
        let change = (recent - earlier) / earlier
        guard abs(change) >= unchangedThreshold else { return .unchanged }
        let percent = Int((abs(change) * 100).rounded())
        return change < 0 ? .better(percent: percent) : .worse(percent: percent)
    }

    static func average<C: Collection>(_ nights: C) -> Double where C.Element == NightSummary {
        guard !nights.isEmpty else { return 0 }
        return nights.reduce(0) { $0 + $1.snoreMinutes } / Double(nights.count)
    }

    /// Compares nights with and without each factor. Only nights where the
    /// evening questions were answered count, and a factor needs at least one
    /// night of each kind.
    static func factorEffects(_ nights: [NightSummary]) -> [FactorEffect] {
        let answered = nights.filter(\.factorsAnswered)
        let ids = Set(answered.flatMap(\.factors))
        return ids.sorted().compactMap { id in
            let with = answered.filter { $0.factors.contains(id) }
            let without = answered.filter { !$0.factors.contains(id) }
            guard !with.isEmpty, !without.isEmpty else { return nil }
            return FactorEffect(
                factorID: id,
                withAverage: average(with),
                withoutAverage: average(without),
                withCount: with.count,
                withoutCount: without.count
            )
        }
    }

    /// Average "rested" score. `nil` without answers.
    static func averageRested(_ nights: [NightSummary]) -> Double? {
        let scores = nights.compactMap(\.rested)
        guard !scores.isEmpty else { return nil }
        return Double(scores.reduce(0, +)) / Double(scores.count)
    }

    /// Splits the answered nights in half by snoring and compares how rested you
    /// felt. Needs at least `minimumNights` answered nights.
    static func restedBySnoring(_ nights: [NightSummary]) -> RestedBySnoring? {
        let answered = nights.filter { $0.rested != nil }.sorted { $0.snoreMinutes < $1.snoreMinutes }
        guard answered.count >= minimumNights else { return nil }
        let half = answered.count / 2
        let less = Array(answered.prefix(half))
        let more = Array(answered.suffix(half))
        guard let lessAverage = averageRested(less), let moreAverage = averageRested(more) else { return nil }
        return RestedBySnoring(lessSnoring: lessAverage, moreSnoring: moreAverage, nights: answered.count)
    }
}
