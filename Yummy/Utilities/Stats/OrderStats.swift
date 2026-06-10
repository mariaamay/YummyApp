import Foundation

/// Сводная статистика пользователя по заказам — для профиля и рекомендаций.
struct OrderStats {
    let orderCount: Int
    let totalSpent: Double
    let favoriteCategory: MenuCategory?

    static let empty = OrderStats(orderCount: 0, totalSpent: 0, favoriteCategory: nil)

    static func make(orders: [PastOrder], favorites: [FoodItem]) -> OrderStats {
        OrderStats(
            orderCount: orders.count,
            totalSpent: orders.reduce(0) { $0 + $1.totalPrice },
            favoriteCategory: favoriteCategory(orders: orders, favorites: favorites)
        )
    }

    /// Самая частая категория среди заказанных блюд; избранное — как добор.
    static func favoriteCategory(orders: [PastOrder], favorites: [FoodItem]) -> MenuCategory? {
        var counts: [MenuCategory: Int] = [:]
        for order in orders {
            for item in order.items {
                if let category = item.category { counts[category, default: 0] += 1 }
            }
        }
        for item in favorites {
            if let category = item.category { counts[category, default: 0] += 1 }
        }
        return counts.max { $0.value < $1.value }?.key
    }
}
