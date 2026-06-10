import SwiftUI

@main
struct YummyApp: App {

    private let order = Order()
    private let favoritesManager = FavoritesManager()
    private let orderHistory = OrderHistoryManager()
    private let networkManager: NetworkManagerProtocol = NetworkManager(
        service: APIService(urlSession: .shared)
    )

    var body: some Scene {
        WindowGroup {
            YummyTabView()
                .environmentObject(order)
                .environmentObject(favoritesManager)
                .environmentObject(orderHistory)
                .environment(\.networkManager, networkManager)
        }
    }
}
