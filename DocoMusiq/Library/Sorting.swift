import Foundation

/// Tri des morceaux de la Bibliothèque. Les textes sont comparés comme dans Fichiers :
/// « é » est rangé avec « e », les majuscules ne comptent pas et « 2 » passe avant « 10 ».
enum TrackSort: String, CaseIterable, Identifiable {
    case dateAdded, title, artist, album

    var id: Self { self }

    var label: String {
        switch self {
        case .dateAdded: "Date d'ajout"
        case .title: "Titre"
        case .artist: "Artiste"
        case .album: "Album"
        }
    }

    /// `tracks` est dans l'ordre d'import. Date d'ajout : le plus récent en premier.
    /// Les morceaux sans artiste ou sans album vont à la fin ; à égalité, l'ordre d'import est gardé.
    func sorted(_ tracks: [Track]) -> [Track] {
        guard self != .dateAdded else { return Array(tracks.reversed()) }
        return tracks.sorted { isOrdered(keys($0), before: keys($1)) }
    }

    /// Clés de tri, de la plus importante à la moins importante.
    private func keys(_ track: Track) -> [String?] {
        switch self {
        case .dateAdded: []
        case .title: [track.title]
        case .artist: [track.artist, track.album, track.title]
        case .album: [track.album, track.title]
        }
    }
}

/// Tri de la liste des playlists.
enum PlaylistSort: String, CaseIterable, Identifiable {
    case dateCreated, name

    var id: Self { self }

    var label: String {
        switch self {
        case .dateCreated: "Date de création"
        case .name: "Nom"
        }
    }

    /// `playlists` est dans l'ordre de création. Date de création : la plus récente en premier.
    func sorted(_ playlists: [Playlist]) -> [Playlist] {
        switch self {
        case .dateCreated: Array(playlists.reversed())
        case .name: playlists.sorted { isOrdered([$0.name], before: [$1.name]) }
        }
    }
}

/// Compare clé par clé ; une clé absente passe après toutes les autres.
private func isOrdered(_ a: [String?], before b: [String?]) -> Bool {
    for (x, y) in zip(a, b) {
        switch (x, y) {
        case (nil, nil): continue
        case (nil, _): return false
        case (_, nil): return true
        case let (x?, y?):
            let order = x.localizedStandardCompare(y)
            if order != .orderedSame { return order == .orderedAscending }
        }
    }
    return false
}
