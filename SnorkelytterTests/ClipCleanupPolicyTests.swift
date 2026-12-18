import XCTest
@testable import Snorkelytter

final class ClipCleanupPolicyTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_000_000)
    private let dayAgo = Date(timeIntervalSince1970: 1_000_000 - 24 * 60 * 60)

    func testDeletesRejectedClipAfterGracePeriod() {
        XCTAssertTrue(ClipCleanupPolicy.shouldDeleteAudio(label: .notSnoring, reviewedAt: dayAgo, audioAlreadyDeleted: false, now: now))
    }

    func testKeepsRejectedClipDuringGracePeriodSoItCanBeUndone() {
        let hourAgo = now.addingTimeInterval(-3600)
        XCTAssertFalse(ClipCleanupPolicy.shouldDeleteAudio(label: .notSnoring, reviewedAt: hourAgo, audioAlreadyDeleted: false, now: now))
    }

    func testKeepsOtherAnswers() {
        for label in [ReviewLabel.unreviewed, .snoring, .someoneElse] {
            XCTAssertFalse(ClipCleanupPolicy.shouldDeleteAudio(label: label, reviewedAt: dayAgo, audioAlreadyDeleted: false, now: now))
        }
    }

    func testSkipsAlreadyDeletedOrMissingDate() {
        XCTAssertFalse(ClipCleanupPolicy.shouldDeleteAudio(label: .notSnoring, reviewedAt: dayAgo, audioAlreadyDeleted: true, now: now))
        XCTAssertFalse(ClipCleanupPolicy.shouldDeleteAudio(label: .notSnoring, reviewedAt: nil, audioAlreadyDeleted: false, now: now))
    }

    func testKeepsRejectedClipThatWasCorrectedToAnotherSound() {
        XCTAssertFalse(ClipCleanupPolicy.shouldDeleteAudio(label: .notSnoring, correctedSound: "talking", reviewedAt: dayAgo, audioAlreadyDeleted: false, now: now))
        XCTAssertTrue(ClipCleanupPolicy.shouldDeleteAudio(label: .notSnoring, correctedSound: "noise", reviewedAt: dayAgo, audioAlreadyDeleted: false, now: now))
    }
}
