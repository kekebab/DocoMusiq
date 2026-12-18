import Foundation
import Observation
import os

/// Point d'entrée unique de la lecture. L'interface et les commandes iOS (écran verrouillé,
/// Centre de contrôle, casques) passent uniquement par lui : aucun autre objet ne pilote l'audio.
@MainActor
@Observable
final class PlayerController {
    private(set) var queue = PlaybackQueue()
    private(set) var isPlaying = false
    private(set) var errorMessage: String?

    var currentTrack: Track? { queue.current }
    /// Non observés : l'interface les relit à intervalle régulier.
    var currentTime: TimeInterval { engine.currentTime }
    var duration: TimeInterval { engine.duration }

    private let engine = AudioEngine()
    private let session = AudioSessionManager()
    private let nowPlaying = NowPlayingService()
    private let logger = Logger(subsystem: "DocoMusiq", category: "Playback")
    @ObservationIgnored private var resumeAfterInterruption = false

    private let stateFile: JSONFile<PlaybackState>
    /// Faux jusqu'à la fin de `restoreLastSession` : l'état vide du lancement
    /// ne doit pas écraser la session enregistrée.
    @ObservationIgnored private var isSessionRestored = false
    @ObservationIgnored private var autosave: Task<Void, Never>?

    /// Au-delà de ce temps écoulé, « précédent » revient au début du morceau.
    private static let restartThreshold: TimeInterval = 3
    /// Pendant la lecture, la position est enregistrée à ce rythme.
    private static let autosaveInterval: Duration = .seconds(10)

    init(storage: StorageDirectory) {
        stateFile = JSONFile(url: storage.playbackFile)
        engine.onTrackFinished = { [weak self] in self?.trackDidFinish() }
        session.onEvent = { [weak self] event in self?.handle(event) }
        nowPlaying.onCommand = { [weak self] command in self?.handle(command) }
        configureSession()
    }

    // MARK: - Commandes

    /// Remplace la file et lance la lecture à partir de `index`.
    func play(_ tracks: [Track], startingAt index: Int) {
        var newQueue = PlaybackQueue(tracks: tracks, startingAt: index, shuffled: queue.isShuffled)
        newQueue.repeatMode = queue.repeatMode
        queue = newQueue
        changeTrack(play: true)
    }

    func togglePlayPause() {
        isPlaying ? pause() : resume()
    }

    func resume() {
        guard currentTrack != nil, engine.isLoaded || loadCurrentTrack() else { return }
        do {
            // Activée à chaque lecture : nécessaire après une interruption.
            try session.activate()
        } catch {
            report("Activation de la session audio impossible", error)
            return
        }
        isPlaying = engine.play()
        stateDidChange()
    }

    func pause() {
        engine.pause()
        isPlaying = false
        stateDidChange()
    }

    func next() {
        let keepPlaying = queue.moveToNext(automatic: false)
        changeTrack(play: keepPlaying && isPlaying)
    }

    func previous() {
        if currentTime > Self.restartThreshold {
            seek(to: 0)
            return
        }
        queue.moveToPrevious()
        changeTrack(play: isPlaying)
    }

    func seek(to time: TimeInterval) {
        engine.seek(to: time)
        stateDidChange()
    }

    func toggleShuffle() {
        queue.setShuffled(!queue.isShuffled)
        saveState()
    }

    func cycleRepeatMode() {
        queue.repeatMode = switch queue.repeatMode {
        case .off: .all
        case .all: .one
        case .one: .off
        }
        saveState()
    }

    // MARK: - Reprise et bibliothèque

    /// Au lancement : remet la file et la position de la dernière écoute, en pause.
    /// `tracks` est la bibliothèque, pour écarter les morceaux supprimés depuis.
    func restoreLastSession(from tracks: [Track]) async {
        guard !isSessionRestored else { return }
        defer { isSessionRestored = true }
        // File revérifiée après la lecture du fichier : un morceau a pu être lancé entre-temps.
        guard let state = await stateFile.load(), queue.current == nil,
              let restored = PlaybackQueue(restoring: state, from: tracks) else { return }
        queue = restored
        guard loadCurrentTrack() else { return }
        if currentTrack?.id == state.currentTrackID {
            engine.seek(to: state.position)
        }
        stateDidChange()
    }

