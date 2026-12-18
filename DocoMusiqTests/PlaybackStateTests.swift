import Foundation
import Testing
@testable import DocoMusiq

/// Ce qui est enregistré pour reprendre la lecture, et la file rebâtie au lancement suivant.
struct PlaybackStateTests {
    private let tracks = (1...4).map {
        Track(id: UUID(), title: "Morceau \($0)", url: URL(fileURLWithPath: "/\($0).mp3"))
    }

    @Test("Aller-retour : même file, même morceau, même répétition")
    func roundTrip() throws {
        var queue = PlaybackQueue(tracks: tracks, startingAt: 2)
        queue.repeatMode = .all
        let state = PlaybackState(queue: queue, position: 42)
        #expect(state.position == 42)

        let restored = try #require(PlaybackQueue(restoring: state, from: tracks))
        #expect(restored.tracks == tracks)
        #expect(restored.current == tracks[2])
        #expect(restored.repeatMode == .all)
        #expect(!restored.isShuffled)
    }

    @Test("Morceaux supprimés depuis : écartés ; si c'était le morceau en cours, retour au premier")
    func deletedTracksAreSkipped() throws {
        let state = PlaybackState(queue: PlaybackQueue(tracks: tracks, startingAt: 1), position: 42)
        let remaining = [tracks[0], tracks[2], tracks[3]]

        let restored = try #require(PlaybackQueue(restoring: state, from: remaining))
        #expect(restored.tracks == remaining)
        #expect(restored.current == tracks[0])
    }

    @Test("Plus aucun morceau de la file dans la bibliothèque : rien à reprendre")
    func nothingLeft() {
        let state = PlaybackState(queue: PlaybackQueue(tracks: tracks), position: 0)
        let restored = PlaybackQueue(restoring: state, from: [])
        #expect(restored?.tracks == nil)
    }

    @Test("Aléatoire conservé, avec le même morceau en cours")
    func shuffleKept() throws {
        let state = PlaybackState(queue: PlaybackQueue(tracks: tracks, startingAt: 3, shuffled: true), position: 0)

        let restored = try #require(PlaybackQueue(restoring: state, from: tracks))
        #expect(restored.isShuffled)
        #expect(restored.current == tracks[3])
        #expect(restored.tracks == tracks)
    }

    @Test("Encodage JSON puis décodage : état identique")
    func jsonRoundTrip() throws {
        var queue = PlaybackQueue(tracks: tracks, startingAt: 1, shuffled: true)
        queue.repeatMode = .one
        let state = PlaybackState(queue: queue, position: 12.5)

        let data = try JSONEncoder().encode(state)
        let decoded = try JSONDecoder().decode(PlaybackState.self, from: data)
        #expect(decoded == state)
    }
}

/// Le lecteur lui-même, avec les vrais fichiers de test : reprise au lancement et suppression.
@MainActor
struct PlayerSessionTests {
    /// Dossier vide, différent pour chaque test.
    private let storage = StorageDirectory(
        root: URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory))

    @Test("Relance : même morceau, même position, en pause")
    func restoresLastSession() async throws {
        let tracks = try await importedTestTracks()
        let player = await restoredPlayer(tracks, currentIndex: 2, position: 42)

        #expect(player.currentTrack == tracks[2])
        #expect(!player.isPlaying)
        #expect(abs(player.currentTime - 42) < 1)
        #expect(player.queue.repeatMode == .all)
    }

    @Test("Morceau supprimé : retiré de la file ; s'il était en cours, la lecture s'arrête")
    func removeFromQueue() async throws {
        let tracks = try await importedTestTracks()
        let player = await restoredPlayer(tracks, currentIndex: 0, position: 0)

        player.removeFromQueue(tracks[1].id)
        #expect(player.queue.tracks == [tracks[0], tracks[2]])
        #expect(player.currentTrack == tracks[0])

        player.removeFromQueue(tracks[0].id)
        #expect(player.currentTrack == nil)
        #expect(!player.isPlaying)
        #expect(player.queue.repeatMode == .all)
    }

    @Test("Suivant en pause : le morceau suivant est chargé, toujours en pause")
    func nextWhilePaused() async throws {
        let tracks = try await importedTestTracks()
        let player = await restoredPlayer(tracks, currentIndex: 0, position: 0)

        player.next()
        #expect(player.currentTrack == tracks[1])
        #expect(!player.isPlaying)
        #expect(abs(player.duration - 30) < 1)
    }

    @Test("Précédent après 3 s : retour au début du même morceau")
    func previousRestartsTrack() async throws {
        let tracks = try await importedTestTracks()
        let player = await restoredPlayer(tracks, currentIndex: 2, position: 42)

        player.previous()
        #expect(player.currentTrack == tracks[2])
        #expect(player.currentTime < 1)
    }

    private func importedTestTracks() async throws -> [Track] {
        let library = Library(storage: storage)
        await library.load()
        _ = await library.importFiles(TestAudio.urls)
        try #require(library.tracks.count == 3)
        return library.tracks
    }

    /// Simule un nouveau lancement : une session est enregistrée, puis un lecteur neuf la reprend.
    private func restoredPlayer(_ tracks: [Track], currentIndex: Int, position: TimeInterval) async -> PlayerController {
        let file = JSONFile<PlaybackState>(url: storage.playbackFile)
        file.save(PlaybackState(trackIDs: tracks.map(\.id), currentTrackID: tracks[currentIndex].id,
                                position: position, isShuffled: false, repeatMode: .all))
        await file.flush()

        let player = PlayerController(storage: storage)
        await player.restoreLastSession(from: tracks)
        return player
    }
}
