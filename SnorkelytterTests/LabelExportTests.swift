import XCTest
@testable import Snorkelytter

final class LabelExportTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 0)

    func testTrainingLabels() {
        XCTAssertNil(ReviewLabel.unreviewed.trainingLabel(for: "snoring"))
        XCTAssertEqual(ReviewLabel.snoring.trainingLabel(for: "snoring"), "snoring")
        XCTAssertEqual(ReviewLabel.notSnoring.trainingLabel(for: "snoring"), "not_snoring")
        XCTAssertEqual(ReviewLabel.someoneElse.trainingLabel(for: "snoring"), "snoring_other_person")
        // Works for future sound categories too.
        XCTAssertEqual(ReviewLabel.snoring.trainingLabel(for: "cough"), "cough")
    }

    func testUnreviewedClipIsNotExported() {
        XCTAssertNil(LabeledClip(fileName: "a.m4a", detectedSound: "snoring", label: .unreviewed,
                                 startedAt: start, duration: 10, confidence: 0.8))
    }

    func testCSV() throws {
        let clip = try XCTUnwrap(LabeledClip(fileName: "a.m4a", detectedSound: "snoring", label: .someoneElse,
                                             startedAt: start, duration: 12.34, confidence: 0.8))
        let lines = LabelExport.csv([clip]).split(separator: "\n")
        XCTAssertEqual(lines.count, 2)
        XCTAssertEqual(String(lines[0]), LabelExport.csvHeader)
        XCTAssertEqual(String(lines[1]), "audio/snoring_other_person/a.m4a,snoring,someoneElse,snoring_other_person,1970-01-01T00:00:00Z,12.3,0.800")
    }

    func testCSVEscaping() {
        XCTAssertEqual(LabelExport.escape("plain"), "plain")
        XCTAssertEqual(LabelExport.escape("a,b"), "\"a,b\"")
        XCTAssertEqual(LabelExport.escape("say \"hi\""), "\"say \"\"hi\"\"\"")
    }

    func testJSONUsesSnakeCaseKeys() throws {
        let clip = try XCTUnwrap(LabeledClip(fileName: "a.m4a", detectedSound: "snoring", label: .snoring,
                                             startedAt: start, duration: 5, confidence: 0.5))
        let json = try XCTUnwrap(String(data: LabelExport.json([clip]), encoding: .utf8))
        XCTAssertTrue(json.contains("\"training_label\" : \"snoring\""))
        XCTAssertTrue(json.contains("snoring\\/a.m4a") || json.contains("snoring/a.m4a"))
    }

    func testCorrectedSoundBecomesTrainingLabel() throws {
        XCTAssertEqual(ReviewLabel.notSnoring.trainingLabel(for: "snoring", corrected: "talking"), "talking")
        let clip = try XCTUnwrap(LabeledClip(fileName: "b.m4a", detectedSound: "snoring", label: .notSnoring,
                                             correctedSound: "cough", startedAt: start, duration: 3, confidence: 0.6))
        XCTAssertEqual(clip.trainingLabel, "cough")
    }

    func testActualSound() {
        XCTAssertEqual(ReviewLabel.unreviewed.actualSound(detected: "snoring", corrected: nil), "snoring")
        XCTAssertEqual(ReviewLabel.snoring.actualSound(detected: "talking", corrected: nil), "talking")
        XCTAssertEqual(ReviewLabel.notSnoring.actualSound(detected: "snoring", corrected: "cough"), "cough")
        XCTAssertNil(ReviewLabel.notSnoring.actualSound(detected: "snoring", corrected: nil))
        XCTAssertNil(ReviewLabel.someoneElse.actualSound(detected: "snoring", corrected: nil))
    }
}
