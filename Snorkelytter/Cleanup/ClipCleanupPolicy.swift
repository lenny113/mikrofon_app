import Foundation

/// Decides when a clip's audio can be deleted. Pure logic, unit tested.
enum ClipCleanupPolicy {
    /// "No" clips are kept for a day, so a wrong answer can still be undone.
    static let gracePeriod: TimeInterval = 24 * 60 * 60

    static func shouldDeleteAudio(
        label: ReviewLabel,
        reviewedAt: Date?,
        audioAlreadyDeleted: Bool,
        now: Date
    ) -> Bool {
        guard !audioAlreadyDeleted, label == .notSnoring, let reviewedAt else { return false }
        return now.timeIntervalSince(reviewedAt) >= gracePeriod
    }
}
