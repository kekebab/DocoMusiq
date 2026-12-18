import Foundation

/// Un morceau jouable. La pochette n'est pas stockée ici : elle est relue dans le fichier
/// audio quand on en a besoin (voir `TrackMetadata.artwork(from:)`).
struct Track: Identifiable, Hashable {
    let id: UUID
    var title: String
    var artist: String?
    var album: String?
    var url: URL
}
