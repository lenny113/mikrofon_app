import XCTest
@testable import Snorkelytter

final class SoundCategoryTests: XCTestCase {
    private var defaults: UserDefaults!
    private let suite = "SoundCategoryTests"

    override func setUp() {
        defaults = UserDefaults(suiteName: suite)
        defaults.removePersistentDomain(forName: suite)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suite)
    }

    func testIdsAreUnique() {
        let ids = SoundCategory.all.map(\.id)
        XCTAssertEqual(Set(ids).count, ids.count)
    }

    func testNoiseIsOnlyForManualLabels() {
        XCTAssertFalse(SoundCategory.noise.isDetectable)
        XCTAssertFalse(SoundCategory.detectable.contains(.noise))
    }

    func testDefaultEnabled() {
        XCTAssertEqual(Set(SoundCategory.enabled(in: defaults).map(\.id)), SoundCategory.defaultEnabledIDs)
    }

    func testStoredSelection() {
        SoundCategory.setEnabledIDs(["cough"], in: defaults)
        XCTAssertEqual(SoundCategory.enabled(in: defaults), [.cough])
    }

    func testFallsBackToSnoringWhenNothingIsEnabled() {
        SoundCategory.setEnabledIDs([], in: defaults)
        XCTAssertEqual(SoundCategory.enabled(in: defaults), [.snoring])
    }

    func testUnknownIdStillGetsACategory() {
        let category = SoundCategory.named("sneeze")
        XCTAssertEqual(category.id, "sneeze")
        XCTAssertFalse(category.isDetectable)
    }
}
