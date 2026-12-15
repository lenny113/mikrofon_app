import AVFoundation

/// Listens to an audio stream and reports, for each analysis window, which of
/// the categories it is listening for is most likely, and how sure it is.
///
/// Today `AppleSoundClassifier` (Apple's built-in model) is used. A custom model,
/// trained on clips the user has labeled, becomes a new type conforming to this
/// protocol and is swapped in in `ListeningEngine`.
protocol SoundClassifier: AnyObject {
    /// Called for every analysis window: time (seconds since stream start),
    /// confidence 0–1 and the `SoundCategory` id with the highest confidence.
    var onResult: ((_ time: Double, _ confidence: Double, _ sound: String) -> Void)? { get set }

    func start(format: AVAudioFormat) throws
    /// Always called from the same serial queue.
    func analyze(_ buffer: AVAudioPCMBuffer, framePosition: AVAudioFramePosition)
    func stop()
}
