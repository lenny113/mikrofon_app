import Foundation

/// Bestemmer når et klipp skal starte og stoppe, ut fra en strøm av
/// (tid, sikkerhet)-målinger. Ren logikk uten lyd, så den er lett å teste og justere.
struct SnoreSegmenter {
    struct Config: Equatable {
        /// Sikkerhet (0–1) som regnes som snorking.
        var threshold: Double = 0.5
        /// Lyd som tas med fra før snorkingen ble oppdaget.
        var preRollSeconds: Double = 5
        /// Klippet stopper når det har vært stille (ingen snorking) så lenge.
        var tailSeconds: Double = 8
        /// Lengste klipp. Lang snorking blir delt i flere klipp.
        var maxClipSeconds: Double = 60
    }

    enum Action: Equatable {
        case none
        case startClip
        case stopClip(peakConfidence: Double)
    }

    let config: Config
    private(set) var isActive = false
    private var startTime = 0.0
    private var lastHit = 0.0
    private var peak = 0.0

    init(config: Config) {
        self.config = config
    }

    mutating func process(time: Double, confidence: Double) -> Action {
        let hit = confidence >= config.threshold

        guard isActive else {
            guard hit else { return .none }
            isActive = true
            startTime = time
            lastHit = time
            peak = confidence
            return .startClip
        }

        if hit {
            lastHit = time
            peak = max(peak, confidence)
        }

        if time - lastHit > config.tailSeconds || time - startTime > config.maxClipSeconds {
            isActive = false
            return .stopClip(peakConfidence: peak)
        }
        return .none
    }

    /// Avslutter et pågående klipp (f.eks. når lyttingen stoppes).
    mutating func flush() -> Action {
        guard isActive else { return .none }
        isActive = false
        return .stopClip(peakConfidence: peak)
    }
}
