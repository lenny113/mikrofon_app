import XCTest
@testable import Snorkelytter

final class LoudnessDetectorTests: XCTestCase {
    func testFirstBufferOnlyLearnsTheRoom() {
        var detector = LoudnessDetector()
        XCTAssertFalse(detector.isLoud(db: -20))
        XCTAssertEqual(detector.noiseFloorDB, -20)
    }

    func testSoundWellAboveQuietRoomIsLoud() {
        var detector = LoudnessDetector()
        for _ in 0..<20 { XCTAssertFalse(detector.isLoud(db: -60)) }
        XCTAssertTrue(detector.isLoud(db: -40))
        XCTAssertFalse(detector.isLoud(db: -55), "only 5 dB above the room")
    }

    func testVeryQuietSoundsNeverCount() {
        var detector = LoudnessDetector()
        for _ in 0..<20 { _ = detector.isLoud(db: -90) }
        XCTAssertFalse(detector.isLoud(db: -60), "above the floor, but below the minimum level")
    }

    func testLongSnoringDoesNotRaiseTheFloor() {
        var detector = LoudnessDetector()
        _ = detector.isLoud(db: -60)
        for _ in 0..<500 { XCTAssertTrue(detector.isLoud(db: -35)) }
        XCTAssertEqual(detector.noiseFloorDB ?? 0, -60, accuracy: 0.001)
    }

    func testFloorFollowsALouderRoomSlowly() {
        var detector = LoudnessDetector()
        _ = detector.isLoud(db: -60)
        for _ in 0..<1000 { _ = detector.isLoud(db: -52) } // a fan was turned on
        XCTAssertEqual(detector.noiseFloorDB ?? 0, -52, accuracy: 0.5)
        XCTAssertFalse(detector.isLoud(db: -45))
    }

    func testDecibels() {
        XCTAssertEqual(LoudnessDetector.decibels(rms: 1), 0, accuracy: 0.001)
        XCTAssertEqual(LoudnessDetector.decibels(rms: 0.1), -20, accuracy: 0.001)
        XCTAssertEqual(LoudnessDetector.decibels(rms: 0), -120, accuracy: 0.001)
    }
}
