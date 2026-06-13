import SwiftUI

/// Логика экрана «Все блюда»: избранное, корзина, открытие детали + аналитика.
/// Состояние показа детали живёт здесь; менеджеры передаются в экшены параметром
/// (вью наблюдает их через `@EnvironmentObject` для реактивной отрисовки карточек).
@MainActor
final class AllDishesListViewModel: ObservableObject {

    @Published var selected: FoodItem?
    @Published var showingDetail = false

    private let analytics: AnalyticsService

    init(analytics: AnalyticsService) {
        self.analytics = analytics
    }

    func toggleFavorite(_ item: FoodItem, favoritesManager: FavoritesManager) {
        let wasFavorite = favoritesManager.isFavorite(item)
        favoritesManager.toggle(item)
        analytics.log(wasFavorite ? .itemUnfavorited(item, source: "all_dishes")
                                  : .itemFavorited(item, source: "all_dishes"))
    }

    func addToCart(_ item: FoodItem, order: Order) {
        order.add(item)
        analytics.log(.addToCart(item, source: "all_dishes"))
    }

    func removeFromCart(_ item: FoodItem, order: Order) {
        order.removeOne(item)
        analytics.log(.orderItemRemoved(item))
    }

    func open(_ item: FoodItem) {
        selected = item
        showingDetail = true
        analytics.log(.viewItem(item))
    }
}
