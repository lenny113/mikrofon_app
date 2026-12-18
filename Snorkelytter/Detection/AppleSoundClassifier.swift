import AVFoundation
import SoundAnalysis

/// Uses Apple's built-in sound classifier (300+ sounds, including snoring,
/// speech and cough). Everything runs on the phone, no network.
final class AppleSoundClassifier: NSObject, SoundClassifier, SNResultsObserving {
    var onResult: ((_ time: Double, _ confidence: Double, _ sound: String) -> Void)?

    private let categories: [SoundCategory]
    private var analyzer: SNAudioStreamAnalyzer?

    init(categories: [SoundCategory]) {
        self.categories = categories.filter(\.isDetectable)
    }

    func start(format: AVAudioFormat) throws {
        let analyzer = SNAudioStreamAnalyzer(format: format)
        let request = try SNClassifySoundRequest(classifierIdentifier: .version1)
        // No overlap between windows: half the work, saves battery.
        request.overlapFactor = 0
        let known = Set(request.knownClassifications)
        for category in categories {
            for identifier in category.appleIdentifiers where !known.contains(identifier) {
                print("Apple's classifier does not know '\(identifier)' (\(category.id))")
            }
        }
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
        var best = (sound: categories.first?.id ?? SoundCategory.snoring.id, confidence: 0.0)
        for category in categories {
            let confidence = category.appleIdentifiers
                .compactMap { result.classification(forIdentifier: $0)?.confidence }
                .max() ?? 0
            if confidence > best.confidence {
                best = (category.id, confidence)
            }
        }
        let end = result.timeRange.start.seconds + result.timeRange.duration.seconds
        onResult?(end, best.confidence, best.sound)
    }

    func request(_ request: SNRequest, didFailWithError error: Error) {
        print("Sound analysis failed: \(error)")
    }

    func requestDidComplete(_ request: SNRequest) {}
}
