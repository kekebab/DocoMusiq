import Foundation
import Testing
@testable import DocoMusiq

/// Les téléchargements passent par `StubServer` : aucun accès réseau pendant les tests.
struct LinkImporterTests {
    /// Dossier vide, différent pour chaque test.
    private let music = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    private let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubServer.self]
        return URLSession(configuration: configuration)
    }()

    @Test("Lien direct vers un MP3 : téléchargé, copié dans l'app, tags lus")
    func importsDirectLink() async throws {
        let track = try await LinkImporter.importFile(from: " https://exemple.test/test-a.mp3\n",
                                                      into: music, session: session)
        #expect(track.title == "Test A")
        #expect(track.artist == "DocoMusiq")
        #expect(track.url.pathExtension == "mp3")
        let path = track.url.path(percentEncoded: false)
        #expect(path.hasPrefix(music.path(percentEncoded: false)))
        #expect(FileManager.default.fileExists(atPath: path))
    }

    @Test("Type générique (application/octet-stream) : l'extension du lien décide")
    func genericTypeUsesLinkExtension() async throws {
        let track = try await LinkImporter.importFile(from: "https://exemple.test/generique/test-a.mp3",
                                                      into: music, session: session)
        #expect(track.title == "Test A")
    }

    @Test("Page web, même si l'adresse finit par .mp3 : refusée")
    func rejectsWebPage() async {
        await #expect(throws: LinkImporter.NotAudio.self) {
            try await LinkImporter.importFile(from: "https://exemple.test/page/test-a.mp3",
                                              into: music, session: session)
        }
    }

    @Test("Fichier absent du serveur (404) : téléchargement impossible")
    func rejectsMissingFile() async {
        await #expect(throws: LinkImporter.DownloadFailed.self) {
            try await LinkImporter.importFile(from: "https://exemple.test/absent.mp3",
                                              into: music, session: session)
        }
    }

    @Test("Texte qui n'est pas un lien https : refusé sans téléchargement",
          arguments: ["pas un lien", "http://exemple.test/test-a.mp3", ""])
    func rejectsInvalidLink(_ link: String) async {
        await #expect(throws: LinkImporter.InvalidLink.self) {
            try await LinkImporter.importFile(from: link, into: music, session: session)
        }
    }

    @Test("Aperçu d'un lien direct : nom, format et taille, sans télécharger le fichier")
    func previewsDirectLink() async throws {
        let file = try await LinkImporter.preview(for: "https://exemple.test/test-a.mp3", session: session)
        #expect(file.name == "test-a")
        #expect(file.format == "MP3")
        #expect(file.size == 243_066)
    }

    @Test("Aperçu d'une page web, même si l'adresse finit par .mp3 : refusée")
    func previewRejectsWebPage() async {
        await #expect(throws: LinkImporter.NotAudio.self) {
            try await LinkImporter.preview(for: "https://exemple.test/page/test-a.mp3", session: session)
        }
    }

    @Test("Serveur qui refuse la requête d'aperçu : aperçu d'après l'adresse, le téléchargement vérifiera")
    func previewFallsBackToAddress() async throws {
        let file = try await LinkImporter.preview(for: "https://exemple.test/absent.mp3", session: session)
        #expect(file.name == "absent")
        #expect(file.format == "MP3")
        #expect(file.size == nil)
    }
}

/// Faux serveur web. La réponse dépend du chemin demandé :
/// - `/test-a.mp3` : le MP3 « Test A », en audio/mpeg ;
/// - `/generique/test-a.mp3` : le même MP3, en application/octet-stream ;
/// - `/page/test-a.mp3` : une page HTML ;
/// - tout autre chemin : erreur 404.
/// Chaque réponse indique sa taille (Content-Length), comme un vrai serveur.
private final class StubServer: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let url = request.url, let client else { return }
        let (status, contentType, body) = Self.reply(to: url.path())
        let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1",
                                       headerFields: ["Content-Type": contentType, "Content-Length": "\(body.count)"])!
        client.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client.urlProtocol(self, didLoad: body)
        client.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}

    private static func reply(to path: String) -> (status: Int, contentType: String, body: Data) {
        let testA = TestAudio.urls.first.flatMap { try? Data(contentsOf: $0) } ?? Data()
        switch path {
        case "/test-a.mp3": return (200, "audio/mpeg", testA)
        case "/generique/test-a.mp3": return (200, "application/octet-stream", testA)
        case "/page/test-a.mp3": return (200, "text/html", Data("<html><body>Vidéo</body></html>".utf8))
        default: return (404, "text/html", Data())
        }
    }
}
