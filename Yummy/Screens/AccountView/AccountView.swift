import SwiftUI

/// Дашборд профиля: приветствие, карточка участника со статистикой и прогрессом,
/// баннер уровня, статусы заказов, быстрые действия и недавние заказы.
struct AccountView: View {
    @StateObject var viewModel = AccountViewModel()
    @EnvironmentObject private var orderHistory: OrderHistoryManager
    @EnvironmentObject private var favoritesManager: FavoritesManager
    @EnvironmentObject private var order: Order
    @EnvironmentObject private var notificationsManager: NotificationsManager
    
    let analytics: AnalyticsService
    
    /// «See all» в разделе My Orders (по умолчанию ничего не делает — задаётся координатором).
    var onSeeAllOrders: () -> Void = {}
    
    @State private var showingEdit = false
    @State private var showingNotifications = false
    
    private var stats: OrderStats {
        OrderStats.make(orders: orderHistory.orders, favorites: favoritesManager.favorites)
    }
    
    private var membership: Membership { Membership(stats: stats) }
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header
                MemberCardView(
                    displayName: viewModel.displayName,
                    level: membership.level,
                    points: membership.points,
                    pointsToNext: membership.pointsToNext,
                    progress: membership.progress,
                    orders: stats.orderCount,
                    favorites: favoritesManager.favorites.count,
                    coupons: 6,
                    spent: stats.totalSpent
                )
                GoldBanner(level: membership.level)
                MyOrdersSection(pendingCount: order.items.isEmpty ? 0 : 1, onSeeAll: onSeeAllOrders)
                ShortcutsSection()
                RecentlyOrderedSection(
                    orders: orderHistory.orders,
                    isFavorite: { favoritesManager.isFavorite($0) },
                    onToggleFavorite: { favoritesManager.toggle($0) },
                    onReorder: { past in past.items.forEach { order.add($0) } },
                    onSeeAll: onSeeAllOrders
                )
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
        .background(Color(.systemGroupedBackground))
        .onAppear { viewModel.retrieveUser() }
        .sheet(isPresented: $showingEdit) {
            EditProfileView(viewModel: viewModel)
        }
        .sheet(isPresented: $showingNotifications) {
            NotificationsView(analytics: analytics)
        }
    }
}

extension AccountView {
    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(String(localized: "Hey, \(viewModel.firstName)") + " 👋")
                    .font(.largeTitle.bold())
                Text("Food tastes better when you're happy!")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            HStack(spacing: 14) {
                Button { showingEdit = true } label: {
                    Image(systemName: "gearshape")
                        .font(.title2)
                        .foregroundStyle(.gray)
                }
                Button { showingNotifications = true } label: {
                    ZStack(alignment: .topTrailing) {
                        Image(systemName: "bell")
                            .font(.title2)
                            .foregroundStyle(.gray)
                        if notificationsManager.unreadCount > 0 {
                            Text("\(notificationsManager.unreadCount)")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(5)
                                .background(Circle().fill(.red))
                                .offset(x: 8, y: -8)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Gold banner

private struct GoldBanner: View {
    let level: LoyaltyLevel

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "crown.fill")
                .font(.title2)
                .foregroundStyle(Color(red: 0.16, green: 0.18, blue: 0.27))
                .frame(width: 48, height: 48)
                .background(RoundedRectangle(cornerRadius: 14).fill(Color(red: 0.95, green: 0.77, blue: 0.36)))

            VStack(alignment: .leading, spacing: 2) {
                Text(String(localized: "You're a \(level.title) Member"))
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)
                Text("Enjoy free delivery and exclusive offers")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.7))
            }
            Spacer(minLength: 8)
            Text("View Benefits")
                .font(.caption.bold())
                .foregroundStyle(Color(red: 0.16, green: 0.18, blue: 0.27))
                .padding(.horizontal, 14).padding(.vertical, 10)
                .background(Capsule().fill(Color(red: 0.95, green: 0.77, blue: 0.36)))
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 18).fill(Color(red: 0.10, green: 0.12, blue: 0.20)))
    }
}

// MARK: - My Orders

