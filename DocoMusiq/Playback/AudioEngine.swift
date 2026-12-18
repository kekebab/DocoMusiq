import AVFoundation

/// Lit un fichier à la fois avec AVAudioPlayer.
@MainActor
final class AudioEngine: NSObject, AVAudioPlayerDelegate {
    /// Appelé quand le morceau en cours se termine de lui-même.
    var onTrackFinished: (() -> Void)?

    private var player: AVAudioPlayer?

    var isLoaded: Bool { player != nil }
    var currentTime: TimeInterval { player?.currentTime ?? 0 }
    var duration: TimeInterval { player?.duration ?? 0 }

    func load(_ url: URL) throws {
        let newPlayer = try AVAudioPlayer(contentsOf: url)
        newPlayer.delegate = self
        newPlayer.prepareToPlay()
        player?.stop()
        player = newPlayer
    }

    func play() -> Bool {
        player?.play() ?? false
    }

    func pause() {
        player?.pause()
    }

    func seek(to time: TimeInterval) {
        guard let player else { return }
        player.currentTime = min(max(time, 0), player.duration)
    }

    func unload() {
        player?.stop()
        player = nil
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        // Le thread d'appel n'est pas documenté : on repasse explicitement sur le main actor,
        // en ignorant la fin d'un lecteur déjà remplacé entre-temps.
        let finishedPlayer = ObjectIdentifier(player)
        Task { @MainActor [weak self] in
            guard let self, let current = self.player, ObjectIdentifier(current) == finishedPlayer else { return }
            self.onTrackFinished?()
        }
    }
}
