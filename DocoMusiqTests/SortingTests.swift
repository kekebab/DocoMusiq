import Foundation
import Testing
@testable import DocoMusiq

struct SortingTests {
    /// Dans l'ordre d'import : C, B, A, D, E.
    private let tracks = [
        track("C", artist: nil, album: nil),
        track("B", artist: "Daft Punk", album: "Discovery"),
        track("A", artist: "Daft Punk", album: "Discovery"),
        track("D", artist: "Air", album: "Moon Safari"),
        track("E", artist: "Daft Punk", album: "Alive"),
    ]

    @Test("Titre : « é » rangé avec « e », majuscules ignorées, « 2 » avant « 10 »")
    func byTitle() {
        let imported = ["Zèbre", "été", "Morceau 10", "avion", "Morceau 2"].map { track($0, artist: nil, album: nil) }
        #expect(TrackSort.title.sorted(imported).map(\.title) == ["avion", "été", "Morceau 2", "Morceau 10", "Zèbre"])
    }

    @Test("Artiste, puis album, puis titre ; sans artiste à la fin")
    func byArtist() {
        #expect(TrackSort.artist.sorted(tracks).map(\.title) == ["D", "E", "A", "B", "C"])
    }

    @Test("Album, puis titre ; sans album à la fin")
    func byAlbum() {
        #expect(TrackSort.album.sorted(tracks).map(\.title) == ["E", "A", "B", "D", "C"])
    }

    @Test("Date d'ajout : le plus récent en premier")
    func byDateAdded() {
        #expect(TrackSort.dateAdded.sorted(tracks).map(\.title) == ["E", "D", "A", "B", "C"])
    }

    @Test("Playlists : par nom, ou la plus récente en premier")
    func playlists() {
        let created = ["Soirée", "apéro", "Été"].map { Playlist(id: UUID(), name: $0, trackIDs: []) }
        #expect(PlaylistSort.name.sorted(created).map(\.name) == ["apéro", "Été", "Soirée"])
        #expect(PlaylistSort.dateCreated.sorted(created).map(\.name) == ["Été", "apéro", "Soirée"])
    }
}

private func track(_ title: String, artist: String?, album: String?) -> Track {
    Track(id: UUID(), title: title, artist: artist, album: album, url: URL(fileURLWithPath: "/\(title).mp3"))
}
