import XCTest
@testable import Snorkelytter

final class SleepFactorTests: XCTestCase {
    func testIdsAreUnique() {
        let ids = SleepFactor.all.map(\.id)
        XCTAssertEqual(Set(ids).count, ids.count)
        XCTAssertFalse(ids.contains { $0.contains(",") }, "ids are stored comma-separated")
    }

    func testEncodeDecodeRoundTrip() {
        let ids: Set<String> = ["alcohol", "late_meal"]
        XCTAssertEqual(SleepFactor.encode(ids), "alcohol,late_meal")
        XCTAssertEqual(SleepFactor.decode(SleepFactor.encode(ids)), ids)
    }

    func testDecodeEmpty() {
        XCTAssertEqual(SleepFactor.decode(""), [])
        XCTAssertEqual(SleepFactor.decode(",,"), [])
    }

    func testUnknownIdStillGetsAFactor() {
        XCTAssertEqual(SleepFactor.named("nap").name, "nap")
    }
}
