import SwiftUI
import SwiftData

struct HistoryView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \SleepSession.startedAt, order: .reverse) private var sessions: [SleepSession]

    var body: some View {
        NavigationStack {
            Group {
                if sessions.isEmpty {
                    ContentUnavailableView(
                        "Ingen netter ennå",
                        systemImage: "moon.zzz",
                        description: Text("Trykk «Start søvn» når du legger deg.")
                    )
                } else {
                    List {
                        ForEach(sessions) { session in
                            NavigationLink {
                                NightDetailView(session: session)
                            } label: {
                                SessionRow(session: session)
                            }
                        }
                        .onDelete(perform: delete)
                    }
                }
            }
            .navigationTitle("Netter")
        }
    }

    private func delete(at offsets: IndexSet) {
        for index in offsets {
            let session = sessions[index]
            guard session.endedAt != nil else { continue } // Ikke slett natten som pågår.
            session.events.forEach { ClipStore.delete($0.fileName) }
            context.delete(session)
        }
        try? context.save()
    }
}

struct SessionRow: View {
    let session: SleepSession

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(session.startedAt.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                .font(.headline)
            HStack(spacing: 12) {
                Label(Duration.seconds(session.duration).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated)),
                      systemImage: "bed.double")
                CoverageLabel(session: session)
                Label("\(session.events.count) klipp", systemImage: "waveform")
                if session.unreviewedCount > 0 {
                    Label("\(session.unreviewedCount) nye", systemImage: "questionmark.circle")
                        .foregroundStyle(.orange)
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            HStack(spacing: 12) {
                RestedLabel(score: session.restedScore)
                    .foregroundStyle(.secondary)
                FactorIcons(session: session)
                    .foregroundStyle(.tint)
            }
            .font(.caption)
        }
        .padding(.vertical, 2)
    }
}
