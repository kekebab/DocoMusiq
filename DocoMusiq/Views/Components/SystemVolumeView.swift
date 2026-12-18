import MediaPlayer
import SwiftUI

/// Curseur de volume du système (une app ne peut pas régler le volume elle-même).
/// Il inclut le choix de la sortie audio (AirPlay, Bluetooth). Invisible sur le simulateur.
struct SystemVolumeView: UIViewRepresentable {
    func makeUIView(context: Context) -> MPVolumeView {
        MPVolumeView()
    }

    func updateUIView(_ uiView: MPVolumeView, context: Context) {}
}
