import UIKit

extension UIImageView {

    private static let placeholder = UIImage(named: "food-placeholder")

    /// Асинхронно подгружает картинку по URL, переиспользуя общий `ImageMemoryCache`.
    /// Защищён от reuse-гонки в переиспользуемых ячейках: перед установкой проверяет,
    /// что ожидаемый url совпадает с актуальным.
    func setRemoteImage(_ urlString: String) {
        // Запоминаем, какой url эта imageView должна показать прямо сейчас.
        currentRemoteImageURL = urlString

        if let cached = ImageMemoryCache.shared.image(for: urlString) {
            image = cached
            return
        }

        image = Self.placeholder

        guard let url = URL(string: urlString) else { return }

        Task { [weak self] in
            do {
                let (data, _) = try await URLSession.shared.data(from: url)
                guard let uiImage = UIImage(data: data) else { return }
                ImageMemoryCache.shared.set(uiImage, for: urlString)

                await MainActor.run {
                    guard let self, self.currentRemoteImageURL == urlString else { return }
                    self.image = uiImage
                }
            } catch {
                // Оставляем плейсхолдер.
            }
        }
    }

    // MARK: - Associated url token

    private static var urlKey: UInt8 = 0

    private var currentRemoteImageURL: String? {
        get { objc_getAssociatedObject(self, &Self.urlKey) as? String }
        set { objc_setAssociatedObject(self, &Self.urlKey, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC) }
    }
}
