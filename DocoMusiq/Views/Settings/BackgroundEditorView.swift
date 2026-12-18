import SwiftUI
import UIKit

/// Réglage de l'image de fond : sa taille et l'endroit montré. Elle y apparaît comme derrière les listes :
/// en plein écran et sous le même voile.
struct BackgroundEditorView: View {
    let image: UIImage
    @State var placement: BackgroundPlacement
    let onSave: (BackgroundPlacement) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            PhotoPlacer(image: image, placement: $placement)
                .overlay { BackgroundVeil().allowsHitTesting(false) }
                .ignoresSafeArea()
                .safeAreaInset(edge: .bottom) { sizeBar }
                .navigationTitle("Taille et position")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Annuler") { dismiss() }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Enregistrer") {
                            onSave(placement)
                            dismiss()
                        }
                    }
                }
        }
    }

    /// Le curseur fait la même chose que le pincement, pour qui ne peut pas pincer.
    private var sizeBar: some View {
        VStack(spacing: 8) {
            Text("Pincez l'image pour changer sa taille, faites-la glisser pour choisir l'endroit.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Slider(value: $placement.zoom, in: BackgroundPlacement.zoomRange) {
                Text("Taille")
            } minimumValueLabel: {
                Image(systemName: "minus.magnifyingglass")
            } maximumValueLabel: {
                Image(systemName: "plus.magnifyingglass")
            }
        }
        .padding()
        .background(.bar)
    }
}

private struct PhotoPlacer: UIViewRepresentable {
    let image: UIImage
    @Binding var placement: BackgroundPlacement

    func makeUIView(context: Context) -> PhotoScrollView {
        PhotoScrollView(image: image) { placement = $0 }
    }

    func updateUIView(_ scrollView: PhotoScrollView, context: Context) {
        scrollView.show(placement)
    }
}

/// L'image dans un UIScrollView, comme dans Photos : pincer l'agrandit, glisser la déplace.
/// Son échelle la plus petite remplit l'écran : l'image le couvre toujours en entier.
final class PhotoScrollView: UIScrollView, UIScrollViewDelegate {
    private let imageView: UIImageView
    /// Appelé quand un geste a changé la taille ou la position.
    private let onChange: (BackgroundPlacement) -> Void
    private var placement = BackgroundPlacement()
    /// Taille d'écran pour laquelle l'image est placée ; zéro si elle doit l'être à nouveau.
    private var placedSize = CGSize.zero

    init(image: UIImage, onChange: @escaping (BackgroundPlacement) -> Void) {
        imageView = UIImageView(image: image)
        self.onChange = onChange
        super.init(frame: .zero)
        addSubview(imageView)
        contentSize = image.size
        contentInsetAdjustmentBehavior = .never
        showsHorizontalScrollIndicator = false
        showsVerticalScrollIndicator = false
        delegate = self
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) n'est pas utilisé")
    }

    func show(_ placement: BackgroundPlacement) {
        guard placement != self.placement else { return }
        self.placement = placement
        placedSize = .zero
        setNeedsLayout()
    }

    /// Place l'image au premier affichage, après `show(_:)` et quand l'iPhone tourne.
    override func layoutSubviews() {
        super.layoutSubviews()
        guard placedSize != bounds.size else { return }
        let image = imageView.bounds.size
        let frame = placement.frame(of: image, in: bounds.size)
        minimumZoomScale = BackgroundPlacement().frame(of: image, in: bounds.size).width / image.width
        maximumZoomScale = minimumZoomScale * BackgroundPlacement.zoomRange.upperBound
        zoomScale = frame.width / image.width
        contentOffset = CGPoint(x: -frame.minX, y: -frame.minY)
        placedSize = bounds.size
    }

    func viewForZooming(in scrollView: UIScrollView) -> UIView? { imageView }
    func scrollViewDidScroll(_ scrollView: UIScrollView) { readPlacement() }
    func scrollViewDidZoom(_ scrollView: UIScrollView) { readPlacement() }

    private func readPlacement() {
        // Tailles différentes : c'est `layoutSubviews` qui place l'image, pas un geste.
        guard placedSize == bounds.size else { return }
        let zoomRange = BackgroundPlacement.zoomRange
        placement = BackgroundPlacement(
            zoom: min(max(zoomScale / minimumZoomScale, zoomRange.lowerBound), zoomRange.upperBound),
            x: (contentOffset.x + bounds.width / 2) / contentSize.width,
            y: (contentOffset.y + bounds.height / 2) / contentSize.height)
        onChange(placement)
    }
}
