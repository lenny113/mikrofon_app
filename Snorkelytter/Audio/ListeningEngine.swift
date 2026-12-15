import AVFoundation

enum ListeningError: LocalizedError {
    case microphoneDenied
    case noMicrophone

    var errorDescription: String? {
        switch self {
        case .microphoneDenied:
            "Appen har ikke tilgang til mikrofonen. Slå det på i Innstillinger → Personvern → Mikrofon."
        case .noMicrophone:
            "Fant ingen mikrofon."
        }
    }
}

/// Lydkjeden: mikrofon → klassifisering → klipp på disk.
///
/// Mikrofonen er på hele natten, men lyden analyseres bare i minnet.
/// Kun korte klipp rundt snorking blir lagret.
final class ListeningEngine {
    struct Clip {
        let fileName: String
        let startedAt: Date
        let duration: TimeInterval
        let peakConfidence: Double
    }

    // Kalles på hovedtråden.
    var onClipStarted: (() -> Void)?
    var onClipFinished: ((Clip) -> Void)?
    var onLevel: ((Float) -> Void)?
    var onInterrupted: ((Bool) -> Void)?

    private let makeClassifier: () -> SnoreClassifier
    private var classifier: SnoreClassifier?
    private var engine = AVAudioEngine()
    private let queue = DispatchQueue(label: "Snorkelytter.processing", qos: .utility)

    // Tilstand som bare brukes på `queue`.
    private var recorder: ClipRecorder?
    private var segmenter = SnoreSegmenter(config: .init())
    private var framePosition: AVAudioFramePosition = 0
    private var clipStartedAt: Date?
    private var lastLevelUpdate = Date.distantPast

    private var config = SnoreSegmenter.Config()
    private var isRunning = false
    private var observers: [NSObjectProtocol] = []

    init(makeClassifier: @escaping () -> SnoreClassifier = { SoundAnalysisSnoreClassifier() }) {
        self.makeClassifier = makeClassifier
    }

    // MARK: Start / stopp

    func start(config: SnoreSegmenter.Config) throws {
        guard !isRunning else { return }
        self.config = config
        try configureSession()
        try startPipeline()
        isRunning = true
        registerObservers()
    }

    /// Stopper lyttingen. Returnerer et klipp som var underveis, så det ikke går tapt.
    @discardableResult
    func stop() -> Clip? {
        guard isRunning else { return nil }
        isRunning = false
        removeObservers()
        let clip = stopPipeline()
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        return clip
    }

    private func configureSession() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.record, mode: .default, options: [])
        try session.setActive(true)
    }

    private func startPipeline() throws {
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else { throw ListeningError.noMicrophone }

        let classifier = makeClassifier()
        classifier.onResult = { [weak self] time, confidence in
            guard let self else { return }
            self.queue.async { self.handle(time: time, confidence: confidence) }
        }
        try classifier.start(format: format)

        let config = self.config
        queue.sync {
            self.classifier = classifier
            self.recorder = ClipRecorder(format: format, preRollSeconds: config.preRollSeconds)
            self.segmenter = SnoreSegmenter(config: config)
            self.framePosition = 0
        }

        // Store buffere = færre oppvåkninger av CPU = mindre strømbruk.
        input.installTap(onBus: 0, bufferSize: 8192, format: format) { [weak self] buffer, _ in
            guard let self, let copy = buffer.deepCopy() else { return }
            self.queue.async { self.process(copy) }
        }
        engine.prepare()
        try engine.start()
    }

    private func stopPipeline() -> Clip? {
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        return queue.sync {
            let clip = self.finishClip(peakConfidence: nil)
            self.classifier?.stop()
            self.classifier = nil
            self.recorder = nil
            return clip
        }
    }

    // MARK: Prosessering (på `queue`)

    private func process(_ buffer: AVAudioPCMBuffer) {
        classifier?.analyze(buffer, framePosition: framePosition)
        framePosition += AVAudioFramePosition(buffer.frameLength)
        recorder?.append(buffer)

        let now = Date()
        if now.timeIntervalSince(lastLevelUpdate) > 0.25 {
            lastLevelUpdate = now
            let level = buffer.rmsLevel
            DispatchQueue.main.async { [weak self] in self?.onLevel?(level) }
        }
    }

    private func handle(time: Double, confidence: Double) {
        switch segmenter.process(time: time, confidence: confidence) {
        case .none:
            break
        case .startClip:
            guard let recorder else { return }
            do {
                let preRoll = try recorder.startClip()
                clipStartedAt = Date().addingTimeInterval(-preRoll)
                DispatchQueue.main.async { [weak self] in self?.onClipStarted?() }
            } catch {
                print("Klarte ikke å starte klipp: \(error)")
                _ = segmenter.flush()
            }
        case .stopClip(let peak):
            if let clip = finishClip(peakConfidence: peak) {
                DispatchQueue.main.async { [weak self] in self?.onClipFinished?(clip) }
            }
        }
    }

    /// Lukker et pågående klipp. `peakConfidence == nil` betyr at vi tvinger det avsluttet.
    private func finishClip(peakConfidence: Double?) -> Clip? {
        var peak = peakConfidence
        if peak == nil, case .stopClip(let flushed) = segmenter.flush() {
            peak = flushed
        }
        guard let finished = recorder?.stopClip(), let startedAt = clipStartedAt else { return nil }
        clipStartedAt = nil
        return Clip(
            fileName: finished.fileName,
            startedAt: startedAt,
            duration: finished.duration,
            peakConfidence: peak ?? 0
        )
    }

    // MARK: Avbrudd (telefonsamtaler, alarmer, Siri …)

    private func registerObservers() {
        let center = NotificationCenter.default
        observers.append(center.addObserver(
            forName: AVAudioSession.interruptionNotification, object: nil, queue: .main
        ) { [weak self] note in
            self?.handleInterruption(note)
        })
        observers.append(center.addObserver(
            forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main
        ) { [weak self] _ in
            self?.restart()
        })
        observers.append(center.addObserver(
            forName: AVAudioSession.mediaServicesWereResetNotification, object: nil, queue: .main
        ) { [weak self] _ in
            self?.restart(rebuildEngine: true)
        })
    }

    private func removeObservers() {
        observers.forEach { NotificationCenter.default.removeObserver($0) }
        observers.removeAll()
    }

    private func handleInterruption(_ note: Notification) {
        guard isRunning,
              let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: raw) else { return }

        switch type {
        case .began:
            if let clip = stopPipeline() { onClipFinished?(clip) }
            onInterrupted?(true)
        case .ended:
            // Vi prøver alltid å fortsette, uansett om systemet sier «shouldResume».
            restart()
        @unknown default:
            break
        }
    }

    private func restart(rebuildEngine: Bool = false) {
        guard isRunning else { return }
        if let clip = stopPipeline() { onClipFinished?(clip) }
        if rebuildEngine {
            removeObservers()
            engine = AVAudioEngine()
            registerObservers()
        }
        do {
            try configureSession()
            try startPipeline()
            onInterrupted?(false)
        } catch {
            print("Klarte ikke å starte lyttingen igjen: \(error)")
            onInterrupted?(true)
        }
    }
}
