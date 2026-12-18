import SwiftUI

@main
struct DocoMusiqApp: App {
    /// L'unique lecteur de l'app, partagé avec toutes les vues.
    @State private var player = PlayerController(storage: .standard)
    @State private var library = Library(storage: .standard)
    @State private var background = AppBackground(storage: .standard)

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(player)
                .environment(library)
                .environment(background)
                .task {
                    try? StorageDirectory.standard.excludeFromBackup()
                    await library.load()
                    await player.restoreLastSession(from: library.tracks)
                }
        }
    }
}
