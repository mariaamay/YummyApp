import Foundation

/// Вкладки сегмент-контрола в шапке экрана.
enum FavoritesTabFilter: Int, CaseIterable {
    case forYou, liked, pastOrders

    var title: String {
        switch self {
        case .forYou: return String(localized: "For You")
        case .liked: return String(localized: "Liked")
        case .pastOrders: return String(localized: "Past Orders")
        }
    }

    var iconName: String {
        switch self {
        case .forYou: return "heart.fill"
        case .liked: return "heart"
        case .pastOrders: return "clock.arrow.circlepath"
        }
    }
}
