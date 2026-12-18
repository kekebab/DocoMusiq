import ImageIO
import Observation
import SwiftUI
import UIKit

/// Image de fond de l'app, choisie dans Réglages. Sans image, les listes gardent le fond d'iOS.
@MainActor
@Observable
final class AppBackground {
    struct UnreadableImage: Error {}

    private(set) var image: UIImage?
    private(set) var placement = BackgroundPlacement()
    private let file: URL
    private let placementFile: URL

    init(storage: StorageDirectory) {
        file = storage.backgroundFile
        placementFile = storage.backgroundPlacementFile
        image = UIImage(contentsOfFile: storage.backgroundFile.path(percentEncoded: false))
        if let data = try? Data(contentsOf: storage.backgroundPlacementFile),
           let saved = try? JSONDecoder().decode(BackgroundPlacement.self, from: data) {
            placement = saved
        }
    }

    /// Remplace l'image ; la nouvelle est centrée, à sa taille de départ. En cas d'échec, la précédente reste.
    func setImage(from data: Data) async throws {
        image = try await Self.saveReduced(data, to: file)
        setPlacement(BackgroundPlacement())
    }

    func setPlacement(_ placement: BackgroundPlacement) {
        self.placement = placement
        try? JSONEncoder().encode(placement).write(to: placementFile, options: .atomic)
    }

    func removeImage() {
        try? FileManager.default.removeItem(at: file)
        image = nil
    }

    /// Enregistre une copie de 2400 px au plus : décodée en entier, une photo de 48 Mpx prendrait
    /// près de 200 Mo de mémoire, et iOS fermerait l'app en arrière-plan pendant la lecture.
    @concurrent
    private static func saveReduced(_ data: Data, to file: URL) async throws -> UIImage {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true, // photo prise de côté remise droite
            kCGImageSourceThumbnailMaxPixelSize: 2400,
        ]
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let reduced = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary),
              let jpeg = UIImage(cgImage: reduced).jpegData(compressionQuality: 0.9),
              let image = UIImage(data: jpeg) else { throw UnreadableImage() }
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try jpeg.write(to: file, options: .atomic)
        return image
    }
}

/// Taille et position de l'image de fond. Elles ne dépendent pas de la taille de l'écran :
/// le réglage reste valable quand l'iPhone tourne.
struct BackgroundPlacement: Codable, Equatable {
    static let zoomRange: ClosedRange<CGFloat> = 1...4

    /// À 1, l'image remplit l'écran au plus juste.
    var zoom: CGFloat = 1
    /// Point de l'image montré au centre de l'écran : de 0 (à gauche, en haut) à 1 (à droite, en bas).
    var x: CGFloat = 0.5
    var y: CGFloat = 0.5

    /// Cadre de l'image dans un écran de cette taille. Elle le couvre toujours en entier : trop près
    /// d'un bord, elle est ramenée contre lui.
    func frame(of image: CGSize, in screen: CGSize) -> CGRect {
        let scale = max(screen.width / image.width, screen.height / image.height) * zoom
        let width = image.width * scale
        let height = image.height * scale
        return CGRect(x: min(0, max(screen.width - width, screen.width / 2 - x * width)),
                      y: min(0, max(screen.height - height, screen.height / 2 - y * height)),
                      width: width, height: height)
    }
}

extension View {
    /// Pour une liste : l'image de fond derrière elle, s'il y en a une.
    func appBackground() -> some View {
        modifier(AppBackgroundModifier())
    }

    /// Pour chaque ligne de cette liste : un fond translucide, pour lire le texte sur l'image.
    func appRowBackground() -> some View {
        modifier(AppRowBackgroundModifier())
    }
}

private struct AppBackgroundModifier: ViewModifier {
    @Environment(AppBackground.self) private var background

    func body(content: Content) -> some View {
        content
            .scrollContentBackground(background.image == nil ? .automatic : .hidden)
            .background {
                if let image = background.image {
                    GeometryReader { screen in
                        let frame = background.placement.frame(of: image.size, in: screen.size)
                        Image(uiImage: image)
                            .resizable()
                            .frame(width: frame.width, height: frame.height)
                            .offset(x: frame.minX, y: frame.minY)
                    }
                    .overlay { BackgroundVeil() }
                    .clipped()
                    .ignoresSafeArea()
                    .accessibilityHidden(true)
                }
            }
    }
}

/// Voile blanc, ou noir en mode sombre, plus dense en haut : le titre et les boutons y sont posés
/// directement sur l'image. À ces opacités, ils restent lisibles sur n'importe quelle photo.
struct BackgroundVeil: View {
    var body: some View {
        let color = Color(uiColor: .systemBackground)
        LinearGradient(colors: [color.opacity(0.9), color.opacity(0.6)],
                       startPoint: .top, endPoint: .center)
    }
}

private struct AppRowBackgroundModifier: ViewModifier {
    @Environment(AppBackground.self) private var background

    func body(content: Content) -> some View {
        content.listRowBackground(background.image == nil ? nil : Rectangle().fill(.regularMaterial))
    }
}
