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

    private weak var rootViewController: FavoritesViewController?
    private let favoritesManager: FavoritesManager
    private let orderHistory: OrderHistoryManager
    private let order: Order
    private let networkManager: NetworkManagerProtocol
    private let notificationsManager: NotificationsManager
    private let analytics: AnalyticsService
    private let deliveryAddressStore: DeliveryAddressStore

    init(navigationController: UINavigationController = UINavigationController(),
         favoritesManager: FavoritesManager,
         orderHistory: OrderHistoryManager,
         order: Order,
         networkManager: NetworkManagerProtocol,
         notificationsManager: NotificationsManager,
         analytics: AnalyticsService,
         deliveryAddressStore: DeliveryAddressStore) {
        self.navigationController = navigationController
        self.favoritesManager = favoritesManager
        self.orderHistory = orderHistory
        self.order = order
        self.networkManager = networkManager
        self.notificationsManager = notificationsManager
        self.analytics = analytics
        self.deliveryAddressStore = deliveryAddressStore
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
        rootViewController = root
        navigationController.navigationBar.prefersLargeTitles = true
        navigationController.setViewControllers([root], animated: false)
    }

    // MARK: - FavoritesNavigating

    func showProfile() {
        var account = AccountView()
        // «See all» в разделе My Orders → возврат на Favorites во вкладку Past Orders.
        account.onSeeAllOrders = { [weak self] in
            guard let self else { return }
            self.navigationController.popToRootViewController(animated: true)
            self.rootViewController?.selectPastOrdersTab()
        }
        let profile = account
            .environmentObject(favoritesManager)
            .environmentObject(orderHistory)
            .environmentObject(order)
            .environmentObject(notificationsManager)
            .environmentObject(deliveryAddressStore)
            .environment(\.analytics, analytics)
        // Пуш справа-налево (navigation), а не модальный боттомшит.
        let hosting = NavBarVisibleHostingController(rootView: profile)
        hosting.navigationItem.largeTitleDisplayMode = .never
        navigationController.pushViewController(hosting, animated: true)
    }

    func showDetail(for item: FoodItem) {
        let hosting = UIHostingController(rootView: AnyView(EmptyView()))
        hosting.modalPresentationStyle = .overFullScreen
        hosting.modalTransitionStyle = .crossDissolve
        hosting.view.backgroundColor = .clear

        // Закрытие по крестику внутри FoodItemDetailView / тапу по затемнению.
        let isShowing = Binding<Bool>(
            get: { true },
            set: { [weak hosting] shown in
                if !shown { hosting?.dismiss(animated: true) }
            }
        )

        let detail = ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
                .onTapGesture { isShowing.wrappedValue = false }
            FoodItemDetailView(foodItem: item, isShowingDetail: isShowing)
        }
        .environmentObject(favoritesManager)
        .environmentObject(order)
        .environment(\.analytics, analytics)

        hosting.rootView = AnyView(detail)
        navigationController.present(hosting, animated: true)
    }

    func showOrderDetail(_ order: PastOrder) {
        let detail = PastOrderDetailView(order: order)
        let hosting = NavBarVisibleHostingController(rootView: detail)
        hosting.navigationItem.largeTitleDisplayMode = .never
        navigationController.pushViewController(hosting, animated: true)
    }

    func showDishes(title: String, items: [FoodItem]) {
        let grid = AllDishesListView(title: title, dishes: items)
            .environmentObject(favoritesManager)
            .environmentObject(order)
            .environment(\.analytics, analytics)
        let hosting = NavBarVisibleHostingController(rootView: grid)
        // Заголовок и inline-режим задаём прямо на UIKit-навбаре (SwiftUI-мост ненадёжен при push из UIKit).
        hosting.title = title
        hosting.navigationItem.largeTitleDisplayMode = .never
        navigationController.pushViewController(hosting, animated: true)
    }
}

/// Хост-контроллер, показывающий навбар (для кнопки «назад») на экране профиля —
/// сам список избранного навбар скрывает.
private final class NavBarVisibleHostingController<Content: View>: UIHostingController<Content> {
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(false, animated: animated)
    }
}
