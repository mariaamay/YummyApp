import SwiftUI

struct YummyTabView: View {

    @EnvironmentObject var order: Order
    @Environment(\.networkManager) private var networkManager

    var body: some View {
        TabView {
            MenuListView(networkManager: networkManager)
                .tabItem { Label("Home", systemImage: "house") }
            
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
