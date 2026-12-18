import SwiftUI

/// Mini-lecteur au-dessus de la barre d'onglets. Le toucher ouvre le lecteur plein écran.
struct MiniPlayerView: View {
    let onOpen: () -> Void
    @Environment(PlayerController.self) private var player

    var body: some View {
        HStack(spacing: 4) {
            Button(action: onOpen) {
                HStack(spacing: 12) {
                    TrackArtwork(track: player.currentTrack, side: 36)
                    Text(player.currentTrack?.title ?? "Aucune lecture")
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(player.currentTrack.map { "Lecteur, \($0.title)" } ?? "Aucune lecture")
            .accessibilityHint("Ouvre le lecteur")

            IconButton(player.isPlaying ? "Pause" : "Lecture",
                       systemImage: player.isPlaying ? "pause.fill" : "play.fill") { player.togglePlayPause() }
            IconButton("Suivant", systemImage: "forward.fill") { player.next() }
        }
        .disabled(player.currentTrack == nil)
        .padding(.horizontal, 12)
    }
}

extension View {
    /// iOS 26 et plus : mini-lecteur en accessoire de la barre d'onglets, comme dans Musique.
    func miniPlayerAccessory(onOpen: @escaping () -> Void) -> some View {
        modifier(MiniPlayerAccessory(onOpen: onOpen))
    }

    /// iOS 17 à 25 : même mini-lecteur, posé en bas de chaque onglet.
    func legacyMiniPlayerInset(onOpen: @escaping () -> Void) -> some View {
        modifier(LegacyMiniPlayerInset(onOpen: onOpen))
    }
}

private struct MiniPlayerAccessory: ViewModifier {
    let onOpen: () -> Void

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content
                .tabViewBottomAccessory { MiniPlayerView(onOpen: onOpen) }
                .tabBarMinimizeBehavior(.onScrollDown)
        } else {
            content
        }
    }
}

private struct LegacyMiniPlayerInset: ViewModifier {
    let onOpen: () -> Void
    @Environment(AppBackground.self) private var background

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content
        } else {
            content.safeAreaInset(edge: .bottom) {
                MiniPlayerView(onOpen: onOpen)
                    .padding(.vertical, 6)
                    .background(.regularMaterial, in: .rect(cornerRadius: 16))
                    .padding(.horizontal, 8)
                    .padding(.bottom, 4)
            }
            // Sinon la barre d'onglets devient transparente en bas de liste : icônes illisibles sur une photo.
            .toolbarBackground(background.image == nil ? .automatic : .visible, for: .tabBar)
        }
    }
}
