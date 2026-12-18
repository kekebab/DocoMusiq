import SwiftUI

/// Liste des playlists : tri, création, suppression (avec confirmation), accès au détail.
struct PlaylistsView: View {
    @Environment(Library.self) private var library
    @State private var isNaming = false
    @State private var draftName = ""
    @State private var playlistToDelete: Playlist?
    @State private var isConfirmingDeletion = false
    /// Retenu d'un lancement à l'autre.
    @AppStorage("playlistSort") private var playlistSort = PlaylistSort.dateCreated

    var body: some View {
        NavigationStack {
            List {
                ForEach(playlistSort.sorted(library.playlists)) { playlist in
                    NavigationLink {
                        PlaylistDetailView(playlistID: playlist.id)
                    } label: {
                        row(for: playlist)
                    }
                    .swipeActions {
                        Button("Supprimer", systemImage: "trash") {
                            playlistToDelete = playlist
                            isConfirmingDeletion = true
                        }
                        .tint(.red)
                    }
                    .appRowBackground()
                }
            }
            .appBackground()
            .overlay {
                if library.isLoaded && library.playlists.isEmpty {
                    ContentUnavailableView {
                        Label("Aucune playlist", systemImage: "music.note.list")
                    } description: {
                        Text("Créez une playlist pour regrouper vos morceaux.")
                    } actions: {
                        Button("Nouvelle playlist") { startNaming() }
                    }
                }
            }
            .navigationTitle("Playlists")
            .toolbar {
                Menu("Trier", systemImage: "arrow.up.arrow.down") {
                    Picker("Trier par", selection: $playlistSort) {
                        ForEach(PlaylistSort.allCases) { Text($0.label).tag($0) }
                    }
                }
                Button("Nouvelle playlist", systemImage: "plus") { startNaming() }
                    .disabled(!library.isLoaded)
            }
            .alert("Nouvelle playlist", isPresented: $isNaming) {
                TextField("Nom", text: $draftName)
                Button("Créer") { library.createPlaylist(named: draftName) }
                Button("Annuler", role: .cancel) {}
            }
            .confirmationDialog("Supprimer cette playlist ?",
                                isPresented: $isConfirmingDeletion,
                                titleVisibility: .visible,
                                presenting: playlistToDelete) { playlist in
                Button("Supprimer « \(playlist.name) »", role: .destructive) {
                    library.deletePlaylist(playlist.id)
                }
            } message: { _ in
                Text("Les morceaux restent dans la bibliothèque.")
            }
        }
    }

    private func row(for playlist: Playlist) -> some View {
        HStack(spacing: 12) {
            TrackArtwork(track: library.tracks(in: playlist).first, side: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(playlist.name)
                    .lineLimit(1)
                Text(countLabel(playlist.trackIDs.count))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func countLabel(_ count: Int) -> String {
        switch count {
        case 0: "Vide"
        case 1: "1 morceau"
        default: "\(count) morceaux"
        }
    }

    private func startNaming() {
        draftName = ""
        isNaming = true
    }
}
