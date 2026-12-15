import SwiftUI

struct SettingsView: View {
    @AppStorage(SleepController.thresholdKey) private var threshold = SleepController.defaultThreshold
    @AppStorage(ClipCleanup.enabledKey) private var autoDeleteRejected = true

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

                Section {
                    Toggle("Slett «Nei»-klipp automatisk", isOn: $autoDeleteRejected)
                } header: {
                    Text("Lagring")
                } footer: {
                    Text("Lyden fra klipp du svarer «Nei» på slettes etter et døgn, så du rekker å angre. Svaret beholdes i statistikken. Skru av hvis du vil ta vare på dem til å trene en egen modell senere.")
                }

                Section {
                    ExportButton()
                } header: {
                    Text("Egen gjenkjenning")
                } footer: {
                    Text("Lager en zip-fil med lyden og svarene dine (labels.csv og labels.json). Den kan brukes til å trene en egen lydmodell. Filen deles bare dit du selv velger.")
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
