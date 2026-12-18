import Foundation
import Testing
@testable import DocoMusiq

@MainActor
struct LibraryTests {
    /// Dossier vide, différent pour chaque test.
    private let storage = StorageDirectory(
        root: URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory))

    @Test("Nom de playlist : espaces retirés, nom par défaut si vide")
    func playlistNames() {
        let library = Library(storage: storage)
        let named = library.createPlaylist(named: "  Soirée  ")
        let unnamed = library.createPlaylist(named: "   ")
        #expect(named.name == "Soirée")
        #expect(unnamed.name == "Nouvelle playlist")
    }

    @Test("Ajout sans doublon dans l'ordre, puis déplacement et retrait")
    func editPlaylist() async throws {
        let library = try await libraryWithTestTracks()
        let tracks = library.tracks
        let id = library.createPlaylist(named: "Test").id

        library.add([tracks[2].id, tracks[0].id, tracks[2].id], to: id)
        var playlist = try #require(library.playlist(withID: id))
        #expect(library.tracks(in: playlist) == [tracks[2], tracks[0]])

        library.moveTracks(from: IndexSet(integer: 1), to: 0, in: id)
        playlist = try #require(library.playlist(withID: id))
        #expect(library.tracks(in: playlist) == [tracks[0], tracks[2]])

        library.removeTracks(at: IndexSet(integer: 0), from: id)
        playlist = try #require(library.playlist(withID: id))
        #expect(library.tracks(in: playlist) == [tracks[2]])
    }

    @Test("Identifiant inconnu ignoré, renommage, suppression")
    func unknownIDRenameDelete() throws {
        let library = Library(storage: storage)
        let id = library.createPlaylist(named: "A").id

        library.add([UUID()], to: id)
        let playlist = try #require(library.playlist(withID: id))
        #expect(library.tracks(in: playlist).isEmpty)

        library.renamePlaylist(id, to: "B")
        #expect(library.playlist(withID: id)?.name == "B")

        library.deletePlaylist(id)
        #expect(library.playlist(withID: id) == nil)
        #expect(library.playlists.isEmpty)
    }

    @Test("Import : fichiers copiés dans l'app, tags lus, ordre conservé")
    func importCopiesFilesAndReadsTags() async throws {
        let library = try await libraryWithTestTracks()
        #expect(library.tracks.map(\.title) == ["Test A", "Test B", "Test longue durée"])

        let track = library.tracks[0]
        #expect(track.artist == "DocoMusiq")
        #expect(track.album == "Sons de test")
        let path = track.url.path(percentEncoded: false)
        #expect(path.hasPrefix(storage.music.path(percentEncoded: false)))
        #expect(FileManager.default.fileExists(atPath: path))
    }

    @Test("Import : un faux MP3 est refusé et rien ne reste dans l'app")
    func rejectsInvalidAudio() async throws {
        try FileManager.default.createDirectory(at: storage.root, withIntermediateDirectories: true)
        let fake = storage.root.appending(path: "faux.mp3", directoryHint: .notDirectory)
        try Data("pas du son".utf8).write(to: fake)

        let library = Library(storage: storage)
        await library.load()
        let failures = await library.importFiles([fake])

        #expect(failures == ["faux.mp3 : format non pris en charge"])
        #expect(library.tracks.isEmpty)
        let leftovers = try FileManager.default.contentsOfDirectory(atPath: storage.music.path(percentEncoded: false))
        #expect(leftovers.isEmpty)
    }

    @Test("Bibliothèque et playlists retrouvées au lancement suivant")
    func persistsAcrossLaunches() async throws {
        let library = try await libraryWithTestTracks()
        let id = library.createPlaylist(named: "Soirée").id
        library.add([library.tracks[2].id, library.tracks[0].id], to: id)
        await library.flush()

        let relaunched = Library(storage: storage)
        await relaunched.load()
        #expect(relaunched.tracks == library.tracks)
        #expect(relaunched.playlists == library.playlists)
    }

    @Test("Suppression d'un morceau : retiré des playlists, copie effacée")
    func deleteTrack() async throws {
        let library = try await libraryWithTestTracks()
        let deleted = library.tracks[0]
        let kept = library.tracks[1]
        let id = library.createPlaylist(named: "Test").id
        library.add([deleted.id, kept.id], to: id)

        library.deleteTrack(deleted.id)

        #expect(!library.tracks.contains(deleted))
        #expect(library.playlist(withID: id)?.trackIDs == [kept.id])
        #expect(!FileManager.default.fileExists(atPath: deleted.url.path(percentEncoded: false)))
    }

    @Test("library.json illisible : bibliothèque vide, fichier mis de côté au lieu d'être écrasé")
    func unreadableFileIsSetAside() async throws {
        try FileManager.default.createDirectory(at: storage.root, withIntermediateDirectories: true)
        try Data("{ pas du JSON".utf8).write(to: storage.libraryFile)

        let library = Library(storage: storage)
        await library.load()

        #expect(library.isLoaded)
        #expect(library.tracks.isEmpty)
        let files = try FileManager.default.contentsOfDirectory(atPath: storage.root.path(percentEncoded: false))
        let hasBackup = files.contains { $0.hasPrefix("library.illisible-") }
        #expect(hasBackup)
        #expect(!files.contains("library.json"))
    }

    @Test("Dossier de l'app exclu des sauvegardes de l'iPhone")
    func storageExcludedFromBackup() throws {
        try storage.excludeFromBackup()
        let values = try storage.root.resourceValues(forKeys: [.isExcludedFromBackupKey])
        #expect(values.isExcludedFromBackup == true)
    }

    /// Bibliothèque chargée, avec les trois morceaux de test importés.
    private func libraryWithTestTracks() async throws -> Library {
        let library = Library(storage: storage)
        await library.load()
        let failures = await library.importFiles(TestAudio.urls)
        #expect(failures.isEmpty)
        try #require(library.tracks.count == 3)
        return library
    }
}
