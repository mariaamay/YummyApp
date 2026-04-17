protocol NetworkManagerProtocol {
    func fetchItems(for category: MenuCategory) async throws -> [FoodItem]
}
