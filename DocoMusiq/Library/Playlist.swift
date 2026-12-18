import Foundation

/// Une playlist ne stocke que des identifiants de morceaux, dans l'ordre de lecture.
struct Playlist: Identifiable, Hashable, Codable {
    let id: UUID
    var name: String
    var trackIDs: [Track.ID]
}
