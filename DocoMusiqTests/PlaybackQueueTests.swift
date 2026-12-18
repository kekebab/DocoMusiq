import Foundation
import Testing
@testable import DocoMusiq

// `#expect` ne peut pas appeler une méthode `mutating` : on stocke son résultat avant de le vérifier.
struct PlaybackQueueTests {
    private let tracks = (1...4).map {
        Track(id: UUID(), title: "Morceau \($0)", url: URL(fileURLWithPath: "/\($0).mp3"))
    }

    @Test("Suivant avance dans l'ordre")
    func nextAdvances() {
        var queue = PlaybackQueue(tracks: tracks)
        let keepsPlaying = queue.moveToNext(automatic: false)
        #expect(keepsPlaying)
        #expect(queue.current == tracks[1])
    }

    @Test("Fin de file sans répétition : arrêt et retour au premier morceau")
    func endOfQueueStops() {
        var queue = PlaybackQueue(tracks: tracks, startingAt: 3)
        let keepsPlaying = queue.moveToNext(automatic: true)
        #expect(!keepsPlaying)
        #expect(queue.current == tracks[0])
    }

    @Test("Répéter la file : retour au début et la lecture continue")
    func repeatAllWraps() {
        var queue = PlaybackQueue(tracks: tracks, startingAt: 3)
        queue.repeatMode = .all
        let keepsPlaying = queue.moveToNext(automatic: true)
        #expect(keepsPlaying)
        #expect(queue.current == tracks[0])
    }

    @Test("Répéter le morceau : la fin naturelle rejoue le même morceau")
    func repeatOneReplays() {
        var queue = PlaybackQueue(tracks: tracks, startingAt: 1)
        queue.repeatMode = .one
        let keepsPlaying = queue.moveToNext(automatic: true)
        #expect(keepsPlaying)
        #expect(queue.current == tracks[1])
    }

    @Test("Répéter le morceau : le bouton suivant change quand même de morceau")
    func repeatOneUserNextSkips() {
        var queue = PlaybackQueue(tracks: tracks, startingAt: 1)
        queue.repeatMode = .one
        let keepsPlaying = queue.moveToNext(automatic: false)
        #expect(keepsPlaying)
        #expect(queue.current == tracks[2])
    }

    @Test("Précédent au premier morceau", arguments: zip([RepeatMode.off, .all], [0, 3]))
    func previousAtStart(mode: RepeatMode, expectedIndex: Int) {
        var queue = PlaybackQueue(tracks: tracks)
        queue.repeatMode = mode
        queue.moveToPrevious()
        #expect(queue.current == tracks[expectedIndex])
    }

    @Test("Aléatoire : le morceau en cours ne change pas et chaque morceau est joué une fois")
    func shuffleKeepsCurrentAndPlaysAll() throws {
        var queue = PlaybackQueue(tracks: tracks, startingAt: 2)
        queue.setShuffled(true)
        #expect(queue.current == tracks[2])

        let first = try #require(queue.current)
        var played = [first]
        while queue.moveToNext(automatic: false) {
            let next = try #require(queue.current)
            played.append(next)
        }
        #expect(played.count == tracks.count)
        #expect(Set(played) == Set(tracks))
    }

    @Test("Désactiver l'aléatoire garde le morceau en cours et rétablit l'ordre")
    func unshuffleRestoresOrder() throws {
        var queue = PlaybackQueue(tracks: tracks, shuffled: true)
        _ = queue.moveToNext(automatic: false)
        let current = try #require(queue.current)

        queue.setShuffled(false)
        #expect(queue.current == current)

        let index = try #require(tracks.firstIndex(of: current))
        queue.repeatMode = .all
        let keepsPlaying = queue.moveToNext(automatic: false)
        #expect(keepsPlaying)
        #expect(queue.current == tracks[(index + 1) % tracks.count])
    }

    @Test("File vide : rien ne plante et rien n'est joué")
    func emptyQueue() {
        var queue = PlaybackQueue()
        let keepsPlaying = queue.moveToNext(automatic: true)
        #expect(!keepsPlaying)
        queue.moveToPrevious()
        queue.setShuffled(true)
        #expect(queue.current == nil)
    }
}
