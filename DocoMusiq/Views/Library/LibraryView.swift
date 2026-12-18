import SwiftUI

/// Bibliothèque : tous les morceaux importés, avec recherche, tri, import depuis Fichiers ou un lien
/// (avec aperçu), et suppression. Toucher un morceau lance la liste affichée, dans l'ordre affiché.
struct LibraryView: View {
    @Environment(Library.self) private var library
    @Environment(PlayerController.self) private var player
    @State private var searchText = ""
    @State private var isImporting = false
    @State private var isEnteringLink = false
    @State private var link = ""
    @State private var isShowingPreview = false
    @State private var importFailureTitle = ""
    @State private var importFailures: [String] = []
    @State private var isShowingImportFailures = false
    @State private var trackToDelete: Track?
    @State private var isConfirmingDeletion = false
    /// Retenu d'un lancement à l'autre.
    @AppStorage("librarySort") private var trackSort = TrackSort.dateAdded

    private var results: [Track] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        let tracks = trackSort.sorted(library.tracks)
        guard !query.isEmpty else { return tracks }
        return tracks.filter { track in
            [track.title, track.artist, track.album].contains { $0?.localizedStandardContains(query) == true }
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if let progress = library.importProgress {
                    ImportProgressRow(progress: progress)
                        .appRowBackground()
                }
                ForEach(Array(results.enumerated()), id: \.element.id) { index, track in
                    Button {
                        player.play(results, startingAt: index)
                    } label: {
                        TrackRow(track: track)
                    }
                    .swipeActions {
                        Button("Supprimer", systemImage: "trash") {
                            trackToDelete = track
                            isConfirmingDeletion = true
                        }
                        .tint(.red)
                    }
                    .appRowBackground()
                }
            }
            .appBackground()
            .overlay {
                if library.isLoaded && library.tracks.isEmpty && library.importProgress == nil {
                    ContentUnavailableView {
                        Label("Aucune musique", systemImage: "music.note")
                    } description: {
                        Text("Importez des fichiers MP3, WAV, M4A, AAC ou FLAC depuis l'app Fichiers.")
                    } actions: {
                        Button("Importer de la musique") { isImporting = true }
                    }
                } else if !library.tracks.isEmpty && results.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                }
            }
            .searchable(text: $searchText, prompt: "Titres, artistes, albums")
            .navigationTitle("Bibliothèque")
            .toolbar {
                Menu("Trier", systemImage: "arrow.up.arrow.down") {
                    Picker("Trier par", selection: $trackSort) {
                        ForEach(TrackSort.allCases) { Text($0.label).tag($0) }
                    }
                }
                Menu("Importer", systemImage: "plus") {
                    Button("Depuis Fichiers", systemImage: "folder") { isImporting = true }
                    Button("Depuis un lien", systemImage: "link") {
                        link = ""
                        isEnteringLink = true
                    }
                }
                .disabled(!library.isLoaded || library.importProgress != nil)
            }
            .alert("Importer depuis un lien", isPresented: $isEnteringLink) {
                TextField("https://…", text: $link)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                Button("Annuler", role: .cancel) {}
                Button("Aperçu") { isShowingPreview = true }
            } message: {
                Text("Lien direct vers un fichier audio.")
            }
            .sheet(isPresented: $isShowingPreview) {
                LinkPreviewView(link: link) { file in
                    Task { await download(file) }
                }
            }
            .fileImporter(isPresented: $isImporting,
                          allowedContentTypes: MusicImporter.contentTypes,
                          allowsMultipleSelection: true) { result in
                switch result {
                case .success(let urls):
                    Task {
                        let failures = await library.importFiles(urls)
                        showImportFailures(failures)
                    }
                case .failure(let error):
                    showImportFailures([error.localizedDescription])
                }
            }
            .alert(importFailureTitle, isPresented: $isShowingImportFailures) {
                Button("OK") {}
            } message: {
                Text(importFailures.joined(separator: "\n"))
            }
            .confirmationDialog("Supprimer ce morceau ?",
                                isPresented: $isConfirmingDeletion,
                                titleVisibility: .visible,
                                presenting: trackToDelete) { track in
                Button("Supprimer « \(track.title) »", role: .destructive) {
                    player.removeFromQueue(track.id)
                    library.deleteTrack(track.id)
                }
            } message: { _ in
                Text("Il sera aussi retiré des playlists. Le fichier d'origine reste dans Fichiers.")
            }
        }
    }

    /// Pendant le téléchargement, l'écran ne se verrouille pas tout seul : sinon iOS couperait
    /// la connexion au milieu d'un gros fichier.
    private func download(_ file: AudioFilePreview) async {
        UIApplication.shared.isIdleTimerDisabled = true
        let failure = await library.importPreview(file)
        UIApplication.shared.isIdleTimerDisabled = false
        if let failure {
            showImportFailures([failure], title: "Le lien n'a pas été importé")
        }
    }

    private func showImportFailures(_ failures: [String],
                                    title: String = "Certains fichiers n'ont pas été importés") {
        importFailureTitle = title
        importFailures = failures
        isShowingImportFailures = !failures.isEmpty
    }
}
