import Foundation

/// Причина рекомендации — текст для плашки + тип (под него подбирается цвет в ячейке).
enum RecommendationReason {
    case becauseYouLove(category: String)
    case popular
    case breakfast
    case lunch
    case dinner

    var text: String {
        switch self {
        case .becauseYouLove: return String(localized: "Because you love")
        case .popular: return String(localized: "Popular")
        case .breakfast: return String(localized: "Perfect for breakfast")
        case .lunch: return String(localized: "Perfect for lunch")
        case .dinner: return String(localized: "Perfect for dinner")
        }
    }

    /// SF Symbol для иконки на плашке.
    var iconName: String {
        switch self {
        case .becauseYouLove: return "sparkles"
        case .popular: return "flame.fill"
        case .breakfast, .lunch, .dinner: return "clock.fill"
        }
    }
}
