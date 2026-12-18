import Foundation
import SwiftData

/// Packs answered clips (audio + labels.csv + labels.json) into a zip file
/// that can be shared from the phone, e.g. to train a custom sound model later.
/// Nothing is sent anywhere unless the user picks a destination in the share sheet.
enum ExportBuilder {
    enum ExportError: LocalizedError {
        case nothingToExport

        var errorDescription: String? {
            "Ingen vurderte klipp med lyd å eksportere ennå."
        }
    }

    @MainActor
    static func makeZip(from context: ModelContext) throws -> URL {
        let unreviewed = ReviewLabel.unreviewed.rawValue
        let descriptor = FetchDescriptor<SnoreEvent>(
            predicate: #Predicate { $0.labelRaw != unreviewed && $0.audioDeletedAt == nil },
            sortBy: [SortDescriptor(\.startedAt)]
        )
        let events = try context.fetch(descriptor)
            .filter { FileManager.default.fileExists(atPath: $0.fileURL.path()) }
        guard !events.isEmpty else { throw ExportError.nothingToExport }

        let fm = FileManager.default
        let stamp = Date.now.formatted(.iso8601.year().month().day())
        let folder = fm.temporaryDirectory.appending(path: "Snorkelytter-eksport-\(stamp)", directoryHint: .isDirectory)
        try? fm.removeItem(at: folder)
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)

        var clips: [LabeledClip] = []
        for event in events {
            guard let clip = LabeledClip(
                fileName: event.fileName,
                detectedSound: event.detectedSound,
                label: event.label,
                correctedSound: event.correctedSound,
                startedAt: event.startedAt,
                duration: event.duration,
                confidence: event.peakConfidence
            ) else { continue }
            let destination = folder.appending(path: clip.file)
            try fm.createDirectory(at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
            try fm.copyItem(at: event.fileURL, to: destination)
            clips.append(clip)
        }

        try LabelExport.csv(clips).write(to: folder.appending(path: "labels.csv"), atomically: true, encoding: .utf8)
        try LabelExport.json(clips).write(to: folder.appending(path: "labels.json"))

        defer { try? fm.removeItem(at: folder) }
        let zipURL = try zip(folder)
        try? saveToDocuments(zipURL)
        return zipURL
    }

    /// Also keeps a copy in the app's Documents folder, which is visible in the
    /// Files app ("På min iPhone" → Snorkelytter) and, over a cable, in
    /// Apple Devices / iTunes on Windows (Filer / Fildeling).
    private static func saveToDocuments(_ zipURL: URL) throws {
        let fm = FileManager.default
        let destination = URL.documentsDirectory.appending(path: zipURL.lastPathComponent)
        try? fm.removeItem(at: destination)
        try fm.copyItem(at: zipURL, to: destination)
    }

    /// Zips a folder with the system's built-in zipping (no extra libraries).
    private static func zip(_ folder: URL) throws -> URL {
        let destination = FileManager.default.temporaryDirectory
            .appending(path: folder.lastPathComponent + ".zip")
        var coordinatorError: NSError?
        var copyError: Error?
        NSFileCoordinator().coordinate(readingItemAt: folder, options: [.forUploading], error: &coordinatorError) { zipURL in
            do {
                try? FileManager.default.removeItem(at: destination)
                try FileManager.default.copyItem(at: zipURL, to: destination)
            } catch {
                copyError = error
            }
        }
        if let error = coordinatorError ?? copyError { throw error }
        return destination
    }
}
