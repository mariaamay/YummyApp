import SwiftUI

final class Order: ObservableObject {
    
    @Published var items: [FoodItem] = []
    
    var totalPrice: Double {
        items.reduce(0) { $0 + $1.price }
    }
    
    func add(_ foodItem: FoodItem) {
        items.append(foodItem)
    }

    /// Убирает одну единицу блюда из корзины (для счётчика «−» на карточке).
    func removeOne(_ foodItem: FoodItem) {
        if let idx = items.lastIndex(where: { $0.id == foodItem.id }) {
            items.remove(at: idx)
        }
    }

    /// Полностью убирает позицию из корзины (кнопка «×»).
    func removeAll(of foodItem: FoodItem) {
        items.removeAll { $0.id == foodItem.id }
    }

    /// Сколько единиц блюда сейчас в корзине (для счётчика на карточках).
    func quantity(of foodItem: FoodItem) -> Int {
        items.reduce(0) { $0 + ($1.id == foodItem.id ? 1 : 0) }
    }

    /// Позиции корзины со сгруппированным количеством, в порядке первого добавления.
    var lines: [(item: FoodItem, quantity: Int)] {
        var order: [String] = []
        var map: [String: (item: FoodItem, quantity: Int)] = [:]
        for item in items {
            if map[item.id] == nil { order.append(item.id) }
            map[item.id, default: (item, 0)].quantity += 1
        }
        return order.compactMap { map[$0] }
    }
    
    func deleteItems(at offsets: IndexSet) {
        items.remove(atOffsets: offsets)
    }
}
