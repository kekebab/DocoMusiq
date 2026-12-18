import SwiftUI
import UIKit

/// Pochette carrée, ou une note de musique quand il n'y en a pas.
struct ArtworkImage: View {
    let image: UIImage?
    var cornerRadius: CGFloat = 8

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(.quaternary)
            .aspectRatio(1, contentMode: .fit)
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    GeometryReader { proxy in
                        Image(systemName: "music.note")
                            .font(.system(size: proxy.size.width * 0.4))
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .accessibilityHidden(true)
    }

    /// Pochettes déjà réduites : faire défiler la liste ne relit pas les fichiers audio.
    /// Plafonné à 32 Mo et vidé par iOS si la mémoire manque, pour que l'app ne soit pas
    /// fermée en arrière-plan pendant la lecture.
    @MainActor private static let cache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.totalCostLimit = 32 * 1024 * 1024
        return cache
    }()

    /// Lit la pochette dans le fichier et la décode hors du thread principal,
    /// à la taille d'affichage (pour ne pas décoder une image de 3000 px pour une vignette).
    @MainActor
    static func load(for track: Track?, maxPixelSide: CGFloat) async -> UIImage? {
        guard let track else { return nil }
        let key = "\(track.id.uuidString)-\(Int(maxPixelSide))" as NSString
        if let cached = cache.object(forKey: key) { return cached }

        guard let data = await TrackMetadata.artwork(from: track.url),
              let image = UIImage(data: data) else { return nil }
        // Le petit côté remplit le carré : une pochette en 16:9 resterait floue sinon.
        let scale = min(1, maxPixelSide / min(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        guard let thumbnail = await image.byPreparingThumbnail(ofSize: size) else { return nil }
        // Coût en octets : 4 par pixel.
        cache.setObject(thumbnail, forKey: key, cost: Int(size.width * size.height) * 4)
        return thumbnail
    }
}

/// Vignette de pochette d'un morceau, chargée à la demande.
struct TrackArtwork: View {
    let track: Track?
    let side: CGFloat
    @Environment(\.displayScale) private var displayScale
    @State private var image: UIImage?

    var body: some View {
        ArtworkImage(image: image, cornerRadius: side * 0.15)
            .frame(width: side, height: side)
            .task(id: track?.id) {
                image = nil
                image = await ArtworkImage.load(for: track, maxPixelSide: side * displayScale)
            }
    }
}
