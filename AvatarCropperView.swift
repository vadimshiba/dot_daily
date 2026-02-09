import SwiftUI
import UIKit
import Combine

final class AvatarCropperController: ObservableObject {
    let objectWillChange = ObservableObjectPublisher()
    fileprivate weak var cropperView: CropperView?

    func croppedImage(outputSize: CGFloat) -> UIImage? {
        guard let image = cropperView?.croppedImage() else { return nil }
        return image.resized(to: CGSize(width: outputSize, height: outputSize))
    }
}

struct AvatarCropperView: View {
    let image: UIImage
    let onCancel: () -> Void
    let onSave: (UIImage) -> Void

    @StateObject private var controller = AvatarCropperController()

    private let cropSize: CGFloat = 280
    private let outputSize: CGFloat = 512

    var body: some View {
        ZStack {
            Color.black.opacity(0.8)
                .ignoresSafeArea()

            VStack(spacing: 16) {
                Text("Обрезка аватара")
                    .font(AppTheme.title(18))
                    .foregroundStyle(.white)

                ZStack {
                    CropperRepresentable(image: image.fixedOrientation(), controller: controller)
                        .frame(width: cropSize, height: cropSize)
                        .clipShape(Circle())

                    Circle()
                        .stroke(Color.white.opacity(0.9), lineWidth: 2)
                        .frame(width: cropSize, height: cropSize)
                        .shadow(color: .black.opacity(0.4), radius: 8, x: 0, y: 4)
                }
                .frame(width: cropSize, height: cropSize)

                HStack(spacing: 12) {
                    Button("Отмена") { onCancel() }
                        .buttonStyle(.bordered)
                        .tint(.white.opacity(0.8))
                    Button("Сохранить") {
                        if let cropped = controller.croppedImage(outputSize: outputSize) {
                            onSave(cropped)
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(AppTheme.accent)
                }
            }
            .padding()
        }
    }
}

private struct CropperRepresentable: UIViewRepresentable {
    let image: UIImage
    let controller: AvatarCropperController

    func makeUIView(context: Context) -> CropperView {
        let view = CropperView()
        view.setImage(image)
        controller.cropperView = view
        return view
    }

    func updateUIView(_ uiView: CropperView, context: Context) {
        uiView.setImage(image)
        controller.cropperView = uiView
    }
}

private final class CropperView: UIView, UIScrollViewDelegate {
    private let scrollView = UIScrollView()
    private let imageView = UIImageView()
    private var currentImage: UIImage?

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setup() {
        scrollView.delegate = self
        scrollView.showsVerticalScrollIndicator = false
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.bouncesZoom = true
        scrollView.decelerationRate = .fast
        addSubview(scrollView)
        scrollView.addSubview(imageView)
        imageView.contentMode = .scaleAspectFill
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        scrollView.frame = bounds
        configureZoomScales()
        centerContent()
    }

    func setImage(_ image: UIImage) {
        guard currentImage !== image else { return }
        currentImage = image
        imageView.image = image
        imageView.frame = CGRect(origin: .zero, size: image.size)
        scrollView.contentSize = image.size
        configureZoomScales()
        scrollView.zoomScale = scrollView.minimumZoomScale
        centerContent()
    }

    private func configureZoomScales() {
        guard let image = currentImage else { return }
        let xScale = bounds.size.width / image.size.width
        let yScale = bounds.size.height / image.size.height
        let minScale = max(xScale, yScale)
        scrollView.minimumZoomScale = minScale
        scrollView.maximumZoomScale = minScale * 4
    }

    private func centerContent() {
        let scrollBounds = scrollView.bounds.size
        let contentSize = scrollView.contentSize
        let offsetX = max((contentSize.width * scrollView.zoomScale - scrollBounds.width) / 2, 0)
        let offsetY = max((contentSize.height * scrollView.zoomScale - scrollBounds.height) / 2, 0)
        scrollView.contentOffset = CGPoint(x: offsetX, y: offsetY)
    }

    func viewForZooming(in scrollView: UIScrollView) -> UIView? {
        imageView
    }

    func croppedImage() -> UIImage? {
        guard let image = currentImage else { return nil }
        let scale = image.size.width / (imageView.frame.width)
        let visibleRect = CGRect(
            x: scrollView.contentOffset.x * scale,
            y: scrollView.contentOffset.y * scale,
            width: scrollView.bounds.size.width * scale,
            height: scrollView.bounds.size.height * scale
        ).integral

        guard let cgImage = image.cgImage,
              let cropped = cgImage.cropping(to: visibleRect) else {
            return nil
        }
        return UIImage(cgImage: cropped, scale: image.scale, orientation: .up)
    }
}

private extension UIImage {
    func fixedOrientation() -> UIImage {
        if imageOrientation == .up { return self }
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { _ in
            draw(in: CGRect(origin: .zero, size: size))
        }
    }

    func resized(to size: CGSize) -> UIImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { _ in
            draw(in: CGRect(origin: .zero, size: size))
        }
    }
}
