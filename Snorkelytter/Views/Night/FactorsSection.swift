import SwiftUI

/// Evening factors for a night, editable afterwards (e.g. if they were skipped).
struct FactorsSection: View {
    @Bindable var session: SleepSession

    var body: some View {
        Section {
            ForEach(SleepFactor.all) { factor in
                Toggle(isOn: binding(for: factor)) {
                    Label(factor.name, systemImage: factor.symbol)
                }
            }
        } header: {
            Text("Før du sov")
        } footer: {
            if !session.factorsAnswered {
                Text("Hoppet over. Velg nå hvis du husker det, så teller natten med i statistikken.")
            }
        }
    }

    private func binding(for factor: SleepFactor) -> Binding<Bool> {
        Binding {
            session.factorIDs.contains(factor.id)
        } set: { on in
            var ids = session.factorIDs
            if on { ids.insert(factor.id) } else { ids.remove(factor.id) }
            session.factorIDs = ids
            session.factorsAnswered = true
        }
    }
}
