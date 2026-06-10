import Foundation
import Combine

/// MVVM ViewModel экрана повтора заказов.
final class ReorderViewModel {

    private let orderHistory: OrderHistoryManager
    private let order: Order
    private var cancellables = Set<AnyCancellable>()

    var onChange: (() -> Void)?

    let title = "Reorder"
    let repeatLastButtonTitle = "Заказать как в прошлый раз"

    init(orderHistory: OrderHistoryManager, order: Order) {
        self.orderHistory = orderHistory
        self.order = order

        orderHistory.$orders
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.onChange?() }
            .store(in: &cancellables)
    }

    // MARK: - Data

    var orders: [PastOrder] { orderHistory.orders }

    var hasOrders: Bool { !orderHistory.orders.isEmpty }

    func order(at index: Int) -> PastOrder? {
        orderHistory.orders.indices.contains(index) ? orderHistory.orders[index] : nil
    }

    // MARK: - Actions

    /// Повторяет самый свежий заказ. Возвращает кол-во добавленных позиций.
    @discardableResult
    func repeatLast() -> Int {
        guard let recent = orderHistory.mostRecent else { return 0 }
        return add(recent)
    }

    @discardableResult
    func reorder(at index: Int) -> Int {
        guard let past = order(at: index) else { return 0 }
        return add(past)
    }

    private func add(_ past: PastOrder) -> Int {
        past.items.forEach { order.add($0) }
        return past.items.count
    }
}
