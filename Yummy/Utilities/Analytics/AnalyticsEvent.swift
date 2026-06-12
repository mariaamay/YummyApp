import Foundation

/// Типобезопасные события аналитики. `name`/`parameters` мапятся на Firebase
/// (где можно — на зарезервированные имена: view_item, add_to_cart, purchase, search).
enum AnalyticsEvent {
    case menuViewed
    case categorySelected(title: String)
    case searchPerformed(query: String)
    case viewItem(FoodItem)
    case itemFavorited(FoodItem, source: String)
    case itemUnfavorited(FoodItem, source: String)
    case addToCart(FoodItem, source: String)
    case orderItemRemoved(FoodItem)
    case purchase(itemCount: Int, value: Double)
    case favoritesScreenViewed
    case repeatLastOrder
    case reorderPastOrder(itemCount: Int)
    case notificationsOpened

    var name: String {
        switch self {
        case .menuViewed:            return "menu_viewed"
        case .categorySelected:      return "category_selected"
        case .searchPerformed:       return "search"
        case .viewItem:              return "view_item"
        case .itemFavorited:         return "item_favorited"
        case .itemUnfavorited:       return "item_unfavorited"
        case .addToCart:             return "add_to_cart"
        case .orderItemRemoved:      return "order_item_removed"
        case .purchase:              return "purchase"
        case .favoritesScreenViewed: return "favorites_screen_viewed"
        case .repeatLastOrder:       return "repeat_last_order"
        case .reorderPastOrder:      return "reorder_past_order"
        case .notificationsOpened:   return "notifications_opened"
        }
    }

    var parameters: [String: Any] {
        switch self {
        case .menuViewed, .favoritesScreenViewed, .repeatLastOrder, .notificationsOpened:
            return [:]
        case .categorySelected(let title):
            return ["category": title]
        case .searchPerformed(let query):
            return ["search_term": query]
        case .viewItem(let item):
            return itemParams(item)
        case .itemFavorited(let item, let source), .itemUnfavorited(let item, let source):
            return itemParams(item).merging(["source": source]) { _, new in new }
        case .addToCart(let item, let source):
            return itemParams(item).merging(["source": source]) { _, new in new }
        case .orderItemRemoved(let item):
            return itemParams(item)
        case .purchase(let itemCount, let value):
            return ["item_count": itemCount, "value": value, "currency": "USD"]
        case .reorderPastOrder(let itemCount):
            return ["item_count": itemCount]
        }
    }

    private func itemParams(_ item: FoodItem) -> [String: Any] {
        var params: [String: Any] = [
            "item_id": item.id,
            "item_name": item.name,
            "price": item.price
        ]
        if let category = item.category?.rawValue { params["item_category"] = category }
        return params
    }
}
