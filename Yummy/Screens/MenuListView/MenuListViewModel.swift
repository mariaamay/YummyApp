import SwiftUI

@MainActor final class MenuListViewModel: ObservableObject {

    private let networkManager: NetworkManagerProtocol

    @Published var foodItems: [FoodItem] = []
    @Published var alertItem: AlertItem?
    @Published var isLoading: Bool = false
    @Published var isShowingDetail = false
    @Published var selectedFoodItem: FoodItem?

    init(networkManager: NetworkManagerProtocol) {
        self.networkManager = networkManager
    }

    func fetchFoodItems() {
        networkManager.getBurgers { [weak self] items in
            DispatchQueue.main.async {
                self?.foodItems = items
            }
        }
    }
}
