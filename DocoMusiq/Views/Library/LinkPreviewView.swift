import SwiftUI

/// Aperçu d'un lien avant le téléchargement : nom, format et taille du fichier audio.
struct LinkPreviewView: View {
    let link: String
    /// Appelé quand on confirme le téléchargement ; la feuille se ferme ensuite.
    let onDownload: (AudioFilePreview) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var result: Result<AudioFilePreview, any Error>?

    var body: some View {
        NavigationStack {
            Group {
                switch result {
                case nil:
                    ProgressView("Chargement de l'aperçu…")
                case .failure(let error)?:
                    ContentUnavailableView("Aperçu impossible", systemImage: "exclamationmark.triangle",
                                           description: Text(LinkImporter.reason(for: error)))
                case .success(let file)?:
                    List {
                        FileRow(file: file)
                    }
                    .safeAreaInset(edge: .bottom) {
                        downloadBar(for: file)
                    }
                }
            }
            .navigationTitle("Aperçu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") { dismiss() }
                }
            }
        }
        .task {
            do {
                result = .success(try await LinkImporter.preview(for: link))
            } catch {
                result = .failure(error)
            }
        }
    }

    private func downloadBar(for file: AudioFilePreview) -> some View {
        Button {
            onDownload(file)
            dismiss()
        } label: {
            Text("Télécharger")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .padding()
        .background(.bar)
    }
}

/// Ligne d'un fichier audio : nom, format et taille.
private struct FileRow: View {
    let file: AudioFilePreview

    var body: some View {
        HStack(spacing: 12) {
            ArtworkImage(image: nil, cornerRadius: 48 * 0.15)
                .frame(width: 48, height: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(file.name)
                    .lineLimit(2)
                Text([file.format.isEmpty ? "Format inconnu" : file.format,
                      file.size.map { $0.formatted(.byteCount(style: .file)) } ?? "Taille inconnue"]
                    .joined(separator: " · "))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
