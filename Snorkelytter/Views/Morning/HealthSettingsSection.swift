import SwiftUI

/// Connect to Apple Health to read sleep (e.g. from a Garmin watch).
struct HealthSettingsSection: View {
    @AppStorage(HealthSleepReader.enabledKey) private var enabled = false
    @State private var message: String?
    @State private var working = false

    var body: some View {
        Section {
            if enabled {
                Label("Koblet til Apple Helse", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                Button("Slutt å lese fra Helse", role: .destructive) { enabled = false }
            } else {
                Button {
                    Task { await connect() }
                } label: {
                    Label("Koble til Apple Helse", systemImage: "heart.text.square")
                }
                .disabled(working)
            }
            if let message {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(.orange)
            }
        } header: {
            Text("Søvn fra Garmin")
        } footer: {
            Text("Appen leser søvntid og søvnfaser fra Apple Helse. Slå på deling i Garmin Connect: Mer → Innstillinger → Tilkoblede apper → Apple Helse → Søvn. Garmins søvnscore deles ikke med Helse, så den kan ikke vises her.")
        }
    }

    private func connect() async {
        working = true
        defer { working = false }
        do {
            try await HealthSleepReader.connect()
            enabled = true
            message = nil
        } catch {
            message = error.localizedDescription
        }
    }
}
