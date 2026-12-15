import SwiftUI

struct TonightView: View {
    @Environment(SleepController.self) private var sleep
    @Environment(ClipPlayer.self) private var player
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 28) {
                    statusText

                    Button(action: toggle) {
                        VStack(spacing: 8) {
                            Image(systemName: sleep.isListening ? "sun.max.fill" : "moon.zzz.fill")
                                .font(.system(size: 54))
                            Text(sleep.isListening ? "Stopp" : "Start søvn")
                                .font(.title2.bold())
                        }
                        .frame(width: 200, height: 200)
                        .foregroundStyle(.white)
                        .background(
                            Circle().fill(sleep.isListening ? Color.orange.gradient : Color.indigo.gradient)
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(sleep.isListening ? "Stopp lytting" : "Start søvn")

                    if sleep.isListening {
                        listeningInfo
                    } else {
                        tips
                    }
                }
                .padding()
                .frame(maxWidth: 600)
                .frame(maxWidth: .infinity)
            }
            .navigationTitle("Snorkelytter")
            .alert("Noe gikk galt", isPresented: .constant(errorMessage != nil)) {
                Button("OK") { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    @ViewBuilder
    private var statusText: some View {
        switch sleep.state {
        case .idle:
            Text("Trykk når du legger deg.")
                .foregroundStyle(.secondary)
        case .listening:
            Label(sleep.isRecordingClip ? "Tar opp snorking …" : "Lytter …",
                  systemImage: sleep.isRecordingClip ? "waveform.circle.fill" : "ear")
                .foregroundStyle(sleep.isRecordingClip ? .red : .green)
                .font(.headline)
        case .interrupted:
            Label("Pause (avbrutt av systemet)", systemImage: "pause.circle")
                .foregroundStyle(.orange)
                .font(.headline)
        case .failed(let message):
            Label(message, systemImage: "exclamationmark.triangle")
                .foregroundStyle(.red)
                .multilineTextAlignment(.center)
        }
    }

    private var listeningInfo: some View {
        VStack(spacing: 16) {
            LevelMeter(level: sleep.level)
                .frame(height: 12)
                .accessibilityLabel("Lydnivå")

            if let session = sleep.currentSession {
                HStack {
                    VStack(alignment: .leading) {
                        Text("Startet").font(.caption).foregroundStyle(.secondary)
                        Text(session.startedAt, style: .time).font(.headline)
                    }
                    Spacer()
                    VStack(alignment: .trailing) {
                        Text("Klipp i natt").font(.caption).foregroundStyle(.secondary)
                        Text("\(sleep.clipsTonight)").font(.headline.monospacedDigit())
                    }
                }
            }

            Text("Du kan låse skjermen. Appen fortsetter å lytte i bakgrunnen.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private var tips: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Legg telefonen på nattbordet, med mikrofonen (bunnen) mot deg.", systemImage: "iphone")
            Label("Sett den gjerne på lading. Lytting hele natten bruker litt strøm.", systemImage: "battery.100.bolt")
            Label("Bare korte klipp rundt snorking lagres, og alt blir på telefonen.", systemImage: "lock.fill")
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private func toggle() {
        if sleep.isListening {
            sleep.stop()
        } else {
            player.stop()
            Task {
                do {
                    try await sleep.start()
                } catch {
                    errorMessage = error.localizedDescription
                }
            }
        }
    }
}

struct LevelMeter: View {
    var level: Float

    var body: some View {
        GeometryReader { geo in
            // Vis nivået logaritmisk, slik øret oppfatter det.
            let db = 20 * log10(max(Double(level), 0.000_01))
            let fraction = min(max((db + 60) / 60, 0), 1)
            ZStack(alignment: .leading) {
                Capsule().fill(.quaternary)
                Capsule()
                    .fill(Color.accentColor.gradient)
                    .frame(width: geo.size.width * fraction)
                    .animation(.linear(duration: 0.2), value: fraction)
            }
        }
    }
}
