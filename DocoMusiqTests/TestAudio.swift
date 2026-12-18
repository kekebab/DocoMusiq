import Foundation

/// Les trois MP3 de test (Resources/), embarqués dans le paquet des tests et non dans l'app :
/// « Test A » et « Test B » (30 s), « Test longue durée » (10 min).
enum TestAudio {
    private final class BundleToken {}

    /// Triés par nom de fichier : A, B, puis longue durée.
    static var urls: [URL] {
        (Bundle(for: BundleToken.self).urls(forResourcesWithExtension: "mp3", subdirectory: nil) ?? [])
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }
}