    /// À appeler avant de supprimer un morceau de la bibliothèque. S'il est en cours,
    /// la lecture s'arrête et la file se vide ; sinon il est seulement retiré de la file.
    func removeFromQueue(_ id: Track.ID) {
        let remaining = queue.tracks.filter { $0.id != id }
        guard remaining.count < queue.tracks.count else { return }
        var newQueue: PlaybackQueue
        if let current = currentTrack, current.id != id {
            newQueue = PlaybackQueue(tracks: remaining,
                                     startingAt: remaining.firstIndex(of: current) ?? 0,
                                     shuffled: queue.isShuffled)
        } else {
            engine.unload()
            isPlaying = false
            newQueue = PlaybackQueue()
            newQueue.setShuffled(queue.isShuffled)
        }
        newQueue.repeatMode = queue.repeatMode
        queue = newQueue
        stateDidChange()
    }

    // MARK: - Interne

    private func trackDidFinish() {
        // Appelé aussi écran verrouillé : la session reste active, le morceau suivant démarre aussitôt.
        let keepPlaying = queue.moveToNext(automatic: true)
        changeTrack(play: keepPlaying)
    }

    /// Charge le morceau courant de la file et le lance si `play` est vrai.
    private func changeTrack(play: Bool) {
        guard loadCurrentTrack() else {
            stateDidChange()
            return
        }
        if play {
            resume()
        } else {
            isPlaying = false
            stateDidChange()
        }
    }

    @discardableResult
    private func loadCurrentTrack() -> Bool {
        guard let track = queue.current else {
            engine.unload()
            isPlaying = false
            return false
        }
        do {
            try engine.load(track.url)
            errorMessage = nil
            return true
        } catch {
            engine.unload()
            isPlaying = false
            report("Impossible de lire « \(track.title) »", error)
            return false
        }
    }

    private func handle(_ event: AudioSessionEvent) {
        switch event {
        case .interruptionBegan:
            // iOS a déjà coupé le son (appel, alarme, Siri…) : on aligne l'état.
            resumeAfterInterruption = isPlaying
            pause()
        case .interruptionEnded(let shouldResume):
            if shouldResume && resumeAfterInterruption { resume() }
            resumeAfterInterruption = false
        case .outputDeviceLost:
            // Recommandation Apple : ne pas continuer sur le haut-parleur sans action de l'utilisateur.
            pause()
        case .mediaServicesReset:
            resumeAfterInterruption = false
            isPlaying = false
            configureSession()
            loadCurrentTrack()
            stateDidChange()
        }
    }

    private func handle(_ command: RemoteCommand) {
        switch command {
        case .play: resume()
        case .pause: pause()
        case .togglePlayPause: togglePlayPause()
        case .next: next()
        case .previous: previous()
        case .seek(let time): seek(to: time)
        }
    }

    /// Après chaque changement : écran verrouillé à jour et état enregistré pour la reprise.
    private func stateDidChange() {
        nowPlaying.update(track: currentTrack, elapsed: currentTime, duration: duration, isPlaying: isPlaying)
        saveState()
        scheduleAutosave()
    }

    private func saveState() {
        guard isSessionRestored else { return }
        stateFile.save(PlaybackState(queue: queue, position: currentTime))
    }

    /// Si iOS ferme l'app pendant la lecture en arrière-plan, la reprise se fait
    /// à quelques secondes près grâce à cet enregistrement régulier.
    private func scheduleAutosave() {
        autosave?.cancel()
        autosave = nil
        guard isPlaying else { return }
        autosave = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: PlayerController.autosaveInterval)
                guard !Task.isCancelled, let self else { return }
                self.saveState()
            }
        }
    }

    private func configureSession() {
        do {
            try session.configure()
        } catch {
            report("Configuration de la session audio impossible", error)
        }
    }

    private func report(_ message: String, _ error: any Error) {
        logger.error("\(message, privacy: .public): \(error.localizedDescription, privacy: .public)")
        errorMessage = message
    }
}
