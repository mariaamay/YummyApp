import Foundation

/// Уровень лояльности пользователя.
enum LoyaltyLevel {
    case bronze, silver, gold

    var title: String {
        switch self {
        case .bronze: return String(localized: "Bronze")
        case .silver: return String(localized: "Silver")
        case .gold: return String(localized: "Gold")
        }
    }
}
