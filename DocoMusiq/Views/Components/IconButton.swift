import SwiftUI

/// Bouton-icône avec une zone tactile d'au moins 44 × 44 pt et un libellé pour VoiceOver.
/// `isActive` ajoute un fond circulaire : l'état ne repose pas que sur la couleur.
struct IconButton: View {
    let title: String
    let systemImage: String
    var size: CGFloat = 22
    var isActive = false
    let action: () -> Void

    init(_ title: String, systemImage: String, size: CGFloat = 22, isActive: Bool = false, action: @escaping () -> Void) {
        self.title = title
        self.systemImage = systemImage
        self.size = size
        self.isActive = isActive
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: size))
                .frame(minWidth: 44, minHeight: 44)
                .background {
                    if isActive {
                        Circle().fill(Color.primary.opacity(0.2))
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}
