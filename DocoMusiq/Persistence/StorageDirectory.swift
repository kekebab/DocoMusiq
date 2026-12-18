import Foundation

/// Où l'app range ses données : les fichiers audio importés, deux fichiers JSON, l'image de fond
/// et son réglage.
/// Les tests utilisent un dossier temporaire à la place de `standard`.
struct StorageDirectory {
    let root: URL

    var music: URL { root.appending(path: "Music", directoryHint: .isDirectory) }
    var libraryFile: URL { root.appending(path: "library.json", directoryHint: .notDirectory) }
    var playbackFile: URL { root.appending(path: "playback.json", directoryHint: .notDirectory) }
    var backgroundFile: URL { root.appending(path: "background.jpg", directoryHint: .notDirectory) }
    var backgroundPlacementFile: URL { root.appending(path: "background.json", directoryHint: .notDirectory) }

    /// Application Support : jamais vidé par iOS.
    static let standard = StorageDirectory(
        root: URL.applicationSupportDirectory.appending(path: "DocoMusiq", directoryHint: .isDirectory))

    /// Crée le dossier s'il manque et l'exclut des sauvegardes de l'iPhone (iCloud ou ordinateur),
    /// pour que la musique importée n'y prenne pas de place. La bibliothèque et les playlists
    /// sont exclues avec elle : après une restauration, l'app repart vide plutôt que de lister
    /// des morceaux dont le fichier n'existe plus.
    func excludeFromBackup() throws {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        var url = root
        try url.setResourceValues(values)
    }
}
