import XCTest
@testable import Snorkelytter

final class ReviewQueueTests: XCTestCase {
    func testWalksThroughItems() {
        var queue = ReviewQueue(items: ["a", "b"])
        XCTAssertEqual(queue.current, "a")
        XCTAssertEqual(queue.position, 1)
        queue.advance()
        XCTAssertEqual(queue.current, "b")
        queue.advance()
        XCTAssertNil(queue.current)
        XCTAssertTrue(queue.isFinished)
        queue.advance()
        XCTAssertEqual(queue.index, 2, "advancing past the end does nothing")
    }

    func testUndoReturnsPreviousItem() {
        var queue = ReviewQueue(items: ["a", "b"])
        XCTAssertFalse(queue.canUndo)
        XCTAssertNil(queue.undo())
        queue.advance()
        queue.advance()
        XCTAssertEqual(queue.undo(), "b")
        XCTAssertEqual(queue.current, "b")
        XCTAssertEqual(queue.undo(), "a")
        XCTAssertNil(queue.undo())
    }

    func testEmptyQueueIsFinished() {
        let queue = ReviewQueue<String>(items: [])
        XCTAssertTrue(queue.isFinished)
        XCTAssertNil(queue.current)
    }
}
