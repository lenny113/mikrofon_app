import SwiftUI
import SwiftData

struct NightDetailView: View {
    let session: SleepSession

    var body: some View {
        List {
            Section {
                LabeledContent("Lagt seg", value: session.startedAt.formatted(date: .omitted, time: .shortened))
                if let end = session.endedAt {
                    LabeledContent("Stått opp", value: end.formatted(date: .omitted, time: .shortened))
                }
                LabeledContent("Snorking (ca.)",
                               value: Duration.seconds(session.likelySnoreSeconds)
                                   .formatted(.units(allowed: [.hours, .minutes, .seconds], width: .abbreviated)))
            } footer: {
                Text("Snorketiden teller klipp du har svart «Ja» på, og klipp du ikke har vurdert ennå.")
            }

            if session.unreviewedCount > 0 {
                Section {
                    NavigationLink {
                        MorningReviewView(session: session)
                    } label: {
                        Label("Hør snorkingen (\(session.unreviewedCount) klipp)", systemImage: "play.circle.fill")
                            .font(.headline)
                    }
                }
            }

            Section("Er dette snorking?") {
                if session.events.isEmpty {
                    Text("Ingen snorking oppdaget denne natten.")
                        .foregroundStyle(.secondary)
                }
                ForEach(session.sortedEvents) { event in
                    EventReviewRow(event: event)
                }
            }
        }
        .navigationTitle(session.startedAt.formatted(.dateTime.day().month(.abbreviated)))
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct EventReviewRow: View {
    let event: SnoreEvent
    @Environment(ClipPlayer.self) private var player
    @Environment(SleepController.self) private var sleep

    private var isPlaying: Bool { player.playingFileName == event.fileName }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Button {
                    player.toggle(event.fileName)
                } label: {
                    Image(systemName: isPlaying ? "stop.circle.fill" : "play.circle.fill")
                        .font(.largeTitle)
                }
                .buttonStyle(.borderless)
                .disabled(sleep.isListening)
                .accessibilityLabel(isPlaying ? "Stopp avspilling" : "Spill av klipp")

                VStack(alignment: .leading, spacing: 2) {
                    Text(event.startedAt, style: .time)
                        .font(.headline)
                    Text("\(Int(event.duration.rounded())) sek · \(Int((event.peakConfidence * 100).rounded())) % sikker")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if event.label != .unreviewed {
                    Image(systemName: event.label.symbol)
                        .foregroundStyle(.tint)
                        .accessibilityLabel(event.label.title)
                }
            }

            HStack {
                ForEach(ReviewLabel.choices) { choice in
                    Button(choice.title) {
                        event.label = (event.label == choice) ? .unreviewed : choice
                    }
                    .buttonStyle(.bordered)
                    .tint(event.label == choice ? .accentColor : .secondary)
                    .frame(maxWidth: .infinity)
                }
            }
            .controlSize(.small)

            if sleep.isListening {
                Text("Stopp lyttingen for å spille av.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}
