import SwiftUI

/// "Hvor uthvilt er du?" 1–5, Kahoot style. Can be skipped.
struct RestedQuestionView: View {
    let session: SleepSession
    let onDone: () -> Void

    @Environment(\.modelContext) private var context

    static let options: [(score: Int, text: String, color: Color)] = [
        (1, "Helt utslitt", .red),
        (2, "Trøtt", .orange),
        (3, "Helt ok", .yellow),
        (4, "Uthvilt", .mint),
        (5, "Veldig uthvilt", .green),
    ]

    var body: some View {
        VStack(spacing: 16) {
            VStack(spacing: 6) {
                Text("God morgen!")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("Hvor uthvilt er du?")
                    .font(.largeTitle.bold())
                    .multilineTextAlignment(.center)
            }
            .padding(.top, 16)

            Spacer(minLength: 0)

            ForEach(Self.options, id: \.score) { option in
                Button {
                    answer(option.score)
                } label: {
                    HStack {
                        Text("\(option.score)")
                            .font(.title.bold())
                            .frame(width: 44)
                        Text(option.text)
                            .font(.title3.bold())
                        Spacer()
                    }
                    .padding(.horizontal)
                    .frame(maxWidth: .infinity, minHeight: 58)
                    .foregroundStyle(.white)
                    .background(option.color.gradient, in: RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(option.score) av 5, \(option.text)")
            }

            Spacer(minLength: 0)

            Button("Hopp over") { answer(nil) }
                .foregroundStyle(.secondary)
        }
        .padding()
    }

    private func answer(_ score: Int?) {
        session.restedScore = score
        session.restedAnswered = true
        try? context.save()
        onDone()
    }
}

/// Small "😴 3/5" style label for lists.
struct RestedLabel: View {
    let score: Int?

    var body: some View {
        if let score {
            Label("Uthvilt \(score)/5", systemImage: "sun.horizon.fill")
        }
    }
}
