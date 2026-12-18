import Foundation

enum RepeatMode: String, Codable {
    case off, all, one
}

/// File de lecture : ordre des morceaux, position courante, aléatoire et répétition.
/// Logique pure, sans dépendance audio, pour pouvoir la tester unitairement.
struct PlaybackQueue {
    private(set) var tracks: [Track] = []
    private(set) var isShuffled = false
    var repeatMode: RepeatMode = .off

    /// Indices dans `tracks`, dans l'ordre de lecture (mélangé si `isShuffled`).
    private var order: [Int] = []
    /// Position courante dans `order`.
    private var position = 0

    init() {}

    init(tracks: [Track], startingAt index: Int = 0, shuffled: Bool = false) {
        self.tracks = tracks
        order = Array(tracks.indices)
        position = tracks.indices.contains(index) ? index : 0
        if shuffled { setShuffled(true) }
    }

    var current: Track? {
        order.indices.contains(position) ? tracks[order[position]] : nil
    }

    /// Passe au morceau suivant. `automatic` : le morceau s'est terminé tout seul.
    /// Renvoie `false` si la lecture doit s'arrêter (fin de file sans répétition) :
    /// la file revient alors au premier morceau.
    mutating func moveToNext(automatic: Bool) -> Bool {
        guard !order.isEmpty else { return false }
        if automatic && repeatMode == .one { return true }
        if position + 1 < order.count {
            position += 1
            return true
        }
        position = 0
        return repeatMode != .off
    }

    /// Revient au morceau précédent, ou au dernier si la répétition est active.
    mutating func moveToPrevious() {
        guard !order.isEmpty else { return }
        if position > 0 {
            position -= 1
        } else if repeatMode != .off {
            position = order.count - 1
        }
    }

    /// Le morceau en cours ne change pas ; seul l'ordre des suivants est modifié.
    mutating func setShuffled(_ shuffled: Bool) {
        isShuffled = shuffled
        guard order.indices.contains(position) else { return }
        let currentIndex = order[position]
        if shuffled {
            order = [currentIndex] + tracks.indices.filter { $0 != currentIndex }.shuffled()
            position = 0
        } else {
            order = Array(tracks.indices)
            position = currentIndex
        }
    }
}
