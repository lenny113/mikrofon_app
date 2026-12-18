import SwiftUI

/// "Før du sover": quick Kahoot-style choices (late meal, alcohol, exercise, ...).
/// Can be skipped. Listening has already started while this is shown.
struct EveningFactorsView: View {
    let session: SleepSession
    let onDone: () -> Void

    @Environment(\.modelContext) private var context
    @State private var selected: Set<String> = []

    private let colors: [Color] = [.red, .blue, .orange, .green, .purple, .teal]
    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        VStack(spacing: 20) {
            VStack(spacing: 6) {
                Text("Før du sover")
                    .font(.largeTitle.bold())
                Text("Trykk på det som passer for i kveld.")
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 24)

            ScrollView {
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(Array(SleepFactor.all.enumerated()), id: \.element.id) { index, factor in
                        tile(factor, color: colors[index % colors.count])
                    }
                }
            }

            Button {
                session.factorIDs = selected
                session.factorsAnswered = true
                try? context.save()
                onDone()
            } label: {
                Text(selected.isEmpty ? "Ingen av disse, gå videre" : "Gå videre")
                    .font(.title3.bold())
                    .frame(maxWidth: .infinity, minHeight: 60)
                    .foregroundStyle(.white)
                    .background(Color.indigo.gradient, in: RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)

            Button("Hopp over", action: onDone)
                .foregroundStyle(.secondary)
                .padding(.bottom, 8)
        }
        .padding()
        .foregroundStyle(.white)
    }

    private func tile(_ factor: SleepFactor, color: Color) -> some View {
        let isOn = selected.contains(factor.id)
        return Button {
            if isOn { selected.remove(factor.id) } else { selected.insert(factor.id) }
        } label: {
            VStack(spacing: 10) {
                Image(systemName: isOn ? "checkmark.circle.fill" : factor.symbol)
                    .font(.system(size: 32))
                Text(factor.name)
                    .font(.headline)
            }
            .frame(maxWidth: .infinity, minHeight: 110)
            .foregroundStyle(.white)
            .background(color.gradient.opacity(isOn ? 1 : 0.35), in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.white.opacity(isOn ? 0.9 : 0), lineWidth: 3))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
