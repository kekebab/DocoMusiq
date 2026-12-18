import SwiftUI

/// Contenu d'une playlist : lecture, ajout, réorganisation, retrait, renommage.
struct PlaylistDetailView: View {
    let playlistID: Playlist.ID
    @Environment(Library.self) private var library
    @Environment(PlayerController.self) private var player
    @State private var isAddingTracks = false
    @State private var isRenaming = false
    @State private var draftName = ""

    var body: some View {
        if let playlist = library.playlist(withID: playlistID) {
            content(for: playlist)
        } else {
            ContentUnavailableView("Playlist supprimée", systemImage: "music.note.list")
        }
    }

    private func content(for playlist: Playlist) -> some View {
        let tracks = library.tracks(in: playlist)
        return List {
            if !tracks.isEmpty {
                Section {
                    Button {
                        player.play(tracks, startingAt: 0)
                    } label: {
                        Label("Lire", systemImage: "play.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                }
            }
            Section {
                ForEach(Array(tracks.enumerated()), id: \.element.id) { index, track in
                    Button {
                        player.play(tracks, startingAt: index)
                    } label: {
                        TrackRow(track: track)
                    }
                    .appRowBackground()
                }
                .onDelete { library.removeTracks(at: $0, from: playlistID) }
                .onMove { library.moveTracks(from: $0, to: $1, in: playlistID) }
            }
        }
        .appBackground()
        .overlay {
            if tracks.isEmpty {
                ContentUnavailableView {
                    Label("Playlist vide", systemImage: "music.note")
                } actions: {
                    Button("Ajouter des morceaux") { isAddingTracks = true }
                }
            }
        }
        .navigationTitle(playlist.name)
        .toolbar {
            if !tracks.isEmpty {
                EditButton()
            }
            Menu("Options", systemImage: "ellipsis") {
                Button("Ajouter des morceaux", systemImage: "plus") { isAddingTracks = true }
                Button("Renommer", systemImage: "pencil") {
                    draftName = playlist.name
                    isRenaming = true
                }
            }
        }
        .sheet(isPresented: $isAddingTracks) {
            TrackPickerView(excluding: Set(playlist.trackIDs)) { trackIDs in
                library.add(trackIDs, to: playlistID)
            }
        }
        .alert("Renommer la playlist", isPresented: $isRenaming) {
            TextField("Nom", text: $draftName)
            Button("Renommer") { library.renamePlaylist(playlistID, to: draftName) }
            Button("Annuler", role: .cancel) {}
        }
    }
}
