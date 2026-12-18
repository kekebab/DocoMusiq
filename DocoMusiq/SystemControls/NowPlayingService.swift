import MediaPlayer
import UIKit

enum RemoteCommand {
    case play, pause, togglePlayPause, next, previous
    case seek(TimeInterval)
}

/// Écran verrouillé, Centre de contrôle, casques et AirPods : publie les infos du morceau
/// en cours et relaie les commandes reçues. Une seule instance, détenue par PlayerController.
@MainActor
final class NowPlayingService {
    var onCommand: ((RemoteCommand) -> Void)?

    private let infoCenter = MPNowPlayingInfoCenter.default()
    private var artworkTrackID: Track.ID?
    private var artwork: MPMediaItemArtwork?

    init() {
        let center = MPRemoteCommandCenter.shared()
        register(center.playCommand) { _ in .play }
        register(center.pauseCommand) { _ in .pause }
        // Bouton unique des casques filaires et pression sur la tige des AirPods.
        register(center.togglePlayPauseCommand) { _ in .togglePlayPause }
        register(center.nextTrackCommand) { _ in .next }
        register(center.previousTrackCommand) { _ in .previous }
        // Barre de progression de l'écran verrouillé et du Centre de contrôle.
        register(center.changePlaybackPositionCommand) { event in
            guard let event = event as? MPChangePlaybackPositionCommandEvent else { return nil }
            return .seek(event.positionTime)
        }
    }

    /// À appeler à chaque changement de morceau, lecture, pause ou déplacement.
    /// Entre deux appels, iOS fait avancer la progression tout seul grâce à la vitesse de lecture.
    func update(track: Track?, elapsed: TimeInterval, duration: TimeInterval, isPlaying: Bool) {
        guard let track else {
            infoCenter.nowPlayingInfo = nil
            return
        }
        if track.id != artworkTrackID {
            loadArtwork(for: track)
        }

        var info: [String: Any] = [
            MPMediaItemPropertyTitle: track.title,
            MPMediaItemPropertyPlaybackDuration: duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: elapsed,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0,
            MPNowPlayingInfoPropertyMediaType: MPNowPlayingInfoMediaType.audio.rawValue,
        ]
        info[MPMediaItemPropertyArtist] = track.artist
        info[MPMediaItemPropertyAlbumTitle] = track.album
        info[MPMediaItemPropertyArtwork] = artwork
        infoCenter.nowPlayingInfo = info
    }

    private func register(
        _ command: MPRemoteCommand,
        _ makeCommand: @escaping @Sendable (MPRemoteCommandEvent) -> RemoteCommand?
    ) {
        command.isEnabled = true
        // Bloc non isolé : iOS ne garantit pas le thread d'appel, on repasse donc sur le main actor.
        _ = command.addTarget { @Sendable [weak self] event in
            guard let remoteCommand = makeCommand(event) else { return .commandFailed }
            Task { @MainActor in self?.onCommand?(remoteCommand) }
            return .success
        }
    }

    private func loadArtwork(for track: Track) {
        artworkTrackID = track.id
        artwork = nil
        Task { [weak self] in
            guard let data = await TrackMetadata.artwork(from: track.url),
                  let artwork = NowPlayingService.makeArtwork(from: data),
                  let self, self.artworkTrackID == track.id else { return }
            self.artwork = artwork
            self.infoCenter.nowPlayingInfo?[MPMediaItemPropertyArtwork] = artwork
        }
    }

    /// `nonisolated` exprès : iOS appelle le bloc de la pochette sur un thread secondaire.
    /// Créé sur le main actor, ce bloc ferait planter l'app (contrôle d'isolation de Swift 6).
    nonisolated private static func makeArtwork(from data: Data) -> MPMediaItemArtwork? {
        guard let image = UIImage(data: data) else { return nil }
        return MPMediaItemArtwork(boundsSize: image.size) { _ in image }
    }
}
