import SwiftUI
import SwiftData
import Charts

/// Minutes of snoring per night, and whether it is getting better or worse.
struct StatsView: View {
    @Query(sort: \SleepSession.startedAt) private var sessions: [SleepSession]

    /// Finished nights where the app listened at least half the night, last 30.
    /// Nights with little coverage would make snoring look lower than it was.
    private var nights: [NightSummary] {
        sessions
            .filter { $0.endedAt != nil && ($0.coverage ?? 1) >= 0.5 }
            .suffix(30)
            .map {
                NightSummary(
                    date: $0.startedAt,
                    snoreMinutes: $0.likelySnoreSeconds / 60,
                    factors: $0.factorIDs,
                    factorsAnswered: $0.factorsAnswered,
                    rested: $0.restedScore
                )
            }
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
                            Text("Teller klipp du har svart «Ja» på, og klipp du ikke har vurdert ennå. Netter der appen lyttet mindre enn halve natten er ikke med.")
                        }

                        Section("Utvikling") {
                            Label(NightStats.trend(nights).text, systemImage: trendSymbol)
                            LabeledContent("Snitt per natt",
                                           value: "\(Int(NightStats.average(nights).rounded())) min")
                            LabeledContent("Antall netter", value: "\(nights.count)")
                        }

                        restedSection

                        factorSection
                    }
                }
            }
            .navigationTitle("Statistikk")
        }
    }

    @ViewBuilder
    private var restedSection: some View {
        if let average = NightStats.averageRested(nights) {
            Section {
                LabeledContent("Snitt uthvilt", value: String(format: "%.1f av 5", average))
                if let comparison = NightStats.restedBySnoring(nights) {
                    LabeledContent("Netter med lite snorking", value: String(format: "%.1f", comparison.lessSnoring))
                    LabeledContent("Netter med mye snorking", value: String(format: "%.1f", comparison.moreSnoring))
                }
            } header: {
                Text("Hvor uthvilt")
            } footer: {
                Text(NightStats.restedBySnoring(nights) == nil
                     ? "Svar på morgenspørsmålet minst \(NightStats.minimumNights) morgener for å se om snorking henger sammen med hvor uthvilt du er."
                     : "Nettene er delt i to like store grupper etter hvor mye du snorket.")
            }
        }
    }

    @ViewBuilder
    private var factorSection: some View {
        let effects = NightStats.factorEffects(nights)
        Section {
            if effects.isEmpty {
                Text("Svar på «Før du sover» noen kvelder, så ser du her om for eksempel alkohol eller sent måltid gir mer snorking.")
                    .foregroundStyle(.secondary)
            }
            ForEach(effects) { effect in
                let factor = SleepFactor.named(effect.factorID)
                VStack(alignment: .leading, spacing: 4) {
                    Label(factor.name, systemImage: factor.symbol)
                        .font(.headline)
                    Text("\(Int(effect.withAverage.rounded())) min snorking med (\(effect.withCount) netter), \(Int(effect.withoutAverage.rounded())) min uten (\(effect.withoutCount) netter)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        } header: {
            Text("Før du sov")
        } footer: {
            if !effects.isEmpty {
                Text("Få netter gir usikre tall. Det blir tydeligere jo flere netter du har.")
            }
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
