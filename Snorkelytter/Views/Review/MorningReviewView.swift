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
    @State private var queue: [SnoreEvent] = []
    @State private var index = 0
    @State private var didStart = false

    private var current: SnoreEvent? {
        queue.indices.contains(index) ? queue[index] : nil
    }

    var body: some View {
        VStack(spacing: 20) {
            if let event = current {
                clipCard(event)
                answerButtons(for: event)
            } else if didStart {
                finished
            }
        }
        .padding()
        .navigationTitle("Hør snorkingen")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: start)
        .onDisappear { player.stop() }
    }

    private func clipCard(_ event: SnoreEvent) -> some View {
        VStack(spacing: 16) {
            Text("Klipp \(index + 1) av \(queue.count)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            ProgressView(value: Double(index), total: Double(max(queue.count, 1)))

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

            Text("Er dette deg som snorker?")
                .font(.title2.bold())
                .padding(.top, 8)

            Spacer()
        }
    }

    private func answerButtons(for event: SnoreEvent) -> some View {
        VStack(spacing: 12) {
            answerButton(.snoring, color: .green, event: event)
            answerButton(.notSnoring, color: .red, event: event)
            answerButton(.someoneElse, color: .blue, event: event)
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
            Text(queue.isEmpty ? "Ingen klipp å vurdere" : "Ferdig!")
                .font(.title.bold())
            if !queue.isEmpty {
                Text("Du vurderte \(queue.count) klipp.")
                    .foregroundStyle(.secondary)
            }
            Button("Lukk") { dismiss() }
                .buttonStyle(.borderedProminent)
            Spacer()
        }
    }

    private func start() {
        guard !didStart else { return }
        didStart = true
        queue = session.sortedEvents.filter { $0.label == .unreviewed }
        playCurrent()
    }

    private func answer(_ label: ReviewLabel, for event: SnoreEvent) {
        event.label = label
        try? context.save()
        index += 1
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
