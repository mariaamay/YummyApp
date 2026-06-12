import Foundation
import Combine

protocol FavoritesNavigating: AnyObject {
    func showProfile()
    func showDetail(for item: FoodItem)
    func showDishes(title: String, items: [FoodItem])
    func showOrderDetail(_ order: PastOrder)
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
        case .becauseYouLove: return String(localized: "Because you love")
        case .popular: return String(localized: "Popular")
        case .breakfast: return String(localized: "Perfect for breakfast")
        case .lunch: return String(localized: "Perfect for lunch")
        case .dinner: return String(localized: "Perfect for dinner")
        }
    }

    /// SF Symbol для иконки на плашке.
    var iconName: String {
        switch self {
        case .becauseYouLove: return "sparkles"
        case .popular: return "flame.fill"
        case .breakfast, .lunch, .dinner: return "clock.fill"
        }
    }
}

/// Вкладки сегмент-контрола в шапке экрана.
enum FavoritesTabFilter: Int, CaseIterable {
    case forYou, liked, pastOrders

    var title: String {
        switch self {
        case .forYou: return String(localized: "For You")
        case .liked: return String(localized: "Liked")
        case .pastOrders: return String(localized: "Past Orders")
        }
    }

    var iconName: String {
        switch self {
        case .forYou: return "heart.fill"
        case .liked: return "heart"
        case .pastOrders: return "clock.arrow.circlepath"
        }
    }
}

/// Уровень лояльности пользователя.
enum LoyaltyLevel {
    case bronze, silver, gold

    var title: String {
        switch self {
        case .bronze: return String(localized: "Bronze")
        case .silver: return String(localized: "Silver")
        case .gold: return String(localized: "Gold")
        }
    }
}

final class FavoritesViewModel {

    private let favoritesManager: FavoritesManager
    private let order: Order
    private let orderHistory: OrderHistoryManager
    private let networkManager: NetworkManagerProtocol
    private let analytics: AnalyticsService
    private weak var coordinator: FavoritesNavigating?
    private var cancellables = Set<AnyCancellable>()

    /// Вызывается при изменении списка избранного — VC перерисовывает таблицу.
    var onChange: (() -> Void)?
    /// Вызывается при обновлении подборки рекомендаций — VC перезагружает карусель.
    var onRecommendationsChange: (() -> Void)?

    /// Топ-rated блюда из любимой категории (без уже виденных).
    private(set) var recommendations: [FoodItem] = []

    /// Выбранная вкладка сегмент-контрола в шапке.
    var selectedTab: FavoritesTabFilter = .forYou

    let title = String(localized: "Favorites")
    let subtitle = String(localized: "Your personal food space")

    init(favoritesManager: FavoritesManager,
         order: Order,
         orderHistory: OrderHistoryManager,
         networkManager: NetworkManagerProtocol,
         analytics: AnalyticsService,
         coordinator: FavoritesNavigating) {
        self.favoritesManager = favoritesManager
        self.order = order
        self.orderHistory = orderHistory
        self.networkManager = networkManager
        self.analytics = analytics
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

    /// Добавляет блюдо в корзину. Возвращает, сколько таких блюд уже в заказе
    /// (для счётчика-оверлея на карточке).
//    @discardableResult
    func addToOrder(_ item: FoodItem) -> Int {
        order.add(item)
        analytics.log(.addToCart(item, source: "favorites"))
        return orderCount(item)
    }

    /// Экран Favorites показан — для аналитики (зовётся из VC).
    func screenViewed() {
        analytics.log(.favoritesScreenViewed)
    }

    /// Сколько раз это блюдо уже добавлено в текущий заказ.
    func orderCount(_ item: FoodItem) -> Int {
        order.items.filter { $0.id == item.id }.count
    }

    /// Убирает одну единицу блюда из корзины. Возвращает оставшееся количество.
    @discardableResult
    func decrementOrder(_ item: FoodItem) -> Int {
        order.removeOne(item)
        return orderCount(item)
    }

    /// Повторяет прошлый заказ — добавляет все его позиции в корзину.
    func reorder(_ pastOrder: PastOrder) {
        pastOrder.items.forEach { order.add($0) }
        analytics.log(.reorderPastOrder(itemCount: pastOrder.items.count))
    }

    func showProfile() {
        coordinator?.showProfile()
    }

    /// Тап по карточке блюда — открываем детальный экран (а не добавляем в заказ).
    func openDetail(_ item: FoodItem) {
        analytics.log(.viewItem(item))
        coordinator?.showDetail(for: item)
    }

    /// Тап по карточке прошлого заказа — открываем состав заказа (без повторного заказа).
    func openPastOrder(_ order: PastOrder) {
        coordinator?.showOrderDetail(order)
    }

    /// «See all» в блоке рекомендаций — открываем грид со всеми рекомендациями.
    func showAllRecommendations() {
        coordinator?.showDishes(title: String(localized: "Recommended for you"), items: recommendations)
    }

    // MARK: - Greeting / Stats

    private var stats: OrderStats {
        OrderStats.make(orders: orderHistory.orders, favorites: favoritesManager.favorites)
    }

    /// Имя из сохранённого профиля (если есть).
    private var userName: String {
        guard let data = UserDefaults.standard.data(forKey: "user"),
              let user = try? JSONDecoder().decode(User.self, from: data),
              !user.firstName.isEmpty else { return "" }
        return user.firstName
    }

    /// Приветствие по времени суток: «Good evening, Aigerim! 👋».
    var greetingTitle: String {
        let name = userName.isEmpty ? "👋" : "\(userName)! 👋"
        switch Calendar.current.component(.hour, from: Date()) {
        case 5..<12:  return String(localized: "Good morning, \(name)")
        case 12..<17: return String(localized: "Good afternoon, \(name)")
        default:      return String(localized: "Good evening, \(name)")
        }
    }

    /// Подсказка под приветствием: «You usually order dinner at this time…».
    var greetingSubtitle: String {
        let meal: String
        switch Calendar.current.component(.hour, from: Date()) {
        case 5..<11:  meal = String(localized: "breakfast")
        case 11..<16: meal = String(localized: "lunch")
        default:      meal = String(localized: "dinner")
        }
        return String(localized: "You usually order \(meal) at this time.")
            + "\n" + String(localized: "How about something delicious today?")
    }

    var orderCountText: String { "\(stats.orderCount)" }
    var totalSpentText: String { String(format: "$%.0f", stats.totalSpent) }

    var loyaltyLevel: LoyaltyLevel {
        switch stats.orderCount {
        case 20...: return .gold
        case 8...:  return .silver
        default:    return .bronze
        }
    }

    /// Очки лояльности для бейджа под аватаром.
    var loyaltyPoints: Int {
        stats.orderCount * 50 + Int(stats.totalSpent.rounded())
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
        let wasFavorite = favoritesManager.isFavorite(item)
        favoritesManager.toggle(item)
        analytics.log(wasFavorite ? .itemUnfavorited(item, source: "favorites")
                                  : .itemFavorited(item, source: "favorites"))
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
