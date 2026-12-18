import XCTest
@testable import Snorkelytter

final class SleepStageSummaryTests: XCTestCase {
    private let t0 = Date(timeIntervalSince1970: 0)
    private func at(_ minutes: Double) -> Date { t0.addingTimeInterval(minutes * 60) }

    private func seg(_ stage: SleepSegment.Stage, _ from: Double, _ to: Double, _ source: String = "Connect") -> SleepSegment {
        SleepSegment(stage: stage, start: at(from), end: at(to), source: source)
    }

    func testAddsUpStages() throws {
        let summary = try XCTUnwrap(SleepStageSummary.summarize([
            seg(.inBed, 0, 500),
            seg(.core, 10, 100),
            seg(.deep, 100, 160),
            seg(.awake, 160, 170),
            seg(.rem, 170, 230),
        ], from: at(0), to: at(600)))
        XCTAssertEqual(summary.asleep, 210)
        XCTAssertEqual(summary.core, 90)
        XCTAssertEqual(summary.deep, 60)
        XCTAssertEqual(summary.rem, 60)
        XCTAssertEqual(summary.awake, 10)
        XCTAssertEqual(summary.source, "Connect")
    }

    func testClipsToWindow() throws {
        let summary = try XCTUnwrap(SleepStageSummary.summarize(
            [seg(.asleepUnspecified, 0, 100)], from: at(50), to: at(80)))
        XCTAssertEqual(summary.asleep, 30)
    }

    func testPicksOneSourceSoNightIsNotCountedTwice() throws {
        let summary = try XCTUnwrap(SleepStageSummary.summarize([
            seg(.core, 0, 400, "Connect"),
            seg(.asleepUnspecified, 30, 330, "iPhone"),
        ], from: at(0), to: at(600)))
        XCTAssertEqual(summary.asleep, 400)
        XCTAssertEqual(summary.source, "Connect")
    }

    func testNoSleepGivesNil() {
        XCTAssertNil(SleepStageSummary.summarize([], from: at(0), to: at(60)))
        XCTAssertNil(SleepStageSummary.summarize([seg(.inBed, 0, 60), seg(.awake, 0, 10)], from: at(0), to: at(60)))
        XCTAssertNil(SleepStageSummary.summarize([seg(.core, 100, 200)], from: at(0), to: at(60)))
    }
}
