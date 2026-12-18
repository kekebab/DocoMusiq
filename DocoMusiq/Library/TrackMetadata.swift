import AVFoundation

/// Métadonnées lues dans le fichier audio lui-même (tags ID3, iTunes…).
/// Un champ reste vide quand le fichier ne le contient pas.
struct TrackMetadata {
    var title: String?
    var artist: String?
    var album: String?

    static func load(from url: URL) async -> TrackMetadata {
        let items = await commonMetadata(of: url)
        let title = await string(.commonIdentifierTitle, in: items)
        let artist = await string(.commonIdentifierArtist, in: items)
        let album = await string(.commonIdentifierAlbumName, in: items)
        return TrackMetadata(title: title, artist: artist, album: album)
    }

    /// Pochette intégrée au fichier, s'il y en a une.
    static func artwork(from url: URL) async -> Data? {
        let items = await commonMetadata(of: url)
        guard let item = AVMetadataItem.metadataItems(from: items, filteredByIdentifier: .commonIdentifierArtwork).first else {
            return nil
        }
        return try? await item.load(.dataValue)
    }

    private static func commonMetadata(of url: URL) async -> [AVMetadataItem] {
        (try? await AVURLAsset(url: url).load(.commonMetadata)) ?? []
    }

    private static func string(_ identifier: AVMetadataIdentifier, in items: [AVMetadataItem]) async -> String? {
        guard let item = AVMetadataItem.metadataItems(from: items, filteredByIdentifier: identifier).first,
              let value = try? await item.load(.stringValue),
              !value.trimmingCharacters(in: .whitespaces).isEmpty else { return nil }
        return value
    }
}
