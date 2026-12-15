import XCTest
@testable import Snorkelytter

final class NightStatsTests: XCTestCase {
    private func nights(_ minutes: [Double]) -> [NightSummary] {
        minutes.enumerated().map { index, value in
            NightSummary(date: Date(timeIntervalSince1970: Double(index) * 86_400), snoreMinutes: value)
        }
    }

    func testTooFewNights() {
        XCTAssertEqual(NightStats.trend(nights([10, 10, 10])), .notEnoughData)
    }

    func testBetter() {
        XCTAssertEqual(NightStats.trend(nights([20, 20, 10, 10])), .better(percent: 50))
    }

    func testWorse() {
        XCTAssertEqual(NightStats.trend(nights([10, 10, 15, 15])), .worse(percent: 50))
    }

    func testSmallChangeIsUnchanged() {
        XCTAssertEqual(NightStats.trend(nights([10, 10, 10.5, 10.5])), .unchanged)
    }

    func testFromZero() {
        XCTAssertEqual(NightStats.trend(nights([0, 0, 0, 0])), .unchanged)
        XCTAssertEqual(NightStats.trend(nights([0, 0, 5, 5])), .worse(percent: 100))
    }

    func testOrderDoesNotMatter() {
        XCTAssertEqual(NightStats.trend(nights([20, 20, 10, 10]).reversed()), .better(percent: 50))
    }

    func testUsesAtMostWindowNights() {
        // 30 nights: only the last 7 vs the 7 before count.
        let minutes = Array(repeating: 100.0, count: 16) + Array(repeating: 20.0, count: 7) + Array(repeating: 10.0, count: 7)
        XCTAssertEqual(NightStats.trend(nights(minutes)), .better(percent: 50))
    }

    func testAverage() {
        XCTAssertEqual(NightStats.average(nights([])), 0)
        XCTAssertEqual(NightStats.average(nights([10, 20])), 15)
    }
}
