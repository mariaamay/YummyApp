import SwiftUI

@MainActor final class MenuListViewModel: ObservableObject {

    private let networkManager: NetworkManagerProtocol
    private let pageSize = 20

    private let locationService = LocationService()
    private let mapService = DeliveryMapService()

    /// Реальный адрес устройства для шапки Home («город, улица»).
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
            if oldValue != searchText {
                visibleLimit = pageSize
                applyFilterAndPagination()
            }
        }
    }

    /// Сколько элементов показываем из отфильтрованного списка (клиентская пагинация).
    private var visibleLimit: Int = 20

    @Published private(set) var hasMore: Bool = false

    init(networkManager: NetworkManagerProtocol) {
        self.networkManager = networkManager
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
            visibleLimit = pageSize
            applyFilterAndPagination()
        } catch {
            alertItem = mapToAlert(error)
        }
    }

    /// Определяет реальную геопозицию и подставляет адрес в шапку Home.
    func resolveLocation() async {
        guard let coordinate = await locationService.currentLocation() else {
            locationName = String(localized: "Set your location")
            return
        }
        locationName = await mapService.placeName(for: coordinate) ?? String(localized: "Set your location")
    }

    func loadMore() {
        let filtered = filteredItems(from: mergedItems)
        guard visibleLimit < filtered.count else { return }
        visibleLimit = min(visibleLimit + pageSize, filtered.count)
        applyFilterAndPagination()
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

    private func applyFilterAndPagination() {
        let filtered = filteredItems(from: mergedItems)
        foodItems = Array(filtered.prefix(visibleLimit))
        hasMore = visibleLimit < filtered.count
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
