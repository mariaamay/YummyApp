import Foundation

/// Сохранённые адреса доставки и текущий выбранный адрес. Persist в `UserDefaults`.
@MainActor final class DeliveryAddressStore: ObservableObject {

    private let listKey = "savedAddresses"
    private let currentKey = "manualDeliveryAddress"   // тот же ключ, что читает Home
    private let defaults: UserDefaults

    @Published private(set) var addresses: [String]
    /// Текущий адрес доставки. Пустая строка — адрес не задан (Home использует геолокацию).
    @Published private(set) var current: String

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        var list = defaults.stringArray(forKey: listKey) ?? []
        let cur = defaults.string(forKey: currentKey) ?? ""
        // Уже выбранный ранее адрес тоже должен быть в списке сохранённых.
        if !cur.isEmpty && !list.contains(cur) { list.insert(cur, at: 0) }
        self.addresses = list
        self.current = cur
    }

    /// Добавляет адрес (если новый) и делает его текущим.
    func addAndSelect(_ address: String) {
        let trimmed = address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if !addresses.contains(trimmed) {
            addresses.insert(trimmed, at: 0)
            persistList()
        }
        select(trimmed)
    }

    func select(_ address: String) {
        current = address
        defaults.set(address, forKey: currentKey)
    }

    func remove(at offsets: IndexSet) {
        let removed = offsets.map { addresses[$0] }
        addresses.remove(atOffsets: offsets)
        persistList()
        if removed.contains(current) {
            select(addresses.first ?? "")
        }
    }

    private func persistList() {
        defaults.set(addresses, forKey: listKey)
    }
}
