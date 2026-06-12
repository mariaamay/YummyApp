import Foundation

/// Краткая сводка оформленного заказа для экрана отслеживания доставки.
struct TrackedOrder: Identifiable {
    let id = UUID()
    let itemCount: Int
    let total: Double
}
