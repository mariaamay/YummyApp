import SwiftUI

@main
struct YummyApp: App {

    private let order = Order()
    private let networkManager: NetworkManagerProtocol = NetworkManager(
        service: APIService(urlSession: .shared)
    )

    var body: some Scene {
        WindowGroup {
            YummyTabView()
                .environmentObject(order)
                .environment(\.networkManager, networkManager)
        }
    }
}
