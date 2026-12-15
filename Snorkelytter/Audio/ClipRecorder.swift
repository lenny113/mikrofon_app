import AVFoundation

/// Holder de siste sekundene med lyd i minnet (bare i RAM, aldri på disk),
/// og skriver et komprimert .m4a-klipp når det oppdages snorking.
///
/// Brukes kun fra `ListeningEngine` sin prosesseringskø.
final class ClipRecorder {
    struct FinishedClip {
        let fileName: String
        let duration: TimeInterval
    }

    private let format: AVAudioFormat
    private let preRollFrames: AVAudioFrameCount

    private var ring: [AVAudioPCMBuffer] = []
    private var ringFrames: AVAudioFrameCount = 0

    private var file: AVAudioFile?
    private var fileName: String?
    private var writtenFrames: AVAudioFramePosition = 0

    var isRecording: Bool { file != nil }

    init(format: AVAudioFormat, preRollSeconds: Double) {
        self.format = format
        self.preRollFrames = AVAudioFrameCount(preRollSeconds * format.sampleRate)
    }

    func append(_ buffer: AVAudioPCMBuffer) {
        if let file {
            do {
                try file.write(from: buffer)
                writtenFrames += AVAudioFramePosition(buffer.frameLength)
            } catch {
                print("Klarte ikke å skrive lyd: \(error)")
            }
            return
        }

        ring.append(buffer)
        ringFrames += buffer.frameLength
        while let first = ring.first, ringFrames - first.frameLength >= preRollFrames {
            ring.removeFirst()
            ringFrames -= first.frameLength
        }
    }

    /// Starter et nytt klipp. Returnerer hvor mange sekunder lyd fra før som er tatt med.
    func startClip() throws -> TimeInterval {
        let name = "\(UUID().uuidString).m4a"
        let settings: [String: Any] = [
            AVFormatIDKey: kAudioFormatMPEG4AAC,
            AVSampleRateKey: format.sampleRate,
            AVNumberOfChannelsKey: format.channelCount,
            AVEncoderAudioQualityKey: AVAudioQuality.medium.rawValue,
        ]
        let newFile = try AVAudioFile(
            forWriting: ClipStore.url(for: name),
            settings: settings,
            commonFormat: format.commonFormat,
            interleaved: format.isInterleaved
        )
        for buffer in ring {
            try newFile.write(from: buffer)
        }
        let preRoll = Double(ringFrames) / format.sampleRate
        writtenFrames = AVAudioFramePosition(ringFrames)
        ring.removeAll()
        ringFrames = 0

        file = newFile
        fileName = name
        return preRoll
    }

    func stopClip() -> FinishedClip? {
        guard file != nil, let fileName else { return nil }
        // Filen lukkes når den slippes.
        file = nil
        self.fileName = nil
        let duration = Double(writtenFrames) / format.sampleRate
        writtenFrames = 0
        return FinishedClip(fileName: fileName, duration: duration)
    }
}
