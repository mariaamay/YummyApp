import SwiftUI
import UIKit

struct FavoritesTab: UIViewControllerRepresentable {
    let favoritesManager: FavoritesManager
    let orderHistory: OrderHistoryManager
    let order: Order
    let networkManager: NetworkManagerProtocol
    let notificationsManager: NotificationsManager
    let analytics: AnalyticsService
    let deliveryAddressStore: DeliveryAddressStore

    func makeCoordinator() -> FavoritesCoordinator {
        FavoritesCoordinator(
            navigationController: UINavigationController(),
            favoritesManager: favoritesManager,
            orderHistory: orderHistory,
            order: order,
            networkManager: networkManager,
            notificationsManager: notificationsManager,
            analytics: analytics,
            deliveryAddressStore: deliveryAddressStore
        )
    }

    func makeUIViewController(context: Context) -> UINavigationController {
        context.coordinator.start()
        return context.coordinator.navigationController
    }

    func updateUIViewController(_ uiViewController: UINavigationController, context: Context) { }
}
