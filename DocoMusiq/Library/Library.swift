import Foundation
import Observation
import SwiftUI // move(fromOffsets:toOffset:) et remove(atOffsets:)

/// Les morceaux importés et les playlists. Chaque modification est enregistrée dans library.json.
@MainActor
@Observable
final class Library {
    struct ImportProgress {
        var completed: Int
        let total: Int
    }

    private(set) var tracks: [Track] = []
    private(set) var playlists: [Playlist] = []
    /// Faux tant que library.json n'est pas lu : rien n'est enregistré avant, pour ne pas l'écraser.
    private(set) var isLoaded = false
    /// Avancement de l'import en cours, `nil` en dehors d'un import.
    private(set) var importProgress: ImportProgress?

    private let storage: StorageDirectory
    private let file: JSONFile<LibraryFile>

    init(storage: StorageDirectory) {
        self.storage = storage
        file = JSONFile(url: storage.libraryFile)
    }

    func load() async {
        guard !isLoaded else { return }
        defer { isLoaded = true }
        guard let saved = await file.load() else { return }
        tracks = saved.tracks.map { Track($0, in: storage.music) }
        playlists = saved.playlists
    }

    /// Attend la fin des enregistrements en cours.
    func flush() async {
        await file.flush()
    }

    func playlist(withID id: Playlist.ID) -> Playlist? {
        playlists.first { $0.id == id }
    }

    /// Morceaux de la playlist, dans son ordre. Ignore les identifiants inconnus.
    func tracks(in playlist: Playlist) -> [Track] {
        let tracksByID = Dictionary(uniqueKeysWithValues: tracks.map { ($0.id, $0) })
        return playlist.trackIDs.compactMap { tracksByID[$0] }
    }

    // MARK: - Morceaux

    /// Importe les fichiers un par un : chaque morceau apparaît et est enregistré dès qu'il est prêt.
    /// Renvoie une ligne par fichier refusé.
    func importFiles(_ urls: [URL]) async -> [String] {
        importProgress = ImportProgress(completed: 0, total: urls.count)
        defer { importProgress = nil }
        var failures: [String] = []
        for url in urls {
            do {
                let track = try await MusicImporter.importFile(at: url, into: storage.music)
                tracks.append(track)
                save()
            } catch {
                failures.append("\(url.lastPathComponent) : \(MusicImporter.reason(for: error))")
            }
            importProgress?.completed += 1
        }
        return failures
    }

    /// Télécharge et importe le fichier montré dans l'aperçu d'un lien.
    /// Renvoie la raison de l'échec, ou `nil` si le morceau est ajouté.
    func importPreview(_ file: AudioFilePreview) async -> String? {
        importProgress = ImportProgress(completed: 0, total: 1)
        defer { importProgress = nil }
        do {
            let track = try await LinkImporter.importFile(from: file.url.absoluteString, into: storage.music)
            tracks.append(track)
            save()
            return nil
        } catch {
            return LinkImporter.reason(for: error)
        }
    }

    /// Retire le morceau de la bibliothèque et des playlists, puis efface sa copie dans l'app.
    func deleteTrack(_ id: Track.ID) {
        guard let track = tracks.first(where: { $0.id == id }) else { return }
        tracks.removeAll { $0.id == id }
        for index in playlists.indices {
            playlists[index].trackIDs.removeAll { $0 == id }
        }
        save()
        try? FileManager.default.removeItem(at: track.url)
    }

    // MARK: - Playlists

    @discardableResult
    func createPlaylist(named name: String) -> Playlist {
        let playlist = Playlist(id: UUID(), name: Self.cleanedName(name), trackIDs: [])
        playlists.append(playlist)
        save()
        return playlist
    }

    func renamePlaylist(_ id: Playlist.ID, to name: String) {
        update(id) { $0.name = Self.cleanedName(name) }
    }

    func deletePlaylist(_ id: Playlist.ID) {
        playlists.removeAll { $0.id == id }
        save()
    }

    /// Ajoute à la fin, en ignorant les morceaux déjà présents.
    func add(_ trackIDs: [Track.ID], to id: Playlist.ID) {
        update(id) { playlist in
            for trackID in trackIDs where !playlist.trackIDs.contains(trackID) {
                playlist.trackIDs.append(trackID)
            }
        }
    }

    // Les positions sont celles affichées par `tracks(in:)`, identiques à `trackIDs`
    // tant que chaque morceau supprimé de la bibliothèque l'est aussi des playlists.
    func removeTracks(at offsets: IndexSet, from id: Playlist.ID) {
        update(id) { $0.trackIDs.remove(atOffsets: offsets) }
    }

    func moveTracks(from offsets: IndexSet, to destination: Int, in id: Playlist.ID) {
        update(id) { $0.trackIDs.move(fromOffsets: offsets, toOffset: destination) }
    }

    private func update(_ id: Playlist.ID, _ change: (inout Playlist) -> Void) {
        guard let index = playlists.firstIndex(where: { $0.id == id }) else { return }
        change(&playlists[index])
        save()
    }

    private static func cleanedName(_ name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Nouvelle playlist" : trimmed
    }

    // MARK: - Enregistrement

    private func save() {
        guard isLoaded else { return }
        file.save(LibraryFile(tracks: tracks.map { StoredTrack($0) }, playlists: playlists))
    }
}
