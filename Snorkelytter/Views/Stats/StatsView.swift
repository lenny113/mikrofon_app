import SwiftUI
import SwiftData
import Charts

/// Minutes of snoring per night, and whether it is getting better or worse.
struct StatsView: View {
    @Query(sort: \SleepSession.startedAt) private var sessions: [SleepSession]

    /// Finished nights, last 30.
    private var nights: [NightSummary] {
        sessions
            .filter { $0.endedAt != nil }
            .suffix(30)
            .map { NightSummary(date: $0.startedAt, snoreMinutes: $0.likelySnoreSeconds / 60) }
    }

    var body: some View {
        NavigationStack {
            Group {
                if nights.isEmpty {
                    ContentUnavailableView(
                        "Ingen netter ennå",
                        systemImage: "chart.bar",
                        description: Text("Statistikken dukker opp etter første natt.")
                    )
                } else {
                    List {
                        Section {
                            chart
                                .frame(height: 220)
                                .padding(.vertical, 8)
                        } header: {
                            Text("Minutter snorking per natt")
                        } footer: {
                            Text("Teller klipp du har svart «Ja» på, og klipp du ikke har vurdert ennå.")
                        }

                        Section("Utvikling") {
                            Label(NightStats.trend(nights).text, systemImage: trendSymbol)
                            LabeledContent("Snitt per natt",
                                           value: "\(Int(NightStats.average(nights).rounded())) min")
                            LabeledContent("Antall netter", value: "\(nights.count)")
                        }
                    }
                }
            }
            .navigationTitle("Statistikk")
        }
    }

    private var chart: some View {
        Chart(nights) { night in
            BarMark(
                x: .value("Natt", night.date, unit: .day),
                y: .value("Minutter", night.snoreMinutes)
            )
            .foregroundStyle(Color.accentColor.gradient)
            .cornerRadius(4)
        }
        .chartYAxisLabel("min")
        .accessibilityLabel("Søylediagram over minutter snorking per natt")
    }

    private var trendSymbol: String {
        switch NightStats.trend(nights) {
        case .better: "arrow.down.right.circle.fill"
        case .worse: "arrow.up.right.circle.fill"
        case .unchanged: "equal.circle.fill"
        case .notEnoughData: "hourglass"
        }
    }
}
