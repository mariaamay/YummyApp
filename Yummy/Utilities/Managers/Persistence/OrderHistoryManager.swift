import Foundation

/// История оформленных заказов для экрана повтора. Persist в `UserDefaults`.
final class OrderHistoryManager: ObservableObject {

    private let key = "orderHistory"
    private let maxStored = 20
    private let defaults: UserDefaults

    /// Заказы в порядке от свежих к старым.
    @Published private(set) var orders: [PastOrder]

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.orders = Self.load(from: defaults, key: key)
    }

    var mostRecent: PastOrder? { orders.first }

    /// Сохранить только что оформленный заказ.
    func record(items: [FoodItem]) {
        guard !items.isEmpty else { return }
        orders.insert(PastOrder(items: items), at: 0)
        if orders.count > maxStored {
            orders = Array(orders.prefix(maxStored))
        }
        persist()
    }

    // MARK: - Persistence

    private func persist() {
        guard let data = try? JSONEncoder().encode(orders) else { return }
        defaults.set(data, forKey: key)
    }

    private static func load(from defaults: UserDefaults, key: String) -> [PastOrder] {
        guard let data = defaults.data(forKey: key),
              let stored = try? JSONDecoder().decode([PastOrder].self, from: data) else {
            return []
        }
        return stored
    }
}
