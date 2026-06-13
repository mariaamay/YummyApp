import SwiftUI

@MainActor final class MenuListViewModel: ObservableObject {

    /// Сортировка блока «All dishes».
    enum DishSort: String, CaseIterable, Identifiable {
        case popular, priceLow, priceHigh
        var id: String { rawValue }
        var title: String {
            switch self {
            case .popular:   return String(localized: "Popular")
            case .priceLow:  return String(localized: "Price: low to high")
            case .priceHigh: return String(localized: "Price: high to low")
            }
        }
    }

    private let networkManager: NetworkManagerProtocol
    private let analytics: AnalyticsService

    private let locationService = LocationService()
    private let mapService = DeliveryMapService()

    /// Категории по умолчанию для чипа «All».
    private static let defaultCategories: [MenuCategory] = [.burgers, .pizzas, .friedChicken, .desserts]

    /// Выбранный чип категории в шапке Home.
    @Published var selectedHome = "All"

    /// Геокодированный адрес устройства — фолбэк, когда вручную адрес не выбран
    /// (выбранный адрес хранит `DeliveryAddressStore`).
    @Published var locationName: String = String(localized: "Locating…")

    /// Полный список после загрузки выбранных категорий (без поиска и постраничной обрезки).
    private var mergedItems: [FoodItem] = []

    @Published var foodItems: [FoodItem] = []
    @Published var alertItem: AlertItem?
    @Published var isLoading: Bool = false
    @Published var isShowingDetail = false
    @Published var selectedFoodItem: FoodItem?
    @Published var selectedCategories: Set<MenuCategory> = [.burgers, .pizzas, .desserts] {
        didSet {
            if oldValue != selectedCategories {
                Task { await fetchFoodItems() }
            }
        }
    }

    /// Фильтр по названию, описанию и стране (клиентский).
    @Published var searchText: String = "" {
        didSet {
            if oldValue != searchText { applyFilter() }
        }
    }

    /// Выбранная сортировка секции «All dishes».
    @Published var sort: DishSort = .popular

    init(networkManager: NetworkManagerProtocol, analytics: AnalyticsService) {
        self.networkManager = networkManager
        self.analytics = analytics
    }

    // MARK: - Actions

    /// Выбор категории в шапке: сбрасывает поиск и перезагружает выбранные категории.
    func selectCategory(title: String, categories: [MenuCategory]?) {
        selectedHome = title
        searchText = ""
        selectedCategories = Set(categories ?? Self.defaultCategories)
        analytics.log(.categorySelected(title: title))
    }

    func toggleFavorite(_ item: FoodItem, favoritesManager: FavoritesManager) {
        let wasFavorite = favoritesManager.isFavorite(item)
        favoritesManager.toggle(item)
        analytics.log(wasFavorite ? .itemUnfavorited(item, source: "home")
                                  : .itemFavorited(item, source: "home"))
    }

    func addToCart(_ item: FoodItem, order: Order) {
        order.add(item)
        analytics.log(.addToCart(item, source: "home"))
    }

    func removeFromCart(_ item: FoodItem, order: Order) {
        order.removeOne(item)
        analytics.log(.orderItemRemoved(item))
    }

    /// Открывает детальный экран блюда.
    func open(_ item: FoodItem) {
        selectedFoodItem = item
        isShowingDetail = true
        analytics.log(.viewItem(item))
    }

    // MARK: - Derived content

    var isSearching: Bool {
        !searchText.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var heroItems: [FoodItem] {
        Array(foodItems.sorted { $0.rate > $1.rate }.prefix(5))
    }

    var recommended: [FoodItem] {
        Array(foodItems.sorted { $0.rate > $1.rate }.prefix(10))
    }

    /// Полные списки для экранов «See all» соответствующих блоков.
    var recommendedAll: [FoodItem] { foodItems.sorted { $0.rate > $1.rate } }
    var bestDealsAll: [FoodItem] { foodItems.sorted { $0.price > $1.price } }

    var bestDeals: [FoodItem] {
        Array(foodItems.sorted { $0.price > $1.price }.prefix(8))
    }

    /// Полный список блюд для секции «All dishes» с учётом выбранной сортировки.
    var allDishes: [FoodItem] {
        switch sort {
        case .popular:   return foodItems.sorted { $0.rate > $1.rate }
        case .priceLow:  return foodItems.sorted { $0.price < $1.price }
        case .priceHigh: return foodItems.sorted { $0.price > $1.price }
        }
    }

    /// Единая загрузка: параллельно тянем только выбранные категории через `TaskGroup`.
    func fetchFoodItems() async {
        isLoading = true
        defer { isLoading = false }

        do {
            let categories = selectedCategories.isEmpty ? [MenuCategory.burgers] : Array(selectedCategories)

            let combined = try await withThrowingTaskGroup(of: [FoodItem].self) { group in
                for category in categories {
                    group.addTask { [networkManager] in
                        try await networkManager.fetchItems(for: category)
                    }
                }

                var allItems: [FoodItem] = []
                for try await items in group {
                    allItems.append(contentsOf: items)
                }
                return allItems
            }

            mergedItems = Self.uniqueItems(combined).sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
            applyFilter()
        } catch {
            alertItem = mapToAlert(error)
        }
    }

    /// Определяет реальную геопозицию для фолбэка в шапке Home.
    func resolveLocation() async {
        guard let coordinate = await locationService.currentLocation() else {
            locationName = String(localized: "Set your location")
            return
        }
        locationName = await mapService.placeName(for: coordinate) ?? String(localized: "Set your location")
    }

    private func filteredItems(from items: [FoodItem]) -> [FoodItem] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return items }

        let lowered = query.lowercased()
        return items.filter {
            $0.name.lowercased().contains(lowered)
                || $0.dsc.lowercased().contains(lowered)
                || $0.country.lowercased().contains(lowered)
        }
    }

    /// Весь загруженный список с учётом поиска. Ленивую отрисовку обеспечивают
    /// `LazyVStack`/`LazyVGrid` во вью — клиентской пагинации больше нет.
    private func applyFilter() {
        foodItems = filteredItems(from: mergedItems)
    }

    private func mapToAlert(_ error: Error) -> AlertItem {
        guard let apiError = error as? APIError else { return AlertContext.unableToComplete }

        switch apiError {
        case .urlSessionError:
            return AlertContext.unableToComplete
        case .serverError:
            return AlertContext.invalidResponse
        case .invalidResponse:
            return AlertContext.invalidResponse
        case .decodingError:
            return AlertContext.invalidData
        }
    }

    private static func uniqueItems(_ items: [FoodItem]) -> [FoodItem] {
        var seenIDs = Set<String>()
        var seenSignatures = Set<String>()

        return items.filter { item in
            // First, keep strict ID-based uniqueness.
            if !seenIDs.insert(item.id).inserted {
                return false
            }

            // Then remove "visual duplicates" that come from different categories
            // but represent the same card content.
            let signature = [
                item.name.normalizedForSignature,
                item.dsc.normalizedForSignature,
                String(format: "%.2f", item.price),
                item.country.normalizedForSignature
            ].joined(separator: "|")

            return seenSignatures.insert(signature).inserted
        }
    }
}

private extension String {
    var normalizedForSignature: String {
        trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}
