import SwiftUI

/// Trois onglets (Bibliothèque, Playlists, Réglages), le mini-lecteur au-dessus,
/// et le lecteur plein écran en feuille.
struct RootView: View {
    @State private var isPlayerPresented = false

    var body: some View {
        TabView {
            LibraryView()
                .legacyMiniPlayerInset { isPlayerPresented = true }
                .tabItem { Label("Bibliothèque", systemImage: "square.stack.fill") }
            PlaylistsView()
                .legacyMiniPlayerInset { isPlayerPresented = true }
                .tabItem { Label("Playlists", systemImage: "music.note.list") }
            SettingsView()
                .legacyMiniPlayerInset { isPlayerPresented = true }
                .tabItem { Label("Réglages", systemImage: "gearshape.fill") }
        }
        .miniPlayerAccessory { isPlayerPresented = true }
        .sheet(isPresented: $isPlayerPresented) {
            PlayerView()
                .presentationDragIndicator(.visible)
        }
    }
}
