import SwiftUI
import SwiftData

struct TonightView: View {
    @Environment(SleepController.self) private var sleep
    @Environment(ClipPlayer.self) private var player
    @Query(sort: \SleepSession.startedAt, order: .reverse) private var sessions: [SleepSession]
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.modelContext) private var context
    @State private var errorMessage: String?
    @State private var analyzing = false
    /// The night shown in the morning review, if it is open.
    @State private var reviewSession: SleepSession?
    /// Night we already opened automatically while the app was in the foreground,
    /// so closing the review does not make it pop up again right away.
    @State private var autoOpenedNight: PersistentIdentifier?

    /// Latest finished night that still has clips to review, or last night if the
    /// morning question hasn't been answered yet.
    private var nightToReview: SleepSession? {
        guard !sleep.isListening else { return nil }
        if let last = sessions.first(where: { $0.endedAt != nil }),
           !last.restedAnswered,
           let end = last.endedAt, Date.now.timeIntervalSince(end) < 18 * 60 * 60 {
            return last
        }
        return sessions.first { $0.endedAt != nil && $0.unreviewedCount > 0 }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 28) {
                    statusText

                    if analyzing {
                        ProgressView("Analyserer nattens lyder …")
                    }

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

                    if let night = nightToReview {
                        Button {
                            reviewSession = night
                        } label: {
                            Label(night.unreviewedCount > 0 ? "Hør klippene (\(night.unreviewedCount) klipp)" : "Hvor uthvilt er du?",
                                  systemImage: night.unreviewedCount > 0 ? "play.circle.fill" : "sun.horizon.fill")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                    }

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
            .navigationDestination(item: $reviewSession) { night in
                MorningReviewView(session: night)
            }
            .task(id: scenePhase) {
                if scenePhase == .active {
                    await analyzeThenOpenReview()
                } else if scenePhase == .background {
                    autoOpenedNight = nil
                }
            }
            .onChange(of: sleep.isListening) { _, listening in
                // Pressing "Stopp" in the morning goes straight to the review.
                if !listening { Task { await analyzeThenOpenReview() } }
            }
            .fullScreenCover(isPresented: Binding(get: { sleep.isListening }, set: { _ in })) {
                NightModeView()
            }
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
            Label(sleep.isRecordingClip ? "Tar opp lyd …" : "Lytter …",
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
            Label("Bare korte klipp rundt lydene lagres, og alt blir på telefonen.", systemImage: "lock.fill")
            Label("Lås gjerne skjermen, men ikke sveip appen bort i app-oversikten. Da slutter den å lytte.", systemImage: "hand.raised.fill")
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    /// Clips recorded with the screen locked are classified first, so the review
    /// asks the right question.
    private func analyzeThenOpenReview() async {
        guard !sleep.isListening else { return }
        analyzing = true
        await ClipAnalysis.classifyPending(in: context)
        await HealthSleepReader.refreshRecent(in: context)
        analyzing = false
        openReviewIfNeeded()
    }

    /// Opens the morning review by itself when the latest night has unanswered clips.
    private func openReviewIfNeeded() {
        guard scenePhase == .active, reviewSession == nil,
              let night = nightToReview, night.persistentModelID != autoOpenedNight else { return }
        autoOpenedNight = night.persistentModelID
        reviewSession = night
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
