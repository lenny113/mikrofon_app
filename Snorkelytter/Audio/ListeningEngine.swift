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
        /// `SoundCategory` id of the sound heard most in the clip.
        let sound: String
    }

    // Kalles på hovedtråden.
    var onClipStarted: (() -> Void)?
    var onClipFinished: ((Clip) -> Void)?
    var onLevel: ((Float) -> Void)?
    var onInterrupted: ((Bool) -> Void)?

    private let makeClassifier: ([SoundCategory]) -> SoundClassifier
    private var classifier: SoundClassifier?
    private var categories: [SoundCategory] = [.snoring]
    private var engine = AVAudioEngine()
    private let queue = DispatchQueue(label: "Snorkelytter.processing", qos: .utility)

    // Tilstand som bare brukes på `queue`.
    private var recorder: ClipRecorder?
    private var segmenter = SnoreSegmenter(config: .init())
    private var framePosition: AVAudioFramePosition = 0
    private var sampleRate: Double = 48_000
    private var health = ClassifierHealth()
    private var loudness = LoudnessDetector()
    private var clipStartedAt: Date?
    private var lastLevelUpdate = Date.distantPast

    private var config = SnoreSegmenter.Config()
    private var isRunning = false
    private var observers: [NSObjectProtocol] = []

    init(makeClassifier: @escaping ([SoundCategory]) -> SoundClassifier = { AppleSoundClassifier(categories: $0) }) {
        self.makeClassifier = makeClassifier
    }

    // MARK: Start / stopp

    func start(config: SnoreSegmenter.Config, categories: [SoundCategory]) throws {
        guard !isRunning else { return }
        self.config = config
        self.categories = categories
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

        let classifier = makeClassifier(categories)
        classifier.onResult = { [weak self] time, confidence, sound in
            guard let self else { return }
            self.queue.async {
                self.health.resultArrived(at: time)
                self.handle(time: time, confidence: confidence, sound: sound)
            }
        }
        try classifier.start(format: format)

        let config = self.config
        queue.sync {
            self.classifier = classifier
            self.recorder = ClipRecorder(format: format, preRollSeconds: config.preRollSeconds)
            self.segmenter = SnoreSegmenter(config: config)
            self.framePosition = 0
            self.sampleRate = format.sampleRate
            self.health = ClassifierHealth()
            self.loudness = LoudnessDetector()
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
            let clip = self.forceFinishClip()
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

        let level = buffer.rmsLevel
        let loud = loudness.isLoud(db: LoudnessDetector.decibels(rms: level))

        // iOS does not let Apple's classifier run while the screen is locked. Then we
        // record by loudness instead, and the clip is classified when the app is opened.
        let streamTime = Double(framePosition) / sampleRate
        if health.useLoudness(streamTime: streamTime) {
            handle(time: streamTime, confidence: loud ? 1 : 0, sound: SoundCategory.unclassified.id)
        }

        let now = Date()
        if now.timeIntervalSince(lastLevelUpdate) > 0.25 {
            lastLevelUpdate = now
            DispatchQueue.main.async { [weak self] in self?.onLevel?(level) }
        }
    }

    private func handle(time: Double, confidence: Double, sound: String) {
        switch segmenter.process(time: time, confidence: confidence, sound: sound) {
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
        case .stopClip(let peak, let sound):
            if let clip = finishClip(peakConfidence: peak, sound: sound) {
                DispatchQueue.main.async { [weak self] in self?.onClipFinished?(clip) }
            }
        }
    }

    /// Closes an ongoing clip early (when listening stops or is interrupted).
    private func forceFinishClip() -> Clip? {
        guard case .stopClip(let peak, let sound) = segmenter.flush() else {
            return finishClip(peakConfidence: 0, sound: categories.first?.id ?? SoundCategory.snoring.id)
        }
        return finishClip(peakConfidence: peak, sound: sound)
    }

    private func finishClip(peakConfidence peak: Double, sound: String) -> Clip? {
        guard let finished = recorder?.stopClip(), let startedAt = clipStartedAt else { return nil }
        clipStartedAt = nil
        return Clip(
            fileName: finished.fileName,
            startedAt: startedAt,
            duration: finished.duration,
            // A loudness clip has no real confidence until it is analyzed.
            peakConfidence: sound == SoundCategory.unclassified.id ? 0 : peak,
            sound: sound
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
