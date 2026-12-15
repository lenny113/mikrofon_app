import Foundation
import SwiftData

/// Ditt svar på «Er dette snorking?». Lagres slik at det senere kan brukes
/// til å trene en egen modell, eller til statistikk.
enum ReviewLabel: String, Codable, CaseIterable, Identifiable {
    case unreviewed
    case snoring
    case notSnoring
    case someoneElse

    var id: String { rawValue }

    /// Valgene som vises som knapper.
    static let choices: [ReviewLabel] = [.snoring, .notSnoring, .someoneElse]

    var title: String {
        switch self {
        case .unreviewed: "Ikke vurdert"
        case .snoring: "Ja"
        case .notSnoring: "Nei"
        case .someoneElse: "Noen andre"
        }
    }

    var symbol: String {
        switch self {
        case .unreviewed: "questionmark.circle"
        case .snoring: "checkmark.circle.fill"
        case .notSnoring: "xmark.circle.fill"
        case .someoneElse: "person.2.fill"
        }
    }
}

/// Et kort lydklipp rundt en snorkeperiode.
@Model
final class SnoreEvent {
    var startedAt: Date
    var duration: TimeInterval
    /// Høyeste sikkerhet (0–1) fra klassifiseringen i klippet.
    var peakConfidence: Double
    /// Filnavn i `ClipStore.directory`.
    var fileName: String
    var labelRaw: String = ReviewLabel.unreviewed.rawValue
    var session: SleepSession?

    init(startedAt: Date, duration: TimeInterval, peakConfidence: Double, fileName: String) {
        self.startedAt = startedAt
        self.duration = duration
        self.peakConfidence = peakConfidence
        self.fileName = fileName
    }

    var label: ReviewLabel {
        get { ReviewLabel(rawValue: labelRaw) ?? .unreviewed }
        set { labelRaw = newValue.rawValue }
    }

    var fileURL: URL { ClipStore.url(for: fileName) }
}
