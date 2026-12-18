import AVFoundation
import Observation
import SwiftData
import UIKit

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
    /// Start of the current stretch of listening (nil while paused or stopped).
    @ObservationIgnored private var listeningSince: Date?
    @ObservationIgnored private var heartbeatTimer: Timer?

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
            if paused { self.endListeningSpan() } else { self.beginListeningSpan() }
            self.state = paused ? .interrupted : .listening
        }
        NotificationCenter.default.addObserver(
            forName: UIApplication.willTerminateNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.heartbeat() }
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
        session.listenedSeconds = 0
        session.lastHeartbeat = .now
        context.insert(session)
        try? context.save()
        currentSession = session
        clipsTonight = 0
        state = .listening
        beginListeningSpan()
        startHeartbeat()
        Task { await StoppedListeningAlert.requestPermission() }
    }

    func stop() {
        guard isListening else { return }
        if let clip = engine.stop() {
            save(clip)
        }
        heartbeat()
        stopHeartbeat()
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

    /// If the app was closed during the night, the night has no end time. We end it
    /// now (at most 14 hours after bedtime), so the coverage shows how much was missed.
    func closeOrphanedSessions() {
        guard !isListening else { return }
        let descriptor = FetchDescriptor<SleepSession>(predicate: #Predicate { $0.endedAt == nil })
        guard let open = try? context.fetch(descriptor), !open.isEmpty else { return }
        for session in open {
            session.endedAt = ListeningCoverage.endOfAbandonedNight(start: session.startedAt, now: .now)
            session.endedUnexpectedly = true
        }
        try? context.save()
    }

    // MARK: Coverage (how much of the night we actually listened)

    private func beginListeningSpan() {
        if listeningSince == nil { listeningSince = .now }
    }

    private func endListeningSpan() {
        guard let since = listeningSince, let session = currentSession else { return }
        session.listenedSeconds = ListeningCoverage.adding(
            since: since, to: session.listenedSeconds ?? 0, now: .now
        )
        listeningSince = nil
    }

    /// Saves the listening time so far. Runs every minute, so at most a minute is
    /// lost if the app is closed. Also moves the "stopped listening" alert forward.
    private func heartbeat() {
        guard let session = currentSession else { return }
        if listeningSince != nil {
            endListeningSpan()
            if state == .listening { beginListeningSpan() }
        }
        session.lastHeartbeat = .now
        try? context.save()
        if state == .listening {
            StoppedListeningAlert.schedule()
        }
    }

    private func startHeartbeat() {
        heartbeatTimer?.invalidate()
        StoppedListeningAlert.schedule()
        heartbeatTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.heartbeat() }
        }
    }

    private func stopHeartbeat() {
        heartbeatTimer?.invalidate()
        heartbeatTimer = nil
        listeningSince = nil
        StoppedListeningAlert.cancel()
    }
}
