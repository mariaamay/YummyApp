import Foundation

/// Снимок ранее оформленного заказа для экрана повтора (Reorder).
struct PastOrder: Codable, Identifiable, Hashable {
    let id: UUID
    let date: Date
    let items: [FoodItem]

    init(id: UUID = UUID(), date: Date = Date(), items: [FoodItem]) {
        self.id = id
        self.date = date
        self.items = items
    }

    var totalPrice: Double {
        items.reduce(0) { $0 + $1.price }
    }

    var itemCount: Int { items.count }
}
