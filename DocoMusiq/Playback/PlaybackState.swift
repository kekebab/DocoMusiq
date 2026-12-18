import Foundation

/// Contenu de playback.json : de quoi reprendre la dernière écoute au lancement suivant.
struct PlaybackState: Codable, Equatable, Sendable {
    var trackIDs: [Track.ID]
    var currentTrackID: Track.ID?
    var position: TimeInterval
    var isShuffled: Bool
    var repeatMode: RepeatMode
}

extension PlaybackState {
    init(queue: PlaybackQueue, position: TimeInterval) {
        self.init(trackIDs: queue.tracks.map(\.id),
                  currentTrackID: queue.current?.id,
                  position: position,
                  isShuffled: queue.isShuffled,
                  repeatMode: queue.repeatMode)
    }
}

extension PlaybackQueue {
    /// File rebâtie avec les morceaux encore présents dans la bibliothèque, `nil` s'il n'en reste aucun.
    /// Si le morceau en cours a été supprimé, la file repart du premier. En aléatoire,
    /// l'ordre des morceaux suivants est tiré à nouveau.
    init?(restoring state: PlaybackState, from library: [Track]) {
        let tracksByID = Dictionary(uniqueKeysWithValues: library.map { ($0.id, $0) })
        let tracks = state.trackIDs.compactMap { tracksByID[$0] }
        guard !tracks.isEmpty else { return nil }
        let index = tracks.firstIndex { $0.id == state.currentTrackID } ?? 0
        self.init(tracks: tracks, startingAt: index, shuffled: state.isShuffled)
        repeatMode = state.repeatMode
    }
}
