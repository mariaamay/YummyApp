import Foundation
import Combine

protocol FavoritesNavigating: AnyObject {
    func showProfile()
}

/// Причина рекомендации — текст для плашки + тип (под него подбирается цвет в ячейке).
enum RecommendationReason {
    case becauseYouLove(category: String)
    case popular
    case breakfast
    case lunch
    case dinner

    var text: String {
        switch self {
        case .becauseYouLove(let category): return String(localized: "Because you love")
        case .popular: return String(localized: "Popular")
        case .breakfast: return String(localized: "Perfect for breakfast")
        case .lunch: return String(localized: "Perfect for lunch")
        case .dinner: return String(localized: "Perfect for dinner")
        }
    }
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

    let title = String(localized: "Favorites")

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

        orderHistory.$orders
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.onChange?() }
            .store(in: &cancellables)
    }

    // MARK: - Data

    var items: [FoodItem] { favoritesManager.favorites }

    /// Прошлые заказы (новые сверху) — показываем на экране Favorites с их составом.
    var pastOrders: [PastOrder] { orderHistory.orders }

    var isEmpty: Bool {
        favoritesManager.favorites.isEmpty && orderHistory.orders.isEmpty
    }

    // MARK: - Actions

    /// Добавляет блюдо в корзину. Возвращает имя для подтверждающего алерта.
    @discardableResult
    func addToOrder(_ item: FoodItem) -> String {
        order.add(item)
        return item.name
    }

    /// Повторяет прошлый заказ — добавляет все его позиции в корзину. Возвращает их количество.
    @discardableResult
    func reorder(_ pastOrder: PastOrder) -> Int {
        pastOrder.items.forEach { order.add($0) }
        return pastOrder.items.count
    }

    func showProfile() {
        coordinator?.showProfile()
    }

    // MARK: - Recommendations

    /// Рекомендации без уже залайканных — чтобы карточка не дублировалась между секциями.
    var visibleRecommendations: [FoodItem] {
        recommendations.filter { !favoritesManager.isFavorite($0) }
    }

    /// Причина рекомендации. Чередуем по индексу, чтобы причины были перемешаны
    /// (иначе все блюда из любимой категории дали бы только «Because you love»):
    /// каждое 1-е — Popular, 2-е — Because you love, 3-е — по времени суток.
    func recommendationReason(for item: FoodItem, at index: Int) -> RecommendationReason {
        switch index % 3 {
        case 0:
            return .popular
        case 1:
            if let category = item.category {
                return .becauseYouLove(category: category.title)
            }
            return mealTimeReason()
        default:
            return mealTimeReason()
        }
    }

    private func mealTimeReason() -> RecommendationReason {
        switch Calendar.current.component(.hour, from: Date()) {
        case 5..<11: return .breakfast
        case 11..<16: return .lunch
        default: return .dinner
        }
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
