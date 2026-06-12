import SwiftUI
import FirebaseCore

class AppDelegate: NSObject, UIApplicationDelegate {
  func application(_ application: UIApplication,
                   didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
    FirebaseApp.configure()
    return true
  }
}

@main
struct YummyApp: App {

    private let order = Order()
    private let favoritesManager = FavoritesManager()
    private let orderHistory = OrderHistoryManager()
    private let notificationsManager = NotificationsManager()
    private let deliveryAddressStore = DeliveryAddressStore()
    private let networkManager: NetworkManagerProtocol = NetworkManager(
        service: APIService(urlSession: .shared)
    )
    private let analytics: AnalyticsService = FirebaseAnalyticsService()

    /// Firebase конфигурируется в AppDelegate через FirebaseApp.configure().
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate

    var body: some Scene {
        WindowGroup {
            YummyTabView(analytics: analytics)
                .environmentObject(order)
                .environmentObject(favoritesManager)
                .environmentObject(orderHistory)
                .environmentObject(notificationsManager)
                .environmentObject(deliveryAddressStore)
                .environment(\.networkManager, networkManager)
                .environment(\.analytics, analytics)
        }
    }
}
