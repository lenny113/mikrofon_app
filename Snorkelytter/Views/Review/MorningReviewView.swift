import SwiftUI
import SwiftData

/// Kahoot-style morning review: plays one clip at a time and shows
/// big colored answer buttons. Only clips not yet reviewed are included.
struct MorningReviewView: View {
    let session: SleepSession

    @Environment(ClipPlayer.self) private var player
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    /// Snapshot taken when the view appears, so the queue does not
    /// change under our feet while answers are saved.
    @State private var queue = ReviewQueue<SnoreEvent>(items: [])
    @State private var didStart = false
    /// True after "Nei": we ask what the sound really was before moving on.
    @State private var askingWhatItWas = false
    /// The morning question is shown first, once per night.
    @State private var askingRested = false

    private var current: SnoreEvent? { queue.current }

    var body: some View {
        VStack(spacing: 20) {
            if askingRested {
                RestedQuestionView(session: session) {
                    askingRested = false
                    playCurrent()
                }
            } else if let event = current {
                clipCard(event)
                answerButtons(for: event)
            } else if didStart {
                finished
            }
        }
        .padding()
        .navigationTitle(askingRested ? "" : "Hør klippene")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: undo) {
                    Label("Angre", systemImage: "arrow.uturn.backward")
                }
                .disabled(!queue.canUndo && !askingWhatItWas)
                .accessibilityHint("Går tilbake til forrige klipp og fjerner svaret")
            }
        }
        .onAppear(perform: start)
        .onDisappear { player.stop() }
    }

    private func clipCard(_ event: SnoreEvent) -> some View {
        VStack(spacing: 16) {
            Text("Klipp \(queue.position) av \(queue.items.count)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            ProgressView(value: Double(queue.index), total: Double(max(queue.items.count, 1)))

            Spacer()

            Text(event.startedAt, style: .time)
                .font(.system(size: 48, weight: .bold, design: .rounded))
            Text("\(Int(event.duration.rounded())) sek · \(Int((event.peakConfidence * 100).rounded())) % sikker")
                .foregroundStyle(.secondary)

            Button {
                player.toggle(event.fileName)
            } label: {
                Label(player.playingFileName == event.fileName ? "Stopp" : "Spill av igjen",
                      systemImage: player.playingFileName == event.fileName ? "stop.circle.fill" : "play.circle.fill")
                    .font(.title3)
            }
            .buttonStyle(.bordered)

            Text(askingWhatItWas ? "Hva var det?" : event.category.question)
                .font(.title2.bold())
                .padding(.top, 8)

            Spacer()
        }
    }

    @ViewBuilder
    private func answerButtons(for event: SnoreEvent) -> some View {
        if askingWhatItWas {
            correctionButtons(for: event)
        } else {
            VStack(spacing: 12) {
                answerButton(.snoring, color: .green, event: event)
                answerButton(.notSnoring, color: .red, event: event)
                answerButton(.someoneElse, color: .blue, event: event)
            }
        }
    }

    /// Lets the user say which sound it really was. This is what turns the
    /// answers into training data for more sound types.
    private func correctionButtons(for event: SnoreEvent) -> some View {
        let options = SoundCategory.all.filter { $0.id != event.detectedSound }
        return VStack(spacing: 12) {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(options) { category in
                    Button {
                        correct(event, to: category.id)
                    } label: {
                        Label(category.name, systemImage: category.symbol)
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 56)
                            .foregroundStyle(.white)
                            .background(Color.purple.gradient, in: RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                }
            }
            Button("Vet ikke") { correct(event, to: nil) }
                .buttonStyle(.bordered)
        }
    }

    private func answerButton(_ label: ReviewLabel, color: Color, event: SnoreEvent) -> some View {
        Button {
            answer(label, for: event)
        } label: {
            Label(label.title, systemImage: label.symbol)
                .font(.title2.bold())
                .frame(maxWidth: .infinity, minHeight: 64)
                .foregroundStyle(.white)
                .background(color.gradient, in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }

    private var finished: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 64))
                .foregroundStyle(.green)
            Text(queue.items.isEmpty ? "Ingen klipp å høre på i dag" : "Ferdig!")
                .font(.title.bold())
            if !queue.items.isEmpty {
                Text("Du vurderte \(queue.items.count) klipp.")
                    .foregroundStyle(.secondary)
            }
            if queue.canUndo {
                Button("Angre siste svar", systemImage: "arrow.uturn.backward", action: undo)
                    .buttonStyle(.bordered)
            }
            Button("Lukk") { dismiss() }
                .buttonStyle(.borderedProminent)
            Spacer()
        }
    }

    private func start() {
        guard !didStart else { return }
        didStart = true
        queue = ReviewQueue(items: session.sortedEvents.filter { $0.label == .unreviewed && $0.hasAudio && $0.detectedSound != SoundCategory.unclassified.id })
        askingRested = !session.restedAnswered
        if !askingRested { playCurrent() }
    }

    private func answer(_ label: ReviewLabel, for event: SnoreEvent) {
        event.label = label
        try? context.save()
        if label == .notSnoring {
            askingWhatItWas = true
            return
        }
        queue.advance()
        playCurrent()
    }

    private func correct(_ event: SnoreEvent, to sound: String?) {
        event.correctedSound = sound
        try? context.save()
        askingWhatItWas = false
        queue.advance()
        playCurrent()
    }

    private func undo() {
        if askingWhatItWas, let event = current {
            // Undo the "Nei" on the clip we are still looking at.
            askingWhatItWas = false
            event.label = .unreviewed
            try? context.save()
            return
        }
        guard let event = queue.undo() else { return }
        event.label = .unreviewed
        try? context.save()
        playCurrent()
    }

    private func playCurrent() {
        if let event = current {
            player.play(event.fileName)
        } else {
            player.stop()
        }
    }
}
