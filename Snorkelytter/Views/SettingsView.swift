import SwiftUI

struct SettingsView: View {
    @AppStorage(SleepController.thresholdKey) private var threshold = SleepController.defaultThreshold

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading) {
                        Text("Følsomhet: \(Int((threshold * 100).rounded())) %")
                        Slider(value: $threshold, in: 0.2...0.9, step: 0.05) {
                            Text("Følsomhet")
                        } minimumValueLabel: {
                            Text("Mer")
                        } maximumValueLabel: {
                            Text("Mindre")
                        }
                    }
                } header: {
                    Text("Gjenkjenning")
                } footer: {
                    Text("Hvor sikker appen må være før den lagrer et klipp. Lavere verdi gir flere klipp (også mer som ikke er snorking). Gjelder fra neste gang du starter.")
                }

                Section("Personvern") {
                    Label("Lyden analyseres bare på telefonen.", systemImage: "iphone")
                    Label("Bare korte klipp rundt snorking lagres.", systemImage: "waveform")
                    Label("Ingenting sendes på nett.", systemImage: "wifi.slash")
                }
                .font(.callout)

                Section("Batteri") {
                    Text("Appen bruker Apples innebygde lydgjenkjenning, som er laget for å gå hele tiden. Regn likevel med en del strømbruk gjennom natten. Lading på nattbordet anbefales.")
                        .font(.callout)
                }

                Section {
                    LabeledContent("Versjon", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–")
                }
            }
            .navigationTitle("Innstillinger")
        }
    }
}
