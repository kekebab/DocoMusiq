import SwiftUI

/// Ligne d'un morceau : pochette, titre, artiste et album, et un indicateur s'il est en cours.
struct TrackRow: View {
    let track: Track
    @Environment(PlayerController.self) private var player
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isCurrent: Bool { player.currentTrack?.id == track.id }

    var body: some View {
        HStack(spacing: 12) {
            TrackArtwork(track: track, side: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(track.title)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text([track.artist ?? "Artiste inconnu", track.album].compactMap { $0 }.joined(separator: " · "))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            if isCurrent {
                Image(systemName: "waveform")
                    .foregroundStyle(.tint)
                    .symbolEffect(.variableColor.iterative, isActive: player.isPlaying && !reduceMotion)
                    .accessibilityLabel(player.isPlaying ? "En cours de lecture" : "En pause")
            }
        }
        .accessibilityElement(children: .combine)
    }
}
