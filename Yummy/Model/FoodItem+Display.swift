import Foundation

/// Витринные подписи для карточек: модель не отдаёт «ресторан» и «время доставки»,
/// поэтому генерируем их детерминированно по id блюда — чтобы UI совпадал с дизайном
/// и значения не «прыгали» между перерисовками.
extension FoodItem {

    private static let restaurants = [
        "Sushi House", "Pasta Mia", "Burger Hub", "Pizza Time",
        "Poke Island", "Ramen Kazu", "Drink Bar", "Green Bowl",
        "Spice Route", "Urban Eats"
    ]

    private var stableHash: Int {
        abs(id.unicodeScalars.reduce(5381) { ($0 &* 33) &+ Int($1.value) })
    }

    /// Псевдо-название ресторана (вторая строка на карточке).
    var restaurantName: String {
        Self.restaurants[stableHash % Self.restaurants.count]
    }

    /// Оценка времени доставки, например «15–25 мин».
    var deliveryEstimate: String {
        let low = 10 + (stableHash % 4) * 5      // 10, 15, 20, 25
        return String(localized: "\(low)–\(low + 10) min")
    }
}
