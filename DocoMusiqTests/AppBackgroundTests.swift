import Foundation
import Testing
import UIKit
@testable import DocoMusiq

@MainActor
struct AppBackgroundTests {
    /// Dossier vide, différent pour chaque test.
    private let storage = StorageDirectory(
        root: URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory))

    @Test("Image de fond : réduite, retrouvée au lancement suivant, puis retirée")
    func persistsAcrossLaunches() async throws {
        let background = AppBackground(storage: storage)
        #expect(background.image == nil)

        try await background.setImage(from: photo(width: 3000, height: 1500))
        #expect(background.image?.size == CGSize(width: 2400, height: 1200))

        let relaunched = AppBackground(storage: storage)
        #expect(relaunched.image?.size == CGSize(width: 2400, height: 1200))

        relaunched.removeImage()
        #expect(relaunched.image == nil)
        #expect(AppBackground(storage: storage).image == nil)
    }

    @Test("Fichier qui n'est pas une image : refusé, l'image précédente reste")
    func rejectsUnreadableImage() async throws {
        let background = AppBackground(storage: storage)
        try await background.setImage(from: photo(width: 300, height: 150))
        let previous = try #require(background.image)

        await #expect(throws: AppBackground.UnreadableImage.self) {
            try await background.setImage(from: Data("pas une image".utf8))
        }
        #expect(background.image === previous)
    }

    @Test("Taille et position : retrouvées au lancement suivant, et remises à zéro avec une autre image")
    func placementPersistsAcrossLaunches() async throws {
        let background = AppBackground(storage: storage)
        try await background.setImage(from: photo(width: 300, height: 150))
        let placement = BackgroundPlacement(zoom: 2, x: 0.3, y: 0.6)
        background.setPlacement(placement)

        let relaunched = AppBackground(storage: storage)
        #expect(relaunched.placement == placement)

        try await relaunched.setImage(from: photo(width: 300, height: 150))
        #expect(relaunched.placement == BackgroundPlacement())
    }

    @Test("Cadre de l'image : elle remplit l'écran, en portrait et en paysage, même placée tout au bord")
    func placementFrame() {
        let image = CGSize(width: 200, height: 100)
        let portrait = CGSize(width: 400, height: 800)
        let landscape = CGSize(width: 800, height: 400)

        let initial = BackgroundPlacement()
        #expect(initial.frame(of: image, in: portrait) == CGRect(x: -600, y: 0, width: 1600, height: 800))
        #expect(initial.frame(of: image, in: landscape) == CGRect(x: 0, y: 0, width: 800, height: 400))

        let zoomed = BackgroundPlacement(zoom: 2, x: 0.25, y: 0.5)
        #expect(zoomed.frame(of: image, in: portrait) == CGRect(x: -600, y: -400, width: 3200, height: 1600))

        let topLeft = BackgroundPlacement(zoom: 2, x: 0, y: 0)
        #expect(topLeft.frame(of: image, in: portrait) == CGRect(x: 0, y: 0, width: 3200, height: 1600))
        let bottomRight = BackgroundPlacement(zoom: 2, x: 1, y: 1)
        #expect(bottomRight.frame(of: image, in: portrait) == CGRect(x: -2800, y: -800, width: 3200, height: 1600))
    }

    @Test("Écran de réglage : l'image y est placée comme derrière les listes, et un geste change le réglage")
    func scrollViewMatchesPlacement() throws {
        var changed: BackgroundPlacement?
        let image = try #require(UIImage(data: photo(width: 200, height: 100)))
        let scrollView = PhotoScrollView(image: image) { changed = $0 }
        scrollView.frame = CGRect(x: 0, y: 0, width: 400, height: 800)
        scrollView.show(BackgroundPlacement(zoom: 2, x: 0.25, y: 0.5))
        scrollView.layoutIfNeeded()
        // Arrondi : UIKit peut caler la position sur un pixel.
        #expect(scrollView.contentSize.width.rounded() == 3200)
        #expect(scrollView.contentOffset.x.rounded() == 600)
        #expect(scrollView.contentOffset.y.rounded() == 400)
        #expect(changed == nil)

        // Glisser jusqu'au milieu de l'image.
        scrollView.contentOffset = CGPoint(x: 1400, y: 400)
        let placement = try #require(changed)
        #expect(abs(placement.zoom - 2) < 0.01)
        #expect(abs(placement.x - 0.5) < 0.01)
        #expect(abs(placement.y - 0.5) < 0.01)

        // L'iPhone tourne : même taille, même endroit.
        scrollView.frame = CGRect(x: 0, y: 0, width: 800, height: 400)
        scrollView.layoutIfNeeded()
        #expect(scrollView.contentSize.width.rounded() == 1600)
        #expect(scrollView.contentOffset.x.rounded() == 400)
        #expect(scrollView.contentOffset.y.rounded() == 200)
    }

    /// Photo JPEG unie, de cette taille en pixels.
    private func photo(width: CGFloat, height: CGFloat) -> Data {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let size = CGSize(width: width, height: height)
        return UIGraphicsImageRenderer(size: size, format: format).jpegData(withCompressionQuality: 0.8) { context in
            UIColor.systemTeal.setFill()
            context.fill(CGRect(origin: .zero, size: size))
        }
    }
}
