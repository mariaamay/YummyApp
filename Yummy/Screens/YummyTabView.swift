import SwiftUI

struct YummyTabView: View {

    @EnvironmentObject var order: Order
    @EnvironmentObject var favoritesManager: FavoritesManager
    @EnvironmentObject var orderHistory: OrderHistoryManager
    @EnvironmentObject var notificationsManager: NotificationsManager
    @Environment(\.networkManager) private var networkManager
    @Environment(\.scenePhase) private var scenePhase

    let analytics: AnalyticsService

    var body: some View {
        TabView {
            MenuListView(networkManager: networkManager)
                .tabItem { Label("Home", systemImage: "house") }

            FavoritesTab(
                favoritesManager: favoritesManager,
                orderHistory: orderHistory,
                order: order,
                networkManager: networkManager,
                notificationsManager: notificationsManager,
                analytics: analytics
            )
            .ignoresSafeArea()
            .tabItem { Label("Favorites", systemImage: "heart") }

            OrderView()
                .tabItem { Label("Order", systemImage: "bag") }
                .badge(order.items.count)
        }
        .tint(.pink)
        .task { notificationsManager.bootstrap() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { notificationsManager.refreshDailyInApp() }
        }
    }
}

#Preview {
    YummyTabView(analytics: FirebaseAnalyticsService())
}
