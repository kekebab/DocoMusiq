import SwiftUI
import UIKit

/// Lecteur plein écran : grande pochette, titre, progression, commandes et volume.
/// Toujours en apparence sombre, sur la pochette floutée et assombrie (comme Musique).
struct PlayerView: View {
    @Environment(PlayerController.self) private var player
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.displayScale) private var displayScale
    @State private var artwork: UIImage?
    @ScaledMetric(relativeTo: .title) private var transportSize: CGFloat = 30
    @ScaledMetric(relativeTo: .largeTitle) private var playSize: CGFloat = 48

    var body: some View {
        // En paysage, pochette à gauche et commandes à droite.
        let isLandscape = verticalSizeClass == .compact
        let layout = isLandscape ? AnyLayout(HStackLayout(spacing: 32)) : AnyLayout(VStackLayout(spacing: 32))

        layout {
            ArtworkImage(image: artwork, cornerRadius: 12)
                .frame(maxWidth: 360)
                .shadow(color: .black.opacity(0.35), radius: 20, y: 10)

            VStack(spacing: isLandscape ? 12 : 24) {
                titles
                PlaybackProgressView()
                transportControls
                modeControls
                volume
            }
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { background }
        .environment(\.colorScheme, .dark)
        .task(id: player.currentTrack?.id) {
            artwork = nil
            artwork = await ArtworkImage.load(for: player.currentTrack, maxPixelSide: 360 * displayScale)
        }
    }

    private var titles: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(player.currentTrack?.title ?? "Aucune lecture")
                .font(.title2.bold())
                .lineLimit(2)
            if let track = player.currentTrack {
                Text(track.artist ?? "Artiste inconnu")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private var transportControls: some View {
        HStack {
            IconButton("Précédent", systemImage: "backward.fill", size: transportSize) { player.previous() }
            Spacer()
            IconButton(player.isPlaying ? "Pause" : "Lecture",
                       systemImage: player.isPlaying ? "pause.fill" : "play.fill",
                       size: playSize) { player.togglePlayPause() }
            Spacer()
            IconButton("Suivant", systemImage: "forward.fill", size: transportSize) { player.next() }
        }
        .padding(.horizontal, 24)
        .disabled(player.currentTrack == nil)
    }

    private var modeControls: some View {
        HStack {
            IconButton("Aléatoire", systemImage: "shuffle", isActive: player.queue.isShuffled) {
                player.toggleShuffle()
            }
            .accessibilityValue(player.queue.isShuffled ? "Activé" : "Désactivé")
            Spacer()
            IconButton("Répétition",
                       systemImage: player.queue.repeatMode == .one ? "repeat.1" : "repeat",
                       isActive: player.queue.repeatMode != .off) {
                player.cycleRepeatMode()
            }
            .accessibilityValue(repeatDescription)
        }
    }

    private var repeatDescription: String {
        switch player.queue.repeatMode {
        case .off: "Désactivée"
        case .all: "Toute la file"
        case .one: "Ce morceau"
        }
    }

    private var volume: some View {
        HStack(spacing: 12) {
            Image(systemName: "speaker.fill")
                .accessibilityHidden(true)
            SystemVolumeView()
                .frame(height: 34)
            Image(systemName: "speaker.wave.3.fill")
                .accessibilityHidden(true)
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
    }

    /// Assombri à 60 % : le texte blanc reste lisible même sur une pochette très claire.
    @ViewBuilder private var background: some View {
        if let artwork {
            Image(uiImage: artwork)
                .resizable()
                .scaledToFill()
                .blur(radius: 60)
                .overlay(Color.black.opacity(0.6))
                .ignoresSafeArea()
        } else {
            Color.black.ignoresSafeArea()
        }
    }
}
