import SwiftUI

/// Sélection multiple des morceaux à ajouter à une playlist.
struct TrackPickerView: View {
    let excluding: Set<Track.ID>
    let onAdd: ([Track.ID]) -> Void
    @Environment(Library.self) private var library
    @Environment(\.dismiss) private var dismiss
    @State private var selection = Set<Track.ID>()

    private var candidates: [Track] {
        library.tracks.filter { !excluding.contains($0.id) }
    }

    var body: some View {
        NavigationStack {
            List(candidates, selection: $selection) { track in
                TrackRow(track: track)
            }
            .environment(\.editMode, .constant(.active))
            .overlay {
                if candidates.isEmpty {
                    ContentUnavailableView("Tous les morceaux y sont déjà", systemImage: "checkmark.circle")
                }
            }
            .navigationTitle("Ajouter des morceaux")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Ajouter") {
                        // Dans l'ordre de la bibliothèque, pas dans l'ordre des touchers.
                        onAdd(candidates.map(\.id).filter { selection.contains($0) })
                        dismiss()
                    }
                    .disabled(selection.isEmpty)
                }
            }
        }
    }
}
