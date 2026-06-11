import SwiftUI
import UIKit

struct FavoritesTab: UIViewControllerRepresentable {

    let favoritesManager: FavoritesManager
    let orderHistory: OrderHistoryManager
    let order: Order
    let networkManager: NetworkManagerProtocol
    let notificationsManager: NotificationsManager

    func makeCoordinator() -> FavoritesCoordinator {
        FavoritesCoordinator(
            favoritesManager: favoritesManager,
            orderHistory: orderHistory,
            order: order,
            networkManager: networkManager,
            notificationsManager: notificationsManager
        )
    }

    func makeUIViewController(context: Context) -> UINavigationController {
        context.coordinator.start()
        return context.coordinator.navigationController
    }

    func updateUIViewController(_ uiViewController: UINavigationController, context: Context) { }
}
