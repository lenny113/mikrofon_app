import Foundation
import SoundAnalysis
import SwiftData

/// Finds out which sound is in clips that were recorded by loudness (with the
/// screen locked). Runs when the app is open, where Apple's classifier is allowed.
enum ClipAnalysis {
    @MainActor
    static func classifyPending(in context: ModelContext) async {
        let pending = SoundCategory.unclassified.id
        let descriptor = FetchDescriptor<SnoreEvent>(
            predicate: #Predicate { $0.detectedSound == pending && $0.audioDeletedAt == nil }
        )
        guard let events = try? context.fetch(descriptor), !events.isEmpty else { return }
        let categories = SoundCategory.detectable

        for event in events {
            let url = event.fileURL
            let scores = await Task.detached(priority: .userInitiated) {
                try? scoresInFile(url, categories: categories)
            }.value
            let best = CategoryScoring.best(scores ?? [:])
            event.detectedSound = best.sound
            event.peakConfidence = best.confidence
        }
        try? context.save()
    }

    /// Highest confidence for each category anywhere in the file.
    static func scoresInFile(_ url: URL, categories: [SoundCategory]) throws -> [String: Double] {
        let analyzer = try SNAudioFileAnalyzer(url: url)
        let request = try SNClassifySoundRequest(classifierIdentifier: .version1)
        let observer = MaxScoreObserver(categories: categories)
        try analyzer.add(request, withObserver: observer)
        analyzer.analyze()
        return observer.scores
    }
}

private final class MaxScoreObserver: NSObject, SNResultsObserving {
    let categories: [SoundCategory]
    private(set) var scores: [String: Double] = [:]

    init(categories: [SoundCategory]) {
        self.categories = categories
    }

    func request(_ request: SNRequest, didProduce result: SNResult) {
        guard let result = result as? SNClassificationResult else { return }
        for category in categories {
            let confidence = category.appleIdentifiers
                .compactMap { result.classification(forIdentifier: $0)?.confidence }
                .max() ?? 0
            scores[category.id] = max(scores[category.id] ?? 0, confidence)
        }
    }

    func request(_ request: SNRequest, didFailWithError error: Error) {
        print("Clip analysis failed: \(error)")
    }
}
