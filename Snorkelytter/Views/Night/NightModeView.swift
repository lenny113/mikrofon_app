import SwiftUI

/// Almost black screen shown while listening. Dims the brightness, and asks the
/// evening questions first (unless they were answered or skipped).
struct NightModeView: View {
    @Environment(SleepController.self) private var sleep
    @Environment(\.scenePhase) private var scenePhase
    @State private var showFactors = true

    /// Dim red: easiest on the eyes in the dark, and keeps the screen almost black.
    private let dimText = Color(red: 0.55, green: 0.12, blue: 0.1).opacity(0.7)

    private var asksFactors: Bool {
        guard showFactors, let session = sleep.currentSession else { return false }
        return !session.factorsAnswered
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if asksFactors, let session = sleep.currentSession {
                EveningFactorsView(session: session) { showFactors = false }
                    .transition(.opacity)
            } else {
                nightScreen
                    .transition(.opacity)
            }
        }
        .preferredColorScheme(.dark)
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .animation(.easeInOut, value: asksFactors)
        .onAppear { if !asksFactors { ScreenDimmer.dim() } }
        .onChange(of: asksFactors) { _, asking in if !asking { ScreenDimmer.dim() } }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                if !asksFactors { ScreenDimmer.dim() }
            } else {
                ScreenDimmer.restore()
            }
        }
        .onDisappear { ScreenDimmer.restore() }
    }

    private var nightScreen: some View {
        VStack(spacing: 24) {
            Spacer()

            TimelineView(.everyMinute) { context in
                Text(context.date, format: .dateTime.hour().minute())
                    .font(.system(size: 88, weight: .thin, design: .rounded))
                    .monospacedDigit()
            }

            status

            Spacer()

            VStack(alignment: .leading, spacing: 10) {
                Label("La appen stå på hele natten.", systemImage: "moon.zzz.fill")
                Label("Du kan låse telefonen med sideknappen. Den lytter videre.", systemImage: "lock.fill")
                Label("Ikke sveip appen bort. Da stopper opptaket.", systemImage: "xmark.app.fill")
            }
            .font(.callout)

            StopHoldButton { sleep.stop() }
                .padding(.bottom, 24)
        }
        .foregroundStyle(dimText)
        .padding()
    }

    @ViewBuilder
    private var status: some View {
        switch sleep.state {
        case .interrupted:
            Label("Pause (avbrutt av systemet)", systemImage: "pause.circle")
        default:
            Label(sleep.isRecordingClip ? "Tar opp lyd" : "Lytter · \(sleep.clipsTonight) klipp",
                  systemImage: sleep.isRecordingClip ? "waveform" : "ear")
        }
    }
}

/// Stop button that must be held for a moment, so it isn't pressed by accident in the dark.
private struct StopHoldButton: View {
    let action: () -> Void
    @State private var holding = false

    var body: some View {
        Text(holding ? "Slipp ikke …" : "Hold for å stoppe")
            .font(.headline)
            .frame(width: 220, height: 56)
            .background(Capsule().strokeBorder(Color.white.opacity(holding ? 0.5 : 0.2), lineWidth: 1.5))
            .contentShape(Capsule())
            .onLongPressGesture(minimumDuration: 1.0) {
                action()
            } onPressingChanged: { pressing in
                holding = pressing
            }
            .accessibilityElement()
            .accessibilityLabel("Stopp lytting")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { action() }
    }
}
