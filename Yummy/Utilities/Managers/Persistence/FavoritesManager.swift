import Foundation

/// Хранилище избранных блюд. Persist в `UserDefaults` через `Codable`.
/// Один общий инстанс шарится между SwiftUI-экранами и UIKit-координатором.
final class FavoritesManager: ObservableObject {

    private let key = "favorites"
    private let defaults: UserDefaults

    @Published private(set) var favorites: [FoodItem]

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.favorites = Self.load(from: defaults, key: key)
    }

    func isFavorite(_ item: FoodItem) -> Bool {
        favorites.contains { $0.id == item.id }
    }

    func toggle(_ item: FoodItem) {
        if isFavorite(item) {
            remove(item)
        } else {
            favorites.append(item)
            persist()
        }
    }

    func remove(_ item: FoodItem) {
        favorites.removeAll { $0.id == item.id }
        persist()
    }

    func remove(at index: Int) {
        guard favorites.indices.contains(index) else { return }
        favorites.remove(at: index)
        persist()
    }

    // MARK: - Persistence

    private func persist() {
        guard let data = try? JSONEncoder().encode(favorites) else { return }
        defaults.set(data, forKey: key)
    }

    private static func load(from defaults: UserDefaults, key: String) -> [FoodItem] {
        guard let data = defaults.data(forKey: key),
              let items = try? JSONDecoder().decode([FoodItem].self, from: data) else {
            return []
        }
        return items
    }
}
