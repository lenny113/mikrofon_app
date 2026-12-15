import XCTest
@testable import Snorkelytter

final class SnoreSegmenterTests: XCTestCase {
    private let config = SnoreSegmenter.Config(threshold: 0.5, preRollSeconds: 5, tailSeconds: 8, maxClipSeconds: 60)

    func testQuietNightNeverStartsAClip() {
        var segmenter = SnoreSegmenter(config: config)
        for second in 0..<100 {
            XCTAssertEqual(segmenter.process(time: Double(second), confidence: 0.1), .none)
        }
        XCTAssertFalse(segmenter.isActive)
    }

    func testSnoreStartsClip() {
        var segmenter = SnoreSegmenter(config: config)
        XCTAssertEqual(segmenter.process(time: 1, confidence: 0.2), .none)
        XCTAssertEqual(segmenter.process(time: 2, confidence: 0.7), .startClip)
        XCTAssertTrue(segmenter.isActive)
    }

    func testConfidenceExactlyAtThresholdCounts() {
        var segmenter = SnoreSegmenter(config: config)
        XCTAssertEqual(segmenter.process(time: 0, confidence: 0.5), .startClip)
    }

    func testClipStopsAfterTailOfSilenceWithPeakConfidence() {
        var segmenter = SnoreSegmenter(config: config)
        XCTAssertEqual(segmenter.process(time: 0, confidence: 0.6), .startClip)
        XCTAssertEqual(segmenter.process(time: 2, confidence: 0.9), .none)
        // Quiet, but not yet longer than the 8 second tail after the last snore (t=2).
        XCTAssertEqual(segmenter.process(time: 10, confidence: 0.1), .none)
        XCTAssertEqual(segmenter.process(time: 10.5, confidence: 0.1), .stopClip(peakConfidence: 0.9, sound: "snoring"))
        XCTAssertFalse(segmenter.isActive)
    }

    func testOngoingSnoringKeepsClipOpen() {
        var segmenter = SnoreSegmenter(config: config)
        XCTAssertEqual(segmenter.process(time: 0, confidence: 0.6), .startClip)
        for second in stride(from: 5.0, through: 50, by: 5) {
            XCTAssertEqual(segmenter.process(time: second, confidence: 0.6), .none)
        }
        XCTAssertTrue(segmenter.isActive)
    }

    func testLongSnoringIsSplitAtMaxClipLength() {
        var segmenter = SnoreSegmenter(config: config)
        XCTAssertEqual(segmenter.process(time: 0, confidence: 0.6), .startClip)
        XCTAssertEqual(segmenter.process(time: 60, confidence: 0.6), .none)
        XCTAssertEqual(segmenter.process(time: 61, confidence: 0.6), .stopClip(peakConfidence: 0.6, sound: "snoring"))
        // The next snore starts a new clip.
        XCTAssertEqual(segmenter.process(time: 62, confidence: 0.6), .startClip)
    }

    func testFlushStopsActiveClip() {
        var segmenter = SnoreSegmenter(config: config)
        XCTAssertEqual(segmenter.flush(), .none)
        XCTAssertEqual(segmenter.process(time: 0, confidence: 0.8), .startClip)
        XCTAssertEqual(segmenter.flush(), .stopClip(peakConfidence: 0.8, sound: "snoring"))
        XCTAssertEqual(segmenter.flush(), .none)
    }

    func testClipReportsTheSoundWithHighestConfidence() {
        var segmenter = SnoreSegmenter(config: config)
        XCTAssertEqual(segmenter.process(time: 0, confidence: 0.6, sound: "talking"), .startClip)
        XCTAssertEqual(segmenter.process(time: 1, confidence: 0.9, sound: "snoring"), .none)
        XCTAssertEqual(segmenter.process(time: 2, confidence: 0.7, sound: "cough"), .none)
        // A quiet window with another best guess does not change the clip's sound.
        XCTAssertEqual(segmenter.process(time: 5, confidence: 0.1, sound: "talking"), .none)
        XCTAssertEqual(segmenter.flush(), .stopClip(peakConfidence: 0.9, sound: "snoring"))
    }
}
