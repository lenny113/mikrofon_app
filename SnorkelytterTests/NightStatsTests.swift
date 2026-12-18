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

    private func night(_ minutes: Double, _ factors: Set<String>, answered: Bool = true) -> NightSummary {
        NightSummary(date: .now, snoreMinutes: minutes, factors: factors, factorsAnswered: answered)
    }

    func testFactorEffects() {
        let effects = NightStats.factorEffects([
            night(30, ["alcohol"]),
            night(40, ["alcohol", "late_meal"]),
            night(10, []),
            night(20, ["late_meal"]),
        ])
        XCTAssertEqual(effects.map(\.factorID), ["alcohol", "late_meal"])
        XCTAssertEqual(effects[0], FactorEffect(factorID: "alcohol", withAverage: 35, withoutAverage: 15, withCount: 2, withoutCount: 2))
    }

    func testSkippedNightsAreIgnored() {
        let effects = NightStats.factorEffects([
            night(30, ["alcohol"]),
            night(999, [], answered: false),
            night(10, []),
        ])
        XCTAssertEqual(effects.first?.withoutAverage, 10)
        XCTAssertEqual(effects.first?.withoutCount, 1)
    }

    func testFactorNeedsNightsWithAndWithout() {
        XCTAssertTrue(NightStats.factorEffects([night(30, ["alcohol"]), night(20, ["alcohol"])]).isEmpty)
        XCTAssertTrue(NightStats.factorEffects([]).isEmpty)
    }

    private func rested(_ minutes: Double, _ score: Int?) -> NightSummary {
        NightSummary(date: .now, snoreMinutes: minutes, rested: score)
    }

    func testAverageRested() {
        XCTAssertNil(NightStats.averageRested([rested(10, nil)]))
        XCTAssertEqual(NightStats.averageRested([rested(10, 2), rested(10, 4), rested(5, nil)]), 3)
    }

    func testRestedBySnoring() {
        let result = NightStats.restedBySnoring([
            rested(5, 5), rested(50, 2), rested(10, 4), rested(60, 1), rested(30, nil),
        ])
        XCTAssertEqual(result, RestedBySnoring(lessSnoring: 4.5, moreSnoring: 1.5, nights: 4))
    }

    func testRestedBySnoringNeedsEnoughNights() {
        XCTAssertNil(NightStats.restedBySnoring([rested(5, 5), rested(50, 2), rested(10, 4)]))
    }
}
