import Foundation

/// Simple "is it loud right now?" detector, used when Apple's sound classifier
/// can't run (iOS does not let it run while the screen is locked).
/// Learns the room's background noise and reacts to sounds well above it.
/// Pure logic, unit tested.
struct LoudnessDetector {
    struct Config: Equatable {
        /// How far above the background noise (dB) a sound must be.
        var marginDB: Double = 12
        /// Sounds below this level (dBFS) never count, however quiet the room is.
        var minimumDB: Double = -55
        /// How fast the background level follows the room when it gets louder (0–1 per buffer).
        var riseRate: Double = 0.01
        /// How fast it follows when the room gets quieter.
        var fallRate: Double = 0.2
    }

    let config: Config
    private(set) var noiseFloorDB: Double?

    init(config: Config = .init()) {
        self.config = config
    }

    static func decibels(rms: Float) -> Double {
        20 * log10(max(Double(rms), 0.000_001))
    }

    /// Feed one buffer's level. Returns true when it is loud.
    mutating func isLoud(db: Double) -> Bool {
        guard let floor = noiseFloorDB else {
            noiseFloorDB = db
            return false
        }
        let loud = db >= floor + config.marginDB && db >= config.minimumDB
        if !loud {
            // Loud sounds don't move the background level, so snoring doesn't hide itself.
            let rate = db < floor ? config.fallRate : config.riseRate
            noiseFloorDB = floor + (db - floor) * rate
        }
        return loud
    }
}
