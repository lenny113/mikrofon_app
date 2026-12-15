import AVFoundation
import Observation
import SwiftData

/// Styrer en natt: starter/stopper lyttingen og lagrer klippene i databasen.
/// Brukes både av skjermene og av snarveiene «Start søvn» / «Stopp søvn».
@MainActor
@Observable
final class SleepController {
    static let shared = SleepController()

    enum State: Equatable {
        case idle
        case listening
        case interrupted
        case failed(String)
    }

    private(set) var state: State = .idle
    private(set) var currentSession: SleepSession?
    private(set) var level: Float = 0
    private(set) var isRecordingClip = false
    private(set) var clipsTonight = 0

    var isListening: Bool { state == .listening || state == .interrupted }

    @ObservationIgnored private let engine = ListeningEngine()
    @ObservationIgnored private var context: ModelContext { Persistence.container.mainContext }

    static let thresholdKey = "snoreThreshold"
    static let defaultThreshold = 0.5

    private init() {
        engine.onLevel = { [weak self] level in
            self?.level = level
        }
        engine.onClipStarted = { [weak self] in
            self?.isRecordingClip = true
        }
        engine.onClipFinished = { [weak self] clip in
            self?.isRecordingClip = false
            self?.save(clip)
        }
        engine.onInterrupted = { [weak self] paused in
            guard let self, self.isListening else { return }
            self.state = paused ? .interrupted : .listening
        }
    }

    // MARK: Start / stopp

    func start() async throws {
        guard !isListening else { return }

        guard await AVAudioApplication.requestRecordPermission() else {
            state = .failed(ListeningError.microphoneDenied.localizedDescription)
            throw ListeningError.microphoneDenied
        }

        closeOrphanedSessions()

        var config = SnoreSegmenter.Config()
        let stored = UserDefaults.standard.double(forKey: Self.thresholdKey)
        config.threshold = stored > 0 ? stored : Self.defaultThreshold

        do {
            try engine.start(config: config, categories: SoundCategory.enabled())
        } catch {
            state = .failed(error.localizedDescription)
            throw error
        }

        let session = SleepSession()
        context.insert(session)
        try? context.save()
        currentSession = session
        clipsTonight = 0
        state = .listening
    }

    func stop() {
        guard isListening else { return }
        if let clip = engine.stop() {
            save(clip)
        }
        currentSession?.endedAt = .now
        try? context.save()
        currentSession = nil
        isRecordingClip = false
        level = 0
        state = .idle
    }

    // MARK: Lagring

    private func save(_ clip: ListeningEngine.Clip) {
        guard let session = currentSession else {
            // Skal ikke skje, men da vil vi ikke ha en løs fil liggende.
            ClipStore.delete(clip.fileName)
            return
        }
        let event = SnoreEvent(
            startedAt: clip.startedAt,
            duration: clip.duration,
            peakConfidence: clip.peakConfidence,
            fileName: clip.fileName
        )
        event.detectedSound = clip.sound
        context.insert(event)
        event.session = session
        try? context.save()
        clipsTonight += 1
    }

    /// Hvis appen ble avsluttet midt på natten, har økten ingen sluttid. Vi setter den
    /// til tidspunktet for siste klipp (eller starttidspunktet).
    func closeOrphanedSessions() {
        guard !isListening else { return }
        let descriptor = FetchDescriptor<SleepSession>(predicate: #Predicate { $0.endedAt == nil })
        guard let open = try? context.fetch(descriptor), !open.isEmpty else { return }
        for session in open {
            let lastEvent = session.events.map { $0.startedAt.addingTimeInterval($0.duration) }.max()
            session.endedAt = lastEvent ?? session.startedAt
        }
        try? context.save()
    }
}