private struct MyOrdersSection: View {
    let pendingCount: Int
    var onSeeAll: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: String(localized: "My Orders"), onSeeAll: onSeeAll)
            HStack(spacing: 0) {
                status("bag", String(localized: "To order"), badge: pendingCount)
                status("hourglass", String(localized: "Preparing"))
                status("bicycle", String(localized: "On the way"))
                status("checkmark.circle", String(localized: "Delivered"))
                status("xmark.circle", String(localized: "Canceled"))
            }
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: 18).fill(Color(.secondarySystemGroupedBackground)))
        }
    }

    private func status(_ icon: String, _ title: String, badge: Int = 0) -> some View {
        VStack(spacing: 7) {
            ZStack(alignment: .topTrailing) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(.primary)
                    .frame(width: 30, height: 28)
                if badge > 0 {
                    Text("\(badge)")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(4)
                        .background(Circle().fill(.red))
                        .offset(x: 10, y: -8)
                }
            }
            Text(title).font(.caption2).foregroundStyle(.secondary)
                .lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Shortcuts

private struct ShortcutsSection: View {
    @EnvironmentObject private var addressStore: DeliveryAddressStore
    @State private var showingAddresses = false
    @State private var comingSoon = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Shortcuts").font(.title3.bold())
            VStack(spacing: 0) {
                row("location.fill", .pink, String(localized: "Delivery Addresses"),
                    String(localized: "\(addressStore.addresses.count) saved")) { showingAddresses = true }
                Divider().padding(.leading, 56)
                row("creditcard.fill", .orange, String(localized: "Payment Methods"),
                    String(localized: "\(2) cards")) { comingSoon = true }
                Divider().padding(.leading, 56)
                row("gift.fill", .purple, String(localized: "Invite Friends"),
                    String(localized: "Get $5"), accent: true) { comingSoon = true }
            }
            .background(RoundedRectangle(cornerRadius: 18).fill(Color(.secondarySystemGroupedBackground)))
        }
        .sheet(isPresented: $showingAddresses) { DeliveryAddressesView() }
        .alert("Coming soon", isPresented: $comingSoon) {
            Button("OK", role: .cancel) {}
        }
    }

    private func row(_ icon: String, _ color: Color, _ title: String, _ trailing: String,
                     accent: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 15))
                    .foregroundStyle(color)
                    .frame(width: 32, height: 32)
                    .background(RoundedRectangle(cornerRadius: 9).fill(color.opacity(0.15)))
                Text(title).font(.subheadline).foregroundStyle(.primary)
                Spacer()
                Text(trailing)
                    .font(.subheadline)
                    .foregroundStyle(accent ? Color.pink : .secondary)
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 12).padding(.vertical, 13)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Recently Ordered

private struct RecentlyOrderedSection: View {
    let orders: [PastOrder]
    let isFavorite: (FoodItem) -> Bool
    let onToggleFavorite: (FoodItem) -> Void
    let onReorder: (PastOrder) -> Void
    var onSeeAll: () -> Void

    private static let relativeFormatter: RelativeDateTimeFormatter = {
        let f = RelativeDateTimeFormatter()
        f.unitsStyle = .full
        return f
    }()

    var body: some View {
        if !orders.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle(title: String(localized: "Recently Ordered"), onSeeAll: onSeeAll)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(orders) { order in
                            card(for: order)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func card(for order: PastOrder) -> some View {
        if let item = order.items.first {
            VStack(alignment: .leading, spacing: 8) {
                ZStack(alignment: .topTrailing) {
                    RemoteCardImage(url: item.img)
                    Button { onToggleFavorite(item) } label: {
                        Image(systemName: isFavorite(item) ? "heart.fill" : "heart")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(isFavorite(item) ? .red : .secondary)
                            .padding(7)
                            .background(Circle().fill(Color(.systemBackground).opacity(0.9)))
                    }
                    .padding(8)
                }
                Text(item.restaurantName).font(.subheadline.bold()).lineLimit(1)
                Text(Self.relativeFormatter.localizedString(for: order.date, relativeTo: Date()))
                    .font(.caption).foregroundStyle(.secondary)
                Button { onReorder(order) } label: {
                    Text("Reorder")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.pink)
                        .padding(.horizontal, 14).padding(.vertical, 7)
                        .background(Capsule().fill(Color.pink.opacity(0.12)))
                }
            }
            .frame(width: 150)
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 18).fill(Color(.secondarySystemGroupedBackground)))
        }
    }
}

private struct SectionTitle: View {
    let title: String
    var onSeeAll: (() -> Void)? = nil

    var body: some View {
        HStack {
            Text(title).font(.title3.bold())
            Spacer()
            if let onSeeAll {
                Button(action: onSeeAll) {
                    Text("See all").font(.subheadline.weight(.semibold)).foregroundStyle(Color.pink)
                }
            } else {
                Text("See all").font(.subheadline.weight(.semibold)).foregroundStyle(Color.pink)
            }
        }
    }
}

private struct RemoteCardImage: View {
    let url: String
    var body: some View {
        AsyncImage(url: URL(string: url)) { phase in
            switch phase {
            case .success(let image):
                image.resizable().scaledToFill()
            default:
                Color(.tertiarySystemFill)
            }
        }
        .frame(height: 96)
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

#Preview {
    AccountView(analytics: FirebaseAnalyticsService())
        .environmentObject(OrderHistoryManager())
        .environmentObject(FavoritesManager())
        .environmentObject(Order())
        .environmentObject(NotificationsManager())
        .environmentObject(DeliveryAddressStore())
}
