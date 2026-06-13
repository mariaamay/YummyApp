import SwiftUI

/// Логика корзины: расчёт стоимости с порогом бесплатной доставки, апселл
/// «People also add», заметка к заказу и оформление. Вью остаётся презентационным.
@MainActor
final class OrderViewModel: ObservableObject {
    /// Заметка для ресторана.
    @Published var note = ""

    private let analytics: AnalyticsService

    private let freeDeliveryThreshold = 100.0
    private let deliveryFee = 2.90
    private let serviceFee = 1.20
    private let maxSuggestions = 8

    init(analytics: AnalyticsService) {
        self.analytics = analytics
    }

    // MARK: - Pricing

    /// Разбивка стоимости по текущей сумме корзины.
    struct Pricing {
        let subtotal: Double
        let deliveryFee: Double
        let serviceFee: Double
        let total: Double
        let isFreeDelivery: Bool
        let freeDeliveryThreshold: Double
        /// Сколько не хватает до бесплатной доставки (0, если уже бесплатно).
        let amountToFree: Double
        /// Доля прогресса до бесплатной доставки [0...1].
        let freeDeliveryProgress: Double
    }

    func pricing(subtotal: Double) -> Pricing {
        let isFree = subtotal >= freeDeliveryThreshold
        let appliedDelivery = isFree ? 0 : deliveryFee
        return Pricing(
            subtotal: subtotal,
            deliveryFee: deliveryFee,
            serviceFee: serviceFee,
            total: subtotal + appliedDelivery + serviceFee,
            isFreeDelivery: isFree,
            freeDeliveryThreshold: freeDeliveryThreshold,
            amountToFree: max(0, freeDeliveryThreshold - subtotal),
            freeDeliveryProgress: min(1, subtotal / freeDeliveryThreshold)
        )
    }

    // MARK: - Suggestions

    /// Апселл: блюда из избранного и прошлых заказов, которых ещё нет в корзине.
    func suggestions(cart: [FoodItem], favorites: [FoodItem], history: [PastOrder]) -> [FoodItem] {
        let inCart = Set(cart.map(\.id))
        let pool = favorites + history.flatMap(\.items)
        var seen = Set<String>()
        var result: [FoodItem] = []
        for item in pool where !inCart.contains(item.id) && seen.insert(item.id).inserted {
            result.append(item)
        }
        return Array(result.prefix(maxSuggestions))
    }

    // MARK: - Checkout

    /// Оформляет заказ: логирует покупку, пишет в историю, чистит корзину и
    /// возвращает данные для шторки отслеживания (или `nil`, если корзина пуста).
    func placeOrder(order: Order, history: OrderHistoryManager) -> TrackedOrder? {
        guard !order.items.isEmpty else { return nil }
        let placed = order.items
        let total = pricing(subtotal: order.totalPrice).total

        analytics.log(.purchase(itemCount: placed.count, value: total))
        history.record(items: placed)
        order.items.removeAll()
        note = ""

        return TrackedOrder(itemCount: placed.count, total: total)
    }
}
