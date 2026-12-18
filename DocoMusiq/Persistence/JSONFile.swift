import Foundation
import os

private let logger = Logger(subsystem: "DocoMusiq", category: "Persistence")

/// Un fichier JSON lu et écrit hors du thread principal.
/// Les écritures passent l'une après l'autre : la dernière enregistrée est toujours la plus récente.
@MainActor
final class JSONFile<Value: Codable & Sendable> {
    private let url: URL
    private var lastWrite: Task<Void, Never>?

    init(url: URL) {
        self.url = url
    }

    /// `nil` si le fichier n'existe pas encore ou s'il est illisible.
    func load() async -> Value? {
        await Disk.read(from: url)
    }

    func save(_ value: Value) {
        let previous = lastWrite
        let url = self.url
        lastWrite = Task {
            await previous?.value
            await Disk.write(value, to: url)
        }
    }

    /// Attend que les écritures en cours soient terminées.
    func flush() async {
        await lastWrite?.value
    }
}

/// Accès disque, toujours sur le pool de threads concurrent.
private enum Disk {
    @concurrent
    static func read<Value: Decodable & Sendable>(from url: URL) async -> Value? {
        guard FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) else { return nil }
        do {
            return try JSONDecoder().decode(Value.self, from: Data(contentsOf: url))
        } catch {
            // Mis de côté plutôt qu'écrasé à la prochaine sauvegarde : les données restent récupérables.
            let name = url.deletingPathExtension().lastPathComponent
            let backup = url.deletingLastPathComponent().appending(
                path: "\(name).illisible-\(Int(Date.now.timeIntervalSince1970)).json", directoryHint: .notDirectory)
            try? FileManager.default.moveItem(at: url, to: backup)
            logger.error("\(url.lastPathComponent, privacy: .public) illisible, renommé \(backup.lastPathComponent, privacy: .public) : \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }

    @concurrent
    static func write<Value: Encodable & Sendable>(_ value: Value, to url: URL) async {
        do {
            let data = try JSONEncoder().encode(value)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            // Atomique : un fichier à moitié écrit ne remplace jamais le précédent.
            try data.write(to: url, options: .atomic)
        } catch {
            logger.error("Enregistrement de \(url.lastPathComponent, privacy: .public) impossible : \(error.localizedDescription, privacy: .public)")
        }
    }
}
