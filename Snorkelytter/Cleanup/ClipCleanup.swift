import Foundation
import SwiftData

/// Deletes the audio of clips answered "Nei" (after the grace period).
/// The event itself is kept, so statistics and exported answers stay correct.
enum ClipCleanup {
    static let enabledKey = "autoDeleteRejectedClips"

    static var isEnabled: Bool {
        UserDefaults.standard.object(forKey: enabledKey) as? Bool ?? true
    }

    @MainActor
    static func run(in context: ModelContext, now: Date = .now) {
        guard isEnabled else { return }
        let rejected = ReviewLabel.notSnoring.rawValue
        let descriptor = FetchDescriptor<SnoreEvent>(
            predicate: #Predicate { $0.labelRaw == rejected && $0.audioDeletedAt == nil }
        )
        guard let events = try? context.fetch(descriptor) else { return }

        var changed = false
        for event in events where ClipCleanupPolicy.shouldDeleteAudio(
            label: event.label,
            correctedSound: event.correctedSound,
            reviewedAt: event.reviewedAt,
            audioAlreadyDeleted: !event.hasAudio,
            now: now
        ) {
            ClipStore.delete(event.fileName)
            event.audioDeletedAt = now
            changed = true
        }
        if changed { try? context.save() }
    }
}
