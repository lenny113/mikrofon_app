import XCTest
@testable import Snorkelytter

final class ClassifierHealthTests: XCTestCase {
    func testTrustsClassifierWhileResultsArrive() {
        var health = ClassifierHealth()
        XCTAssertFalse(health.useLoudness(streamTime: 1), "give it a moment to start")
        health.resultArrived(at: 1)
        XCTAssertFalse(health.useLoudness(streamTime: 3))
    }

    func testFallsBackWhenResultsStop() {
        var health = ClassifierHealth()
        health.resultArrived(at: 10)
        XCTAssertTrue(health.useLoudness(streamTime: 15))
        health.resultArrived(at: 16) // screen unlocked again
        XCTAssertFalse(health.useLoudness(streamTime: 17))
    }

    func testFallsBackIfClassifierNeverWorks() {
        XCTAssertTrue(ClassifierHealth().useLoudness(streamTime: 5))
    }
}

final class CategoryScoringTests: XCTestCase {
    func testPicksHighest() {
        let best = CategoryScoring.best(["snoring": 0.7, "talking": 0.2, "cough": 0.1])
        XCTAssertEqual(best.sound, "snoring")
        XCTAssertEqual(best.confidence, 0.7)
    }

    func testNothingFitsBecomesNoise() {
        XCTAssertEqual(CategoryScoring.best(["snoring": 0.05, "talking": 0.1]).sound, "noise")
        XCTAssertEqual(CategoryScoring.best([:]).sound, "noise")
    }

    func testTieIsStable() {
        XCTAssertEqual(CategoryScoring.best(["talking": 0.5, "cough": 0.5]).sound, "cough")
    }
}
