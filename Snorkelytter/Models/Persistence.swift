import Foundation
import SwiftData

enum Persistence {
    /// Felles database for appen og snarveiene (App Intents).
    @MainActor
    static let container: ModelContainer = {
        do {
            return try ModelContainer(for: SleepSession.self, SnoreEvent.self)
        } catch {
            fatalError("Klarte ikke å åpne databasen: \(error)")
        }
    }()
}

/// Lydklippene ligger som .m4a-filer i appens egen mappe på telefonen.
/// De forlater aldri telefonen.
enum ClipStore {
    static var directory: URL {
        let url = URL.applicationSupportDirectory.appending(path: "Clips", directoryHint: .isDirectory)
        if !FileManager.default.fileExists(atPath: url.path()) {
            try? FileManager.default.createDirectory(
                at: url,
                withIntermediateDirectories: true,
                attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication]
            )
        }
        return url
    }

    static func url(for fileName: String) -> URL {
        directory.appending(path: fileName)
    }

    static func delete(_ fileName: String) {
        try? FileManager.default.removeItem(at: url(for: fileName))
    }
}
