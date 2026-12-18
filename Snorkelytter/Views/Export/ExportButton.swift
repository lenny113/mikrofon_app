import SwiftUI
import UIKit

/// Builds the export zip and opens the share sheet.
struct ExportButton: View {
    @Environment(\.modelContext) private var context
    @State private var exportFile: ExportFile?
    @State private var errorMessage: String?

    var body: some View {
        Button {
            do {
                exportFile = ExportFile(url: try ExportBuilder.makeZip(from: context))
            } catch {
                errorMessage = error.localizedDescription
            }
        } label: {
            Label("Eksporter merkede klipp", systemImage: "square.and.arrow.up")
        }
        .sheet(item: $exportFile) { file in
            ShareSheet(items: [file.url])
                .presentationDetents([.medium, .large])
        }
        .alert("Kunne ikke eksportere", isPresented: .constant(errorMessage != nil)) {
            Button("OK") { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
    }
}

private struct ExportFile: Identifiable {
    let url: URL
    var id: URL { url }
}

private struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
