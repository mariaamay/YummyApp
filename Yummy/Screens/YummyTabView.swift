import SwiftUI

struct YummyTabView: View {

    @EnvironmentObject var order: Order
    @EnvironmentObject var favoritesManager: FavoritesManager
    @EnvironmentObject var orderHistory: OrderHistoryManager
    @Environment(\.networkManager) private var networkManager

    var body: some View {
        TabView {
            MenuListView(networkManager: networkManager)
                .tabItem { Label("Home", systemImage: "house") }

            FavoritesTab(
                favoritesManager: favoritesManager,
                orderHistory: orderHistory,
                order: order,
                networkManager: networkManager
            )
            .ignoresSafeArea()
            .tabItem { Label("Favorites", systemImage: "heart") }

            AccountView()
                .tabItem { Label("Account", systemImage: "person") }

            OrderView()
                .tabItem { Label("Order", systemImage: "bag") }
                .badge(order.items.count)
        }
    }
}

#Preview {
    YummyTabView()
}
