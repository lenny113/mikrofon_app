import SwiftUI
import SwiftData

struct NightDetailView: View {
    let session: SleepSession
    @Environment(SleepController.self) private var sleep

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
                if let listened = session.listenedSeconds {
                    LabeledContent {
                        Text(Duration.seconds(listened).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated)))
                    } label: {
                        CoverageLabel(session: session)
                    }
                }
            } footer: {
                VStack(alignment: .leading, spacing: 6) {
                    if session.endedUnexpectedly {
                        Text("Appen ble lukket før du trykket Stopp\(session.lastHeartbeat.map { ", rundt kl. \($0.formatted(date: .omitted, time: .shortened))" } ?? ""). Natten mangler etter det.")
                            .foregroundStyle(.orange)
                    }
                    Text("Snorketiden teller klipp du har svart «Ja» på, og klipp du ikke har vurdert ennå.")
                }
            }

            MorningSection(session: session)

            FactorsSection(session: session)

            // Playing audio switches the audio mode, which would stop tonight's
            // recording, so the review is hidden while the app is listening.
            if session.unreviewedCount > 0 && !sleep.isListening {
                Section {
                    NavigationLink {
                        MorningReviewView(session: session)
                    } label: {
                        Label("Hør klippene (\(session.unreviewedCount) klipp)", systemImage: "play.circle.fill")
                            .font(.headline)
                    }
                }
            }

            Section("Klipp") {
                if session.events.isEmpty {
                    Text("Ingen lyder oppdaget denne natten.")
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
                .disabled(sleep.isListening || !event.hasAudio)
                .accessibilityLabel(isPlaying ? "Stopp avspilling" : "Spill av klipp")

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(event.startedAt, style: .time)
                        Label(event.category.name, systemImage: event.category.symbol)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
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

            Text(event.category.question)
                .font(.subheadline)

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

            if event.label == .notSnoring {
                Picker("Hva var det?", selection: Binding(
                    get: { event.correctedSound },
                    set: { event.correctedSound = $0 }
                )) {
                    Text("Vet ikke").tag(String?.none)
                    ForEach(SoundCategory.all.filter { $0.id != event.detectedSound }) { category in
                        Label(category.name, systemImage: category.symbol).tag(Optional(category.id))
                    }
                }
                .font(.subheadline)
            }

            if !event.hasAudio {
                Text("Lyden er slettet (svart «Nei»). Svaret er tatt vare på.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            } else if sleep.isListening {
                Text("Stopp lyttingen for å spille av.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}
