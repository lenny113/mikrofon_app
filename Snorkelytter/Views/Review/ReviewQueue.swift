import Foundation

/// Keeps track of where we are in the morning review, so an answer can be undone.
/// Pure logic (no SwiftUI), covered by unit tests.
struct ReviewQueue<Item> {
    let items: [Item]
    private(set) var index = 0

    init(items: [Item]) {
        self.items = items
    }

    var current: Item? { items.indices.contains(index) ? items[index] : nil }
    var isFinished: Bool { index >= items.count }
    var canUndo: Bool { index > 0 }
    /// 1-based position for "Klipp 2 av 5".
    var position: Int { min(index + 1, items.count) }

    /// Moves to the next item after the current one has been answered.
    mutating func advance() {
        if index < items.count { index += 1 }
    }

    /// Steps back and returns the item whose answer should be undone.
    mutating func undo() -> Item? {
        guard canUndo else { return nil }
        index -= 1
        return items[index]
    }
}
