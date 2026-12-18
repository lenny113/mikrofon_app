import SwiftUI

struct SettingsView: View {
    @AppStorage(SleepController.thresholdKey) private var threshold = SleepController.defaultThreshold
    @AppStorage(ClipCleanup.enabledKey) private var autoDeleteRejected = true
    @AppStorage(ScreenDimmer.enabledKey) private var dimScreen = true
    @AppStorage(SoundCategory.enabledKey) private var enabledSounds =
        SoundCategory.defaultEnabledIDs.sorted().joined(separator: ",")

    private func isEnabled(_ category: SoundCategory) -> Binding<Bool> {
        Binding {
            enabledSounds.split(separator: ",").contains(Substring(category.id))
        } set: { on in
            var ids = Set(enabledSounds.split(separator: ",").map(String.init))
            if on { ids.insert(category.id) } else { ids.remove(category.id) }
            enabledSounds = ids.sorted().joined(separator: ",")
        }
    }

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
                    Text("Hvor sikker appen må være før den lagrer et klipp. Lavere verdi gir flere klipp (også flere feil). Gjelder fra neste gang du starter.")
                }

                Section {
                    ForEach(SoundCategory.detectable) { category in
                        Toggle(isOn: isEnabled(category)) {
                            Label(category.name, systemImage: category.symbol)
                        }
                    }
                } header: {
                    Text("Lytt etter")
                } footer: {
                    Text("Lydene appen tar opp klipp av. Er ingen valgt, lytter den etter snorking. Gjelder fra neste gang du starter.")
                }

                Section {
                    Toggle("Demp lysstyrken om natten", isOn: $dimScreen)
                } header: {
                    Text("Nattskjerm")
                } footer: {
                    Text("Skjermen blir nesten svart mens appen lytter, og lysstyrken settes tilbake når du stopper. Du kan også bare låse telefonen. Appen lytter videre så lenge du ikke sveiper den bort.")
                }

                HealthSettingsSection()

                Section {
                    Toggle("Slett «Nei»-klipp automatisk", isOn: $autoDeleteRejected)
                } header: {
                    Text("Lagring")
                } footer: {
                    Text("Lyden fra klipp du svarer «Nei» på (uten å velge en annen lydtype, eller med «Støy / annet») slettes etter et døgn, så du rekker å angre. Svaret beholdes i statistikken. Skru av hvis du vil ta vare på all lyd til trening.")
                }

                Section {
                    ExportButton()
                } header: {
                    Text("Egen gjenkjenning")
                } footer: {
                    Text("Lager en zip-fil med lyden og svarene dine (labels.csv og labels.json) til å trene en egen lydmodell. Den lagres også i Filer-appen under På min iPhone → Snorkelytter, og kan hentes med kabel fra PC-en. Ingenting sendes noe sted før du selv velger det.")
                }

                Section("Personvern") {
                    Label("Lyden analyseres bare på telefonen.", systemImage: "iphone")
                    Label("Bare korte klipp rundt lydene lagres.", systemImage: "waveform")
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
