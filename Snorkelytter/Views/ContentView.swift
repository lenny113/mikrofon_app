import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            TonightView()
                .tabItem { Label("I natt", systemImage: "moon.zzz.fill") }
            HistoryView()
                .tabItem { Label("Netter", systemImage: "list.bullet.rectangle") }
            StatsView()
                .tabItem { Label("Statistikk", systemImage: "chart.bar.fill") }
            SettingsView()
                .tabItem { Label("Innstillinger", systemImage: "gearshape") }
        }
    }
}
