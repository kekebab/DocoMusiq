import SwiftUI

/// Barre de progression interactive, temps écoulé et temps restant.
struct PlaybackProgressView: View {
    @Environment(PlayerController.self) private var player
    @Environment(\.scenePhase) private var scenePhase
    @State private var position: TimeInterval = 0
    @State private var isScrubbing = false

    var body: some View {
        VStack(spacing: 6) {
            Slider(value: $position, in: 0...max(player.duration, 1), onEditingChanged: { editing in
                isScrubbing = editing
                if !editing { player.seek(to: position) }
            })
            .accessibilityLabel("Position de lecture")
            .accessibilityValue("\(position.trackTime) sur \(player.duration.trackTime)")

            HStack {
                Text(position.trackTime)
                Spacer()
                Text("-" + (player.duration - position).trackTime)
            }
            .font(.caption.monospacedDigit())
            .foregroundStyle(Color.primary.opacity(0.85))
            .accessibilityHidden(true)
        }
        // Relit la position 4 fois par seconde, seulement quand l'app est à l'écran.
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            while !Task.isCancelled {
                if !isScrubbing { position = player.currentTime }
                try? await Task.sleep(for: .milliseconds(250))
            }
        }
    }
}
