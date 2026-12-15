import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            TonightView()
                .tabItem { Label("I natt", systemImage: "moon.zzz.fill") }
            HistoryView()
                .tabItem { Label("Netter", systemImage: "list.bullet.rectangle") }
            SettingsView()
                .tabItem { Label("Innstillinger", systemImage: "gearshape") }
        }
    }
}
