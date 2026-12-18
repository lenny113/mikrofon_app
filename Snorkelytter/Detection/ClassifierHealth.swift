import Foundation

/// Decides whether to trust the live sound classifier or fall back to loudness.
/// The classifier produces a result about every second; if none has arrived for a
/// while (e.g. the screen is locked and iOS blocks it), loudness takes over.
struct ClassifierHealth {
    static let timeout: Double = 4

    private(set) var lastResultTime: Double?

    mutating func resultArrived(at time: Double) {
        lastResultTime = time
    }

    /// `streamTime` is seconds of audio processed so far.
    func useLoudness(streamTime: Double) -> Bool {
        guard let last = lastResultTime else { return streamTime > Self.timeout }
        return streamTime - last > Self.timeout
    }
}
