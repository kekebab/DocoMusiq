import AVFoundation

enum AudioSessionEvent {
    case interruptionBegan
    case interruptionEnded(shouldResume: Bool)
    /// Casque débranché, appareil Bluetooth déconnecté, etc.
    case outputDeviceLost
    /// Le service audio d'iOS a redémarré : les lecteurs existants sont invalides.
    case mediaServicesReset
}

/// Seul objet de l'app qui configure l'AVAudioSession et écoute ses notifications.
/// Une seule instance, qui vit aussi longtemps que l'app.
@MainActor
final class AudioSessionManager {
    var onEvent: ((AudioSessionEvent) -> Void)?

    private let session = AVAudioSession.sharedInstance()
    private var observers: [NSObjectProtocol] = []

    init() {
        observe(AVAudioSession.interruptionNotification) { AudioSessionManager.interruptionEvent(from: $0) }
        observe(AVAudioSession.routeChangeNotification) { AudioSessionManager.routeChangeEvent(from: $0) }
        observe(AVAudioSession.mediaServicesWereResetNotification) { _ in .mediaServicesReset }
    }

    /// `.playback` : le son continue écran verrouillé, en arrière-plan et en mode silencieux.
    /// Sans `.mixWithOthers`, pour que l'app puisse s'afficher sur l'écran verrouillé.
    func configure() throws {
        try session.setCategory(.playback, mode: .default)
    }

    func activate() throws {
        try session.setActive(true)
    }

    private func observe(
        _ name: Notification.Name,
        _ makeEvent: @escaping @Sendable (Notification) -> AudioSessionEvent?
    ) {
        // `queue: .main` garantit l'exécution sur le thread principal.
        let token = NotificationCenter.default.addObserver(forName: name, object: session, queue: .main) { [weak self] notification in
            guard let event = makeEvent(notification) else { return }
            MainActor.assumeIsolated { () -> Void in
                self?.onEvent?(event)
            }
        }
        observers.append(token)
    }

    nonisolated private static func interruptionEvent(from notification: Notification) -> AudioSessionEvent? {
        guard let info = notification.userInfo,
              let rawType = info[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: rawType) else { return nil }
        switch type {
        case .began:
            return .interruptionBegan
        case .ended:
            let rawOptions = info[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0
            let options = AVAudioSession.InterruptionOptions(rawValue: rawOptions)
            return .interruptionEnded(shouldResume: options.contains(.shouldResume))
        @unknown default:
            return nil
        }
    }

    nonisolated private static func routeChangeEvent(from notification: Notification) -> AudioSessionEvent? {
        guard let rawReason = notification.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt,
              AVAudioSession.RouteChangeReason(rawValue: rawReason) == .oldDeviceUnavailable else { return nil }
        return .outputDeviceLost
    }
}
