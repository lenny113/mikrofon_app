import AVFoundation

/// Noe som kan lytte på en lydstrøm og si hvor sannsynlig det er at det er snorking.
///
/// I dag brukes Apples innebygde lydklassifisering (`SoundAnalysisSnoreClassifier`).
/// Vil du senere trene din egen modell (f.eks. med klippene du har merket Ja/Nei),
/// lager du en ny type som følger denne protokollen og bytter den inn i `ListeningEngine`.
protocol SnoreClassifier: AnyObject {
    /// Kalles for hvert analysevindu: tid (sekunder fra start av strømmen) og sikkerhet 0–1.
    var onResult: ((_ time: Double, _ confidence: Double) -> Void)? { get set }

    func start(format: AVAudioFormat) throws
    /// Kalles alltid fra samme serielle kø.
    func analyze(_ buffer: AVAudioPCMBuffer, framePosition: AVAudioFramePosition)
    func stop()
}
