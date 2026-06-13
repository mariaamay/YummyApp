import Foundation

/// Лояльность пользователя, выведенная из статистики заказов: уровень, очки и
/// прогресс до следующей цели. Вся «бизнес-математика» профиля живёт здесь, а не во вью.
struct Membership {
    let level: LoyaltyLevel
    let points: Int
    let pointsTarget: Int
    let pointsToNext: Int
    let progress: Double

    init(stats: OrderStats, pointsTarget: Int = 2000) {
        self.level = Self.level(for: stats.orderCount)
        self.points = stats.orderCount * 50 + Int(stats.totalSpent.rounded())
        self.pointsTarget = pointsTarget
        self.pointsToNext = max(0, pointsTarget - points)
        self.progress = pointsTarget > 0 ? min(1, Double(points) / Double(pointsTarget)) : 0
    }

    private static func level(for orderCount: Int) -> LoyaltyLevel {
        switch orderCount {
        case 20...: return .gold
        case 8...:  return .silver
        default:    return .bronze
        }
    }
}
