import Foundation
import Testing
@testable import DocoMusiq

struct TrackMetadataTests {
    @Test("Lit titre, artiste, album et pochette d'un MP3 tagué")
    func readsTagsAndArtwork() async throws {
        let url = try #require(TestAudio.urls.first)

        let metadata = await TrackMetadata.load(from: url)
        #expect(metadata.title == "Test A")
        #expect(metadata.artist == "DocoMusiq")
        #expect(metadata.album == "Sons de test")

        let artwork = await TrackMetadata.artwork(from: url)
        #expect(artwork != nil)
    }

    @Test("Fichier introuvable : champs vides, sans plantage")
    func missingFileGivesEmptyMetadata() async {
        let url = URL(fileURLWithPath: "/introuvable.mp3")

        let metadata = await TrackMetadata.load(from: url)
        #expect(metadata.title == nil)
        #expect(metadata.artist == nil)

        let artwork = await TrackMetadata.artwork(from: url)
        #expect(artwork == nil)
    }
}
