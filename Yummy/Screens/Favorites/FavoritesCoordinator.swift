import UIKit
import SwiftUI

protocol Coordinator: AnyObject {
    var navigationController: UINavigationController { get }
    func start()
}

/// Координатор фичи «Избранное». Владеет навигацией, создаёт VC + VM
/// и инжектит зависимости (общие сторы).
final class FavoritesCoordinator: Coordinator, FavoritesNavigating {

    let navigationController: UINavigationController

    private let favoritesManager: FavoritesManager
    private let orderHistory: OrderHistoryManager
    private let order: Order
    private let networkManager: NetworkManagerProtocol
    private let notificationsManager: NotificationsManager
    private let analytics: AnalyticsService

    init(navigationController: UINavigationController = UINavigationController(),
         favoritesManager: FavoritesManager,
         orderHistory: OrderHistoryManager,
         order: Order,
         networkManager: NetworkManagerProtocol,
         notificationsManager: NotificationsManager,
         analytics: AnalyticsService) {
        self.navigationController = navigationController
        self.favoritesManager = favoritesManager
        self.orderHistory = orderHistory
        self.order = order
        self.networkManager = networkManager
        self.notificationsManager = notificationsManager
        self.analytics = analytics
    }

    func start() {
        let viewModel = FavoritesViewModel(
            favoritesManager: favoritesManager,
            order: order,
            orderHistory: orderHistory,
            networkManager: networkManager,
            analytics: analytics,
            coordinator: self
        )
        let root = FavoritesViewController(viewModel: viewModel)
        navigationController.navigationBar.prefersLargeTitles = true
        navigationController.setViewControllers([root], animated: false)
    }

    // MARK: - FavoritesNavigating

    func showProfile() {
        let profile = AccountView()
            .environmentObject(favoritesManager)
            .environmentObject(orderHistory)
            .environmentObject(order)
            .environmentObject(notificationsManager)
            .environment(\.analytics, analytics)
        let hosting = UIHostingController(rootView: profile)
        navigationController.present(hosting, animated: true)
    }
}
