import Foundation

/// One answered clip, as written to the export files.
struct LabeledClip: Equatable, Encodable {
    let file: String
    let detectedSound: String
    let answer: String
    let trainingLabel: String
    let startedAt: Date
    let durationSeconds: Double
    let confidence: Double

    enum CodingKeys: String, CodingKey {
        case file
        case detectedSound = "detected_sound"
        case answer
        case trainingLabel = "training_label"
        case startedAt = "started_at"
        case durationSeconds = "duration_s"
        case confidence
    }

    /// `nil` when the clip has no answer yet.
    init?(fileName: String, detectedSound: String, label: ReviewLabel, correctedSound: String? = nil,
          startedAt: Date, duration: Double, confidence: Double) {
        guard let trainingLabel = label.trainingLabel(for: detectedSound, corrected: correctedSound) else { return nil }
        // One folder per class: the layout Create ML and most training tools expect.
        self.file = "audio/\(trainingLabel)/\(fileName)"
        self.detectedSound = detectedSound
        self.answer = label.rawValue
        self.trainingLabel = trainingLabel
        self.startedAt = startedAt
        self.durationSeconds = duration
        self.confidence = confidence
    }
}

/// Builds labels.csv / labels.json. Pure logic, unit tested.
enum LabelExport {
    static let csvHeader = "file,detected_sound,answer,training_label,started_at,duration_s,confidence"

    static func csv(_ clips: [LabeledClip]) -> String {
        let formatter = ISO8601DateFormatter()
        let rows = clips.map { clip in
            [
                clip.file,
                clip.detectedSound,
                clip.answer,
                clip.trainingLabel,
                formatter.string(from: clip.startedAt),
                String(format: "%.1f", clip.durationSeconds),
                String(format: "%.3f", clip.confidence),
            ]
            .map(escape)
            .joined(separator: ",")
        }
        return ([csvHeader] + rows).joined(separator: "\n") + "\n"
    }

    static func json(_ clips: [LabeledClip]) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(clips)
    }

    static func escape(_ field: String) -> String {
        guard field.contains(where: { $0 == "," || $0 == "\"" || $0 == "\n" }) else { return field }
        return "\"" + field.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}
