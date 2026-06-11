import SwiftUI

/// Яркая карточка со сводной статистикой заказов для экрана профиля.
struct OrderStatsCard: View {

    let stats: OrderStats

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Your Stats")
                .font(.headline)
                .foregroundStyle(.white.opacity(0.9))

            HStack(spacing: 12) {
                StatTile(
                    icon: "bag.fill",
                    value: "\(stats.orderCount)",
                    title: "Orders"
                )
                StatTile(
                    icon: "flame.fill",
                    value: stats.favoriteCategory?.title ?? "—",
                    title: "Favorite"
                )
                StatTile(
                    icon: "dollarsign.circle.fill",
                    value: String(format: "$%.0f", stats.totalSpent),
                    title: "Spent"
                )
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [Color.brandPrimary, Color.brandPrimary.opacity(0.65)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: Color.brandPrimary.opacity(0.35), radius: 12, x: 0, y: 6)
    }
}

private struct StatTile: View {

    let icon: String
    let value: String
    let title: LocalizedStringKey

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.title2)
            Text(value)
                .font(.title3.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(title)
                .font(.caption)
                .opacity(0.9)
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(.white.opacity(0.18))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

#Preview {
    OrderStatsCard(
        stats: OrderStats(orderCount: 12, totalSpent: 845, favoriteCategory: .burgers)
    )
    .padding()
}
