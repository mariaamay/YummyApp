import SwiftUI
import PhotosUI

/// Дашборд профиля: приветствие, карточка участника со статистикой и прогрессом,
/// баннер уровня, статусы заказов, быстрые действия и недавние заказы.
struct AccountView: View {

    @StateObject var viewModel = AccountViewModel()
    @EnvironmentObject private var orderHistory: OrderHistoryManager
    @EnvironmentObject private var favoritesManager: FavoritesManager
    @EnvironmentObject private var order: Order
    @EnvironmentObject private var notificationsManager: NotificationsManager

    /// «See all» в разделе My Orders (по умолчанию ничего не делает — задаётся координатором).
    var onSeeAllOrders: () -> Void = {}

    @State private var showingEdit = false
    @State private var showingNotifications = false

    private var stats: OrderStats {
        OrderStats.make(orders: orderHistory.orders, favorites: favoritesManager.favorites)
    }

    private var level: LoyaltyLevel {
        switch stats.orderCount {
        case 20...: return .gold
        case 8...:  return .silver
        default:    return .bronze
        }
    }

    private var points: Int { stats.orderCount * 50 + Int(stats.totalSpent.rounded()) }
    private var pointsTarget: Int { 2000 }
    private var pointsToNext: Int { max(0, pointsTarget - points) }
    private var progress: Double { min(1, Double(points) / Double(pointsTarget)) }

    private var firstName: String {
        viewModel.user.firstName.isEmpty ? String(localized: "Foodie") : viewModel.user.firstName
    }

    private var displayName: String {
        viewModel.user.lastName.isEmpty ? firstName : "\(firstName) \(viewModel.user.lastName.prefix(1))."
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header
                MemberCard(
                    displayName: displayName,
                    level: level,
                    points: points,
                    pointsToNext: pointsToNext,
                    progress: progress,
                    orders: stats.orderCount,
                    favorites: favoritesManager.favorites.count,
                    coupons: 6,
                    spent: stats.totalSpent
                )
                GoldBanner(level: level)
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
            NotificationsView()
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(String(localized: "Hey, \(firstName)") + " 👋")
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

// MARK: - Member card

private struct MemberCard: View {
    let displayName: String
    let level: LoyaltyLevel
    let points: Int
    let pointsToNext: Int
    let progress: Double
    let orders: Int
    let favorites: Int
    let coupons: Int
    let spent: Double

    @AppStorage("profilePhoto") private var photoData: Data?
    @State private var photoItem: PhotosPickerItem?

    var body: some View {
        VStack(spacing: 18) {
            HStack(alignment: .top, spacing: 16) {
                ZStack(alignment: .bottomTrailing) {
                    avatar
                    // Карандаш = выбрать фото профиля через PhotosPicker.
                    PhotosPicker(selection: $photoItem, matching: .images) {
                        Image(systemName: "pencil")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.primary)
                            .padding(6)
                            .background(Circle().fill(Color(.systemBackground)))
                            .overlay(Circle().stroke(Color(.systemGray5)))
                    }
                    .onChange(of: photoItem) { _, newItem in
                        Task {
                            if let data = try? await newItem?.loadTransferable(type: Data.self) {
                                photoData = data
                            }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Text(displayName)
                            .font(.title2.bold())
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        memberBadge
                    }
                    HStack(spacing: 4) {
                        Image(systemName: "star.fill").foregroundStyle(.yellow)
                        Text("\(points)").font(.headline)
                        Text("points").foregroundStyle(.secondary)
                    }
                    .font(.subheadline)
                    progressRow
                }
                Spacer(minLength: 0)
            }

            Divider()
            statsRow
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [Color.pink.opacity(0.16), Color.pink.opacity(0.04)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    @ViewBuilder
    private var avatar: some View {
        if let photoData, let uiImage = UIImage(data: photoData) {
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFill()
                .frame(width: 76, height: 76)
                .clipShape(Circle())
        } else {
            Image(systemName: "person.crop.circle.fill")
                .resizable()
                .scaledToFit()
                .frame(width: 76, height: 76)
                .foregroundStyle(Color.pink)
        }
    }

    private var memberBadge: some View {
        HStack(spacing: 4) {
            Text("👑")
            Text(String(localized: "\(level.title) Member"))
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(Color(red: 0.72, green: 0.52, blue: 0.12))
        .padding(.horizontal, 8).padding(.vertical, 4)
        .background(Capsule().fill(Color.yellow.opacity(0.25)))
    }

    private var progressRow: some View {
        VStack(alignment: .leading, spacing: 6) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(.systemGray5)).frame(height: 6)
                    Capsule().fill(Color.pink)
                        .frame(width: max(6, geo.size.width * progress), height: 6)
                }
            }
            .frame(height: 6)
            HStack {
                Spacer()
                Text(String(localized: "\(pointsToNext) pts to Platinum"))
                    .font(.caption).foregroundStyle(.secondary)
                Image(systemName: "chevron.right").font(.caption2).foregroundStyle(.secondary)
            }
        }
    }

    private var statsRow: some View {
        HStack(spacing: 0) {
            stat(icon: "bag", value: "\(orders)", title: String(localized: "Orders"))
            divider
            stat(icon: "heart", value: "\(favorites)", title: String(localized: "Favorites"))
            divider
            stat(icon: "ticket", value: "\(coupons)", title: String(localized: "Coupons"))
            divider
            stat(icon: "dollarsign.circle", value: String(format: "$%.0f", spent), title: String(localized: "Spent"))
        }
    }

    private var divider: some View {
        Rectangle().fill(Color(.systemGray5)).frame(width: 1, height: 40)
    }

    private func stat(icon: String, value: String, title: String) -> some View {
        VStack(spacing: 5) {
            Image(systemName: icon).font(.title3).foregroundStyle(.primary)
            Text(value).font(.headline).lineLimit(1).minimumScaleFactor(0.6)
            Text(title).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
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

// MARK: - Small reusable pieces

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
    AccountView()
        .environmentObject(OrderHistoryManager())
        .environmentObject(FavoritesManager())
        .environmentObject(Order())
        .environmentObject(NotificationsManager())
        .environmentObject(DeliveryAddressStore())
}
