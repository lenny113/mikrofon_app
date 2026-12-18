import Foundation
import HealthKit
import SwiftData

/// Reads sleep from Apple Health. Garmin Connect can share sleep duration and
/// stages with Health, so this is how Garmin data gets into the app, locally on
/// the phone. Garmin's own sleep score is not shared with Health.
@MainActor
enum HealthSleepReader {
    static let enabledKey = "healthSleepEnabled"
    /// Look this far before bedtime and after waking, since the watch and the app
    /// rarely agree on exactly when the night started.
    static let margin: TimeInterval = 2 * 60 * 60

    enum ReaderError: LocalizedError {
        case unavailable
        case notAllowed(String)

        var errorDescription: String? {
            switch self {
            case .unavailable:
                "Apple Helse finnes ikke på denne enheten."
            case .notAllowed(let detail):
                "Appen fikk ikke tilgang til Apple Helse. Det skjer ofte når appen er installert med gratis Apple-ID, fordi Helse-tilgangen da ikke blir med. (\(detail))"
            }
        }
    }

    private static let store = HKHealthStore()
    private static var sleepType: HKCategoryType { HKCategoryType(.sleepAnalysis) }

    static var isEnabled: Bool {
        get { UserDefaults.standard.bool(forKey: enabledKey) }
        set { UserDefaults.standard.set(newValue, forKey: enabledKey) }
    }

    /// Asks for read access to sleep. Throws a readable error if HealthKit isn't
    /// allowed for this install (e.g. the entitlement was removed when signing).
    static func connect() async throws {
        guard HKHealthStore.isHealthDataAvailable() else { throw ReaderError.unavailable }
        do {
            try await store.requestAuthorization(toShare: [], read: [sleepType])
        } catch {
            throw ReaderError.notAllowed(error.localizedDescription)
        }
        isEnabled = true
    }

    /// Fetches sleep for finished nights from the last 14 days that don't have it yet.
    static func refreshRecent(in context: ModelContext) async {
        guard isEnabled, HKHealthStore.isHealthDataAvailable() else { return }
        let since = Date.now.addingTimeInterval(-14 * 24 * 60 * 60)
        let descriptor = FetchDescriptor<SleepSession>(
            predicate: #Predicate { $0.endedAt != nil && $0.startedAt > since && $0.healthAsleepMinutes == nil }
        )
        guard let nights = try? context.fetch(descriptor) else { return }
        for night in nights {
            await refresh(night)
        }
        try? context.save()
    }

    static func refresh(_ night: SleepSession) async {
        guard isEnabled, let end = night.endedAt else { return }
        let windowStart = night.startedAt.addingTimeInterval(-margin)
        let windowEnd = end.addingTimeInterval(margin)
        guard let segments = try? await segments(from: windowStart, to: windowEnd),
              let summary = SleepStageSummary.summarize(segments, from: windowStart, to: windowEnd) else { return }
        night.healthAsleepMinutes = summary.asleep
        night.healthDeepMinutes = summary.deep
        night.healthREMMinutes = summary.rem
        night.healthCoreMinutes = summary.core
        night.healthAwakeMinutes = summary.awake
        night.healthSource = summary.source
    }

    private static func segments(from start: Date, to end: Date) async throws -> [SleepSegment] {
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end)
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.categorySample(type: sleepType, predicate: predicate)],
            sortDescriptors: [SortDescriptor(\.startDate)]
        )
        let samples = try await descriptor.result(for: store)
        return samples.compactMap { sample in
            guard let stage = stage(for: sample.value) else { return nil }
            return SleepSegment(
                stage: stage,
                start: sample.startDate,
                end: sample.endDate,
                source: sample.sourceRevision.source.name
            )
        }
    }

    private static func stage(for value: Int) -> SleepSegment.Stage? {
        switch HKCategoryValueSleepAnalysis(rawValue: value) {
        case .inBed: .inBed
        case .awake: .awake
        case .asleepUnspecified: .asleepUnspecified
        case .asleepCore: .core
        case .asleepDeep: .deep
        case .asleepREM: .rem
        default: nil
        }
    }
}
