import Foundation

/// Contenu de library.json.
struct LibraryFile: Codable, Sendable {
    var tracks: [StoredTrack]
    var playlists: [Playlist]
}

/// Un morceau tel qu'enregistré : seulement le nom de son fichier dans le dossier Music,
/// car le chemin complet du conteneur de l'app peut changer d'un lancement à l'autre.
struct StoredTrack: Codable, Sendable {
    let id: UUID
    var title: String
    var artist: String?
    var album: String?
    var fileName: String
}

extension StoredTrack {
    init(_ track: Track) {
        self.init(id: track.id, title: track.title, artist: track.artist, album: track.album,
                  fileName: track.url.lastPathComponent)
    }
}

extension Track {
    init(_ stored: StoredTrack, in musicDirectory: URL) {
        self.init(id: stored.id, title: stored.title, artist: stored.artist, album: stored.album,
                  url: musicDirectory.appending(path: stored.fileName, directoryHint: .notDirectory))
    }
}
