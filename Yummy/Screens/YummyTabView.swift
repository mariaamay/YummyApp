import SwiftUI

struct YummyTabView: View {

    @EnvironmentObject var order: Order
    @EnvironmentObject var favoritesManager: FavoritesManager
    @EnvironmentObject var orderHistory: OrderHistoryManager
    @EnvironmentObject var notificationsManager: NotificationsManager
    @EnvironmentObject var deliveryAddressStore: DeliveryAddressStore
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("isDarkMode") private var isDarkMode = false

    let networkManager: NetworkManagerProtocol
    let analytics: AnalyticsService

    var body: some View {
        TabView {
            MenuListView(networkManager: networkManager, analytics: analytics)
                .tabItem { Label("Home", systemImage: "house") }

            FavoritesTab(
                favoritesManager: favoritesManager,
                orderHistory: orderHistory,
                order: order,
                networkManager: networkManager,
                notificationsManager: notificationsManager,
                analytics: analytics,
                deliveryAddressStore: deliveryAddressStore
            )
            .ignoresSafeArea()
            .tabItem { Label("Favorites", systemImage: "heart") }

            OrderView(analytics: analytics)
                .tabItem { Label("Order", systemImage: "bag") }
                .badge(order.items.count)
        }
        .tint(.pink)
        .preferredColorScheme(isDarkMode ? .dark : .light)
        // Тап по пушу открывает экран уведомлений из любой вкладки.
        .sheet(isPresented: $notificationsManager.shouldOpenNotifications) {
            NotificationsView(analytics: analytics)
        }
        .task { notificationsManager.bootstrap() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                notificationsManager.refreshDailyInApp()
                // Подхватываем пуши, доставленные пока приложение было в фоне.
                notificationsManager.syncDelivered()
            }
        }
    }
}

#Preview {
    YummyTabView(
        networkManager: NetworkManager(service: APIService(urlSession: .shared)),
        analytics: FirebaseAnalyticsService()
    )
}
