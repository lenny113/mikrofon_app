import AVFoundation
import SoundAnalysis

/// Bruker Apples innebygde lydklassifisering (over 300 lyder, deriblant «snoring»).
/// Alt skjer på telefonen, ingen nettverk.
final class SoundAnalysisSnoreClassifier: NSObject, SnoreClassifier, SNResultsObserving {
    static let snoringIdentifier = "snoring"

    var onResult: ((_ time: Double, _ confidence: Double) -> Void)?

    private var analyzer: SNAudioStreamAnalyzer?

    func start(format: AVAudioFormat) throws {
        let analyzer = SNAudioStreamAnalyzer(format: format)
        let request = try SNClassifySoundRequest(classifierIdentifier: .version1)
        // Ingen overlapp mellom vinduene: halverer arbeidet, sparer batteri.
        request.overlapFactor = 0
        try analyzer.add(request, withObserver: self)
        self.analyzer = analyzer
    }

    func analyze(_ buffer: AVAudioPCMBuffer, framePosition: AVAudioFramePosition) {
        analyzer?.analyze(buffer, atAudioFramePosition: framePosition)
    }

    func stop() {
        analyzer?.completeAnalysis()
        analyzer?.removeAllRequests()
        analyzer = nil
    }

    // MARK: SNResultsObserving

    func request(_ request: SNRequest, didProduce result: SNResult) {
        guard let result = result as? SNClassificationResult else { return }
        let confidence = result.classification(forIdentifier: Self.snoringIdentifier)?.confidence ?? 0
        let end = result.timeRange.start.seconds + result.timeRange.duration.seconds
        onResult?(end, confidence)
    }

    func request(_ request: SNRequest, didFailWithError error: Error) {
        print("Lydanalyse feilet: \(error)")
    }

    func requestDidComplete(_ request: SNRequest) {}
}
