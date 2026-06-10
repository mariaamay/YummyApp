import Foundation
import Combine

protocol FavoritesNavigating: AnyObject {
    func showReorder()
}

final class FavoritesViewModel {

    private let favoritesManager: FavoritesManager
    private let order: Order
    private let orderHistory: OrderHistoryManager
    private let networkManager: NetworkManagerProtocol
    private weak var coordinator: FavoritesNavigating?
    private var cancellables = Set<AnyCancellable>()

    /// Вызывается при изменении списка избранного — VC перерисовывает таблицу.
    var onChange: (() -> Void)?
    /// Вызывается при обновлении подборки рекомендаций — VC перезагружает карусель.
    var onRecommendationsChange: (() -> Void)?

    /// Топ-rated блюда из любимой категории (без уже виденных).
    private(set) var recommendations: [FoodItem] = []

    let title = "Favorites"

    init(favoritesManager: FavoritesManager,
         order: Order,
         orderHistory: OrderHistoryManager,
         networkManager: NetworkManagerProtocol,
         coordinator: FavoritesNavigating) {
        self.favoritesManager = favoritesManager
        self.order = order
        self.orderHistory = orderHistory
        self.networkManager = networkManager
        self.coordinator = coordinator

        favoritesManager.$favorites
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.onChange?() }
            .store(in: &cancellables)
    }

    // MARK: - Data

    var items: [FoodItem] { favoritesManager.favorites }

    var isEmpty: Bool { favoritesManager.favorites.isEmpty }

    // MARK: - Actions

    /// Добавляет блюдо в корзину. Возвращает имя для подтверждающего алерта.
    @discardableResult
    func addToOrder(_ item: FoodItem) -> String {
        order.add(item)
        return item.name
    }

    func showReorder() {
        coordinator?.showReorder()
    }

    // MARK: - Recommendations

    /// Рекомендации без уже залайканных — чтобы карточка не дублировалась между секциями.
    var visibleRecommendations: [FoodItem] {
        recommendations.filter { !favoritesManager.isFavorite($0) }
    }

    func isFavorite(_ item: FoodItem) -> Bool {
        favoritesManager.isFavorite(item)
    }

    func toggleFavorite(_ item: FoodItem) {
        favoritesManager.toggle(item)
    }

    /// Подбирает топ-rated блюда из любимой категории, исключая уже виденные.
    func loadRecommendations() async {
        let category = OrderStats.favoriteCategory(
            orders: orderHistory.orders,
            favorites: favoritesManager.favorites
        ) ?? .bestFoods

        guard let items = try? await networkManager.fetchItems(for: category) else { return }

        let seen = Set(favoritesManager.favorites.map(\.id))
            .union(orderHistory.orders.flatMap { $0.items.map(\.id) })

        let recs = items
            .filter { !seen.contains($0.id) }
            .sorted { $0.rate > $1.rate }
            .prefix(10)

        await MainActor.run {
            self.recommendations = Array(recs)
            self.onRecommendationsChange?()
        }
    }
}
