import AVFoundation
import UniformTypeIdentifiers

/// Import depuis l'app Fichiers. Chaque fichier est copié dans le dossier de l'app :
/// l'accès au fichier d'origine ne dure pas au-delà de l'import.
enum MusicImporter {
    /// MP3, WAV, M4A, AAC et FLAC.
    static let contentTypes: [UTType] = [UTType.mp3, .wav, .mpeg4Audio]
        + ["aac", "flac"].compactMap { UTType(filenameExtension: $0) }

    struct UnsupportedFormat: Error {}

    /// Copie `source` dans `directory` sous un nom unique, vérifie que le son est lisible
    /// et lit ses tags. En cas d'échec, rien ne reste dans `directory`.
    @concurrent
    static func importFile(at source: URL, into directory: URL) async throws -> Track {
        let id = UUID()
        // L'extension d'origine est gardée : AVFoundation s'en sert pour reconnaître le format.
        let destination = directory.appending(path: id.uuidString, directoryHint: .notDirectory)
            .appendingPathExtension(source.pathExtension.lowercased())
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        do {
            try copy(source, to: destination)
            guard let player = try? AVAudioPlayer(contentsOf: destination), player.duration > 0 else {
                throw UnsupportedFormat()
            }
        } catch {
            try? FileManager.default.removeItem(at: destination)
            throw error
        }

        let metadata = await TrackMetadata.load(from: destination)
        return Track(id: id,
                     title: metadata.title ?? source.deletingPathExtension().lastPathComponent,
                     artist: metadata.artist,
                     album: metadata.album,
                     url: destination)
    }

    /// Raison d'un échec, en quelques mots pour l'utilisateur.
    static func reason(for error: any Error) -> String {
        error is UnsupportedFormat ? "format non pris en charge" : "fichier inaccessible"
    }

    /// Lecture coordonnée : iOS télécharge d'abord le fichier s'il est dans iCloud Drive
    /// ou chez un autre fournisseur et n'est pas encore sur l'iPhone.
    private static func copy(_ source: URL, to destination: URL) throws {
        let isAccessing = source.startAccessingSecurityScopedResource()
        defer { if isAccessing { source.stopAccessingSecurityScopedResource() } }

        var coordinationError: NSError?
        var copyError: (any Error)?
        NSFileCoordinator().coordinate(readingItemAt: source, options: .withoutChanges, error: &coordinationError) { readableURL in
            do {
                try FileManager.default.copyItem(at: readableURL, to: destination)
            } catch {
                copyError = error
            }
        }
        if let coordinationError { throw coordinationError }
        if let copyError { throw copyError }
    }
}
