import SwiftUI

/// "Lyttet 92 %" (orange when part of the night was missed).
struct CoverageLabel: View {
    let session: SleepSession

    var body: some View {
        if let coverage = session.coverage {
            let low = coverage < ListeningCoverage.warningThreshold || session.endedUnexpectedly
            Label("Lyttet \(Int((coverage * 100).rounded())) %",
                  systemImage: low ? "exclamationmark.triangle.fill" : "checkmark.circle")
                .foregroundStyle(low ? Color.orange : Color.secondary)
        }
    }
}

/// Small icons for the evening factors of a night.
struct FactorIcons: View {
    let session: SleepSession

    var body: some View {
        if !session.factors.isEmpty {
            HStack(spacing: 4) {
                ForEach(session.factors) { factor in
                    Image(systemName: factor.symbol)
                        .accessibilityLabel(factor.name)
                }
            }
        }
    }
}
