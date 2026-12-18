import SwiftUI

/// Night details: how rested you felt, and sleep from Apple Health (Garmin).
struct MorningSection: View {
    @Bindable var session: SleepSession

    var body: some View {
        Section {
            Picker("Hvor uthvilt", selection: Binding(
                get: { session.restedScore },
                set: { session.restedScore = $0; session.restedAnswered = true }
            )) {
                Text("Ikke svart").tag(Int?.none)
                ForEach(RestedQuestionView.options, id: \.score) { option in
                    Text("\(option.score) – \(option.text)").tag(Optional(option.score))
                }
            }

            if let asleep = session.healthAsleepMinutes {
                LabeledContent("Søvn (Apple Helse)", value: minutes(asleep))
                if let deep = session.healthDeepMinutes, deep > 0 {
                    LabeledContent("Dyp søvn", value: minutes(deep))
                }
                if let rem = session.healthREMMinutes, rem > 0 {
                    LabeledContent("REM-søvn", value: minutes(rem))
                }
                if let core = session.healthCoreMinutes, core > 0 {
                    LabeledContent("Lett søvn", value: minutes(core))
                }
                if let awake = session.healthAwakeMinutes, awake > 0 {
                    LabeledContent("Våken", value: minutes(awake))
                }
            }
        } header: {
            Text("Morgen")
        } footer: {
            if let source = session.healthSource {
                Text("Søvndata fra \(source) via Apple Helse.")
            }
        }
        .task {
            if session.healthAsleepMinutes == nil {
                await HealthSleepReader.refresh(session)
            }
        }
    }

    private func minutes(_ value: Double) -> String {
        Duration.seconds(value * 60).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))
    }
}
