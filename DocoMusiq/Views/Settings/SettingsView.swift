import PhotosUI
import SwiftUI

/// Réglages : image de fond de l'app.
struct SettingsView: View {
    @Environment(AppBackground.self) private var background
    /// Photo choisie, le temps de la charger : elle peut être à télécharger depuis iCloud.
    @State private var photo: PhotosPickerItem?
    @State private var isShowingFailure = false
    @State private var isAdjusting = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        PhotosPicker(background.image == nil ? "Choisir une image de fond" : "Changer l'image de fond",
                                     selection: $photo, matching: .images)
                            .disabled(photo != nil)
                        if photo != nil {
                            Spacer()
                            ProgressView()
                        }
                    }
                    .appRowBackground()
                    if background.image != nil {
                        Button("Régler la taille et la position") { isAdjusting = true }
                            .disabled(photo != nil)
                            .appRowBackground()
                        Button("Retirer l'image de fond", role: .destructive) { background.removeImage() }
                            .appRowBackground()
                    }
                }
            }
            .appBackground()
            .navigationTitle("Réglages")
            .onChange(of: photo) { _, photo in
                guard let photo else { return }
                Task { await use(photo) }
            }
            .alert("Cette image n'a pas pu être ouverte", isPresented: $isShowingFailure) {
                Button("OK") {}
            } message: {
                Text("Si la photo est dans iCloud, vérifiez la connexion. Sinon, choisissez-en une autre.")
            }
            .fullScreenCover(isPresented: $isAdjusting) {
                if let image = background.image {
                    BackgroundEditorView(image: image, placement: background.placement) { background.setPlacement($0) }
                }
            }
        }
    }

    private func use(_ photo: PhotosPickerItem) async {
        defer { self.photo = nil }
        do {
            guard let data = try await photo.loadTransferable(type: Data.self) else {
                throw AppBackground.UnreadableImage()
            }
            try await background.setImage(from: data)
        } catch {
            isShowingFailure = true
        }
    }
}
