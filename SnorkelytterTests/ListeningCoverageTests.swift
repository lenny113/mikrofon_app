import XCTest
@testable import Snorkelytter

final class ListeningCoverageTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 0)
    private let hour: TimeInterval = 3600

    func testFullNight() {
        XCTAssertEqual(ListeningCoverage.fraction(listened: 8 * hour, from: start, to: start + 8 * hour), 1)
    }

    func testOnlyLastPartOfNight() {
        let fraction = ListeningCoverage.fraction(listened: 2 * hour, from: start, to: start + 8 * hour)
        XCTAssertEqual(fraction ?? 0, 0.25, accuracy: 0.0001)
    }

    func testUnknownForOldNights() {
        XCTAssertNil(ListeningCoverage.fraction(listened: nil, from: start, to: start + hour))
    }

    func testClampedBetweenZeroAndOne() {
        XCTAssertEqual(ListeningCoverage.fraction(listened: 10 * hour, from: start, to: start + hour), 1)
        XCTAssertEqual(ListeningCoverage.fraction(listened: -5, from: start, to: start + hour), 0)
        XCTAssertEqual(ListeningCoverage.fraction(listened: 0, from: start, to: start), 0)
    }

    func testAbandonedNightEndsWhenAppIsOpenedAgain() {
        let morning = start + 8 * hour
        XCTAssertEqual(ListeningCoverage.endOfAbandonedNight(start: start, now: morning), morning)
    }

    func testAbandonedNightIsCappedAt14Hours() {
        let daysLater = start + 72 * hour
        XCTAssertEqual(ListeningCoverage.endOfAbandonedNight(start: start, now: daysLater), start + 14 * hour)
    }

    func testAddingIgnoresClockGoingBackwards() {
        XCTAssertEqual(ListeningCoverage.adding(since: start, to: 100, now: start + 60), 160)
        XCTAssertEqual(ListeningCoverage.adding(since: start + 60, to: 100, now: start), 100)
    }
}
