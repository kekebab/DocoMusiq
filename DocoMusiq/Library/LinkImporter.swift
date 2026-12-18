import Foundation
import UniformTypeIdentifiers

/// Lien direct vers un fichier audio, d'après la réponse du serveur à une requête HEAD.
struct AudioFilePreview: Sendable {
    let url: URL
    let name: String
    /// Extension en majuscules, par exemple « MP3 » ; vide si inconnue.
    let format: String
    /// En octets, si le serveur l'indique.
    let size: Int64?
}

/// Import depuis un lien direct vers un fichier audio.
/// Le fichier est téléchargé puis importé comme un fichier de l'app Fichiers : copié dans
/// le dossier de l'app, vérifié, tags lus. Les pages web sont refusées.
enum LinkImporter {
    struct InvalidLink: Error {}
    struct DownloadFailed: Error {}
    struct NotAudio: Error {}

    /// Aperçu d'un lien : nom, format et taille d'après une requête HEAD, sans télécharger le fichier.
    @concurrent
    static func preview(for link: String, session: URLSession = .shared) async throws -> AudioFilePreview {
        let url = try httpsURL(from: link)
        var request = URLRequest(url: url)
        request.httpMethod = "HEAD"
        if case let (_, response)? = try? await session.data(for: request),
           let status = (response as? HTTPURLResponse)?.statusCode, 200..<300 ~= status {
            guard let fileExtension = audioExtension(of: response) else { throw NotAudio() }
            let name = URL(filePath: response.suggestedFilename ?? "Morceau").deletingPathExtension().lastPathComponent
            return AudioFilePreview(url: url, name: name, format: fileExtension.uppercased(),
                                    size: response.expectedContentLength > 0 ? response.expectedContentLength : nil)
        }
        // Certains serveurs refusent HEAD (liens signés…) : aperçu d'après l'adresse,
        // et c'est le téléchargement qui vérifiera le fichier, comme avant.
        return AudioFilePreview(url: url, name: url.deletingPathExtension().lastPathComponent,
                                format: url.pathExtension.uppercased(), size: nil)
    }

    @concurrent
    static func importFile(from link: String, into directory: URL,
                           session: URLSession = .shared) async throws -> Track {
        let url = try httpsURL(from: link)
        let (downloaded, response) = try await session.download(from: url)
        defer { try? FileManager.default.removeItem(at: downloaded) }
        guard let status = (response as? HTTPURLResponse)?.statusCode, 200..<300 ~= status else {
            throw DownloadFailed()
        }
        guard let fileExtension = audioExtension(of: response) else { throw NotAudio() }

        // Le nom sert de titre si le fichier n'a pas de tags, et l'extension indique le format.
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: folder) }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let name = URL(filePath: response.suggestedFilename ?? "Morceau").deletingPathExtension().lastPathComponent
        let source = folder.appending(path: name, directoryHint: .notDirectory).appendingPathExtension(fileExtension)
        try FileManager.default.moveItem(at: downloaded, to: source)
        return try await MusicImporter.importFile(at: source, into: directory)
    }

    /// Raison d'un échec, en une phrase pour l'utilisateur.
    static func reason(for error: any Error) -> String {
        switch error {
        case is InvalidLink:
            "Le lien doit commencer par https://."
        case is NotAudio:
            "Ce lien ne mène pas à un fichier MP3, WAV, M4A, AAC ou FLAC. Il faut un lien direct vers le fichier, pas vers une page web."
        case is DownloadFailed, is URLError:
            "Téléchargement impossible. Vérifiez le lien et la connexion."
        default:
            "Fichier refusé : \(MusicImporter.reason(for: error))."
        }
    }

    /// Extension à donner au fichier d'après son type MIME, sinon d'après son nom ;
    /// `nil` si ce n'est pas un son pris en charge.
    private static func audioExtension(of response: URLResponse) -> String? {
        let mimeType = response.mimeType.flatMap { UTType(mimeType: $0) }
        if let mimeType, isSupported(mimeType) { return mimeType.preferredFilenameExtension }
        // Une page web n'est pas un son, même si son adresse finit par .mp3.
        if let mimeType, mimeType.conforms(to: .text) { return nil }
        // Type générique (application/octet-stream…) : le nom du fichier décide.
        let nameExtension = URL(filePath: response.suggestedFilename ?? "").pathExtension.lowercased()
        guard let type = UTType(filenameExtension: nameExtension), isSupported(type) else { return nil }
        return nameExtension
    }

    private static func isSupported(_ type: UTType) -> Bool {
        MusicImporter.contentTypes.contains { type.conforms(to: $0) }
    }

    /// Le lien sans espaces autour, s'il commence par https://.
    private static func httpsURL(from link: String) throws -> URL {
        guard let url = URL(string: link.trimmingCharacters(in: .whitespacesAndNewlines)),
              url.scheme?.lowercased() == "https", url.host() != nil else {
            throw InvalidLink()
        }
        return url
    }
}
