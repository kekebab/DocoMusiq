import SwiftUI

/// Avancement de l'import en cours, en ligne de liste.
struct ImportProgressRow: View {
    let progress: Library.ImportProgress

    var body: some View {
        ProgressView(value: Double(progress.completed), total: Double(progress.total)) {
            Text("Importation…")
        } currentValueLabel: {
            Text("\(progress.completed) sur \(progress.total)")
        }
    }
}
