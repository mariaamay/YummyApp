import SwiftUI
import UIKit

final class ImageMemoryCache {
    static let shared = ImageMemoryCache()

    private let cache = NSCache<NSString, UIImage>()
    private let queue = DispatchQueue(label: "com.yummy.image.cache", attributes: .concurrent)

    private init() {}

    func image(for key: String) -> UIImage? {
        queue.sync {
            cache.object(forKey: key as NSString)
        }
    }

    func set(_ image: UIImage, for key: String) {
        queue.async(flags: .barrier) {
            self.cache.setObject(image, forKey: key as NSString)
        }
    }
}

@MainActor
final class ImageLoader: ObservableObject {

    @Published var image: Image? = nil

    func load(fromURLString urlString: String) {
        if let cachedImage = ImageMemoryCache.shared.image(for: urlString) {
            image = Image(uiImage: cachedImage)
            return
        }

        guard let url = URL(string: urlString) else { return }

        Task {
            do {
                let (data, _) = try await URLSession.shared.data(from: url)
                guard let uiImage = UIImage(data: data) else { return }

                ImageMemoryCache.shared.set(uiImage, for: urlString)
                image = Image(uiImage: uiImage)
            } catch {
                image = nil
            }
        }
    }
}

struct RemoteImage: View {

    var image: Image?

    var body: some View {
        image?.resizable() ?? Image("food-placeholder").resizable()
    }
}

struct FoodItemRemoteImage: View {

    @StateObject var imageLoader = ImageLoader()
    let urlString: String

    var body: some View {
        RemoteImage(image: imageLoader.image)
            .onAppear { imageLoader.load(fromURLString: urlString) }
    }
}
