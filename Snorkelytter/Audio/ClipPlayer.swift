import AVFoundation
import Observation

/// Spiller av lydklipp på morgenen.
@MainActor
@Observable
final class ClipPlayer {
    private(set) var playingFileName: String?

    @ObservationIgnored private var player: AVAudioPlayer?
    @ObservationIgnored private let delegate = PlayerDelegate()

    init() {
        delegate.onFinish = { [weak self] in
            Task { @MainActor in self?.stop() }
        }
    }

    func toggle(_ fileName: String) {
        if playingFileName == fileName {
            stop()
        } else {
            play(fileName)
        }
    }

    /// Starts the clip from the beginning (restarts it if it is already playing).
    func play(_ fileName: String) {
        stop()
        // Switching to playback mode would stop tonight's recording.
        guard !SleepController.shared.isListening else { return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default)
            try session.setActive(true)
            let player = try AVAudioPlayer(contentsOf: ClipStore.url(for: fileName))
            player.delegate = delegate
            player.play()
            self.player = player
            playingFileName = fileName
        } catch {
            print("Klarte ikke å spille av: \(error)")
        }
    }

    func stop() {
        player?.stop()
        player = nil
        playingFileName = nil
    }
}

private final class PlayerDelegate: NSObject, AVAudioPlayerDelegate {
    var onFinish: (() -> Void)?

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        onFinish?()
    }
}
