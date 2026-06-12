import SwiftUI

struct MenuListView: View {

    let networkManager: NetworkManagerProtocol
    @StateObject private var viewModel: MenuListViewModel
    @EnvironmentObject private var favoritesManager: FavoritesManager
    @EnvironmentObject private var order: Order
    @EnvironmentObject private var notificationsManager: NotificationsManager
    @Environment(\.analytics) private var analytics

    @State private var heroIndex = 0
    @State private var selectedHome = "All"
    @State private var showingNotifications = false

    init(networkManager: NetworkManagerProtocol) {
        self.networkManager = networkManager
        _viewModel = StateObject(wrappedValue: MenuListViewModel(networkManager: networkManager))
    }

    private var isSearching: Bool {
        !viewModel.searchText.trimmingCharacters(in: .whitespaces).isEmpty
    }

    // MARK: Derived content

    private var heroItems: [FoodItem] {
        Array(viewModel.foodItems.sorted { $0.rate > $1.rate }.prefix(5))
    }

    private var restaurants: [FoodItem] {
        var seen = Set<String>()
        var result: [FoodItem] = []
        for item in viewModel.foodItems.sorted(by: { $0.rate > $1.rate })
        where seen.insert(item.restaurantName).inserted {
            result.append(item)
        }
        return Array(result.prefix(8))
    }

    private var recommended: [FoodItem] {
        Array(viewModel.foodItems.sorted { $0.rate > $1.rate }.prefix(10))
    }

    private var bestDeals: [FoodItem] {
        Array(viewModel.foodItems.sorted { $0.price > $1.price }.prefix(8))
    }

    var body: some View {
        ZStack {
            Color(.systemGroupedBackground).ignoresSafeArea()

            VStack(spacing: 0) {
                topBar
                searchBar
                if isSearching {
                    searchResults
                } else {
                    homeContent
                }
            }
            .blur(radius: viewModel.isShowingDetail ? 20 : 0)
            .disabled(viewModel.isShowingDetail)

            if viewModel.isShowingDetail, let item = viewModel.selectedFoodItem {
                FoodItemDetailView(foodItem: item, isShowingDetail: $viewModel.isShowingDetail)
            }
            if viewModel.isLoading && viewModel.foodItems.isEmpty {
                LoadingView()
            }
        }
        .task { await viewModel.fetchFoodItems() }
        .task { await viewModel.resolveLocation() }
        .onAppear { analytics.log(.menuViewed) }
        .onChange(of: viewModel.searchText) { _, query in
            let trimmed = query.trimmingCharacters(in: .whitespaces)
            if trimmed.count >= 2 { analytics.log(.searchPerformed(query: trimmed)) }
        }
        .alert(item: $viewModel.alertItem) { alertItem in
            Alert(title: alertItem.title, message: alertItem.message, dismissButton: alertItem.dismissButton)
        }
    }

    // MARK: - Top bar

    private var topBar: some View {
        HStack {
            HStack(spacing: 6) {
                Image(systemName: "location.fill").foregroundStyle(Color.pink)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Deliver to").font(.caption).foregroundStyle(.secondary)
                    HStack(spacing: 4) {
                        Text(viewModel.locationName).font(.subheadline.bold()).lineLimit(1)
                        Image(systemName: "chevron.right").font(.caption2).foregroundStyle(.secondary)
                    }
                }
            }
            Spacer()
            Button { showingNotifications = true } label: {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: "bell").font(.title3).foregroundStyle(.primary)
                    if notificationsManager.unreadCount > 0 {
                        Circle().fill(.red).frame(width: 8, height: 8).offset(x: 2, y: -2)
                    }
                }
            }
        }
        .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 10)
        .sheet(isPresented: $showingNotifications) { NotificationsView() }
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField(String(localized: "Search for dishes, restaurants, cuisines..."), text: $viewModel.searchText)
                .autocorrectionDisabled()
            if isSearching {
                Button { viewModel.searchText = "" } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                }
            } else {
                Image(systemName: "slider.horizontal.3").foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 13)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color(.secondarySystemGroupedBackground)))
        .padding(.horizontal, 20).padding(.bottom, 8)
    }

    // MARK: - Home content

    private var homeContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                heroBanner
                categoryChips
                section(title: String(localized: "Popular Restaurants")) {
                    carousel(restaurants) { item in
                        RestaurantCard(item: item, isFavorite: favoritesManager.isFavorite(item),
                                       onToggleFavorite: { toggleFavorite(item) },
                                       onTap: { open(item) })
                    }
                }
                section(title: String(localized: "Recommended for you")) {
                    carousel(recommended) { item in
                        DishCard(item: item, isFavorite: favoritesManager.isFavorite(item),
                                 onToggleFavorite: { toggleFavorite(item) },
                                 onAdd: { addToCart(item) },
                                 onTap: { open(item) })
                    }
                }
                section(title: String(localized: "Best deals near you")) {
                    carousel(Array(bestDeals.enumerated()), id: \.element.id) { index, item in
                        DealCard(item: item, badge: Self.dealBadge(index), onTap: { open(item) })
                    }
                }
            }
            .padding(.bottom, 16)
        }
    }

    @ViewBuilder
    private func section<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title).font(.title3.bold())
                Spacer()
                Text("See all").font(.subheadline.weight(.semibold)).foregroundStyle(Color.pink)
            }
            .padding(.horizontal, 20)
            content()
        }
    }

    private func carousel<Data: RandomAccessCollection, Content: View>(
        _ data: Data, @ViewBuilder card: @escaping (Data.Element) -> Content
    ) -> some View where Data.Element: Identifiable {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 14) {
                ForEach(data) { card($0) }
            }
            .padding(.horizontal, 20)
        }
    }

    private func carousel<Data: RandomAccessCollection, ID: Hashable, Content: View>(
        _ data: Data, id: KeyPath<Data.Element, ID>, @ViewBuilder card: @escaping (Data.Element) -> Content
    ) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 14) {
                ForEach(data, id: id) { card($0) }
            }
            .padding(.horizontal, 20)
        }
    }

    // MARK: - Hero

    private var heroBanner: some View {
        Group {
            if heroItems.isEmpty {
                RoundedRectangle(cornerRadius: 20).fill(Color(.secondarySystemGroupedBackground))
                    .frame(height: 190).padding(.horizontal, 20)
            } else {
                ZStack(alignment: .bottomTrailing) {
                    TabView(selection: $heroIndex) {
                        ForEach(Array(heroItems.enumerated()), id: \.element.id) { index, item in
                            heroCard(item).tag(index)
                        }
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                    .frame(height: 190)

                    Text("\(min(heroIndex + 1, heroItems.count))/\(heroItems.count)")
                        .font(.caption).foregroundStyle(.white)
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(Capsule().fill(.black.opacity(0.4)))
                        .padding(24)
                }
                .padding(.horizontal, 20)
            }
        }
    }

    private func heroCard(_ item: FoodItem) -> some View {
        let discount = 10 + (abs(item.id.hashValue) % 4) * 5
        return ZStack(alignment: .leading) {
            HStack(spacing: 0) {
                Spacer()
                FoodItemRemoteImage(urlString: item.img)
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 220, height: 190)
                    .clipped()
            }
            LinearGradient(colors: [.black, .black.opacity(0.85), .black.opacity(0.1)],
                           startPoint: .leading, endPoint: .trailing)
            VStack(alignment: .leading, spacing: 8) {
                Label("HOT DEAL", systemImage: "flame.fill")
                    .font(.caption.bold()).foregroundStyle(.orange)
                Text(item.name)
                    .font(.title2.bold()).foregroundStyle(.white).lineLimit(2)
                (Text("\(discount)% ").foregroundStyle(Color.pink) + Text("OFF today").foregroundStyle(Color.pink))
                    .font(.subheadline.weight(.semibold))
                Button { open(item) } label: {
                    HStack(spacing: 6) {
                        Text("Order Now").font(.subheadline.bold())
                        Image(systemName: "arrow.right").font(.caption.bold())
                    }
                    .foregroundStyle(.black)
                    .padding(.horizontal, 16).padding(.vertical, 10)
                    .background(Capsule().fill(.white))
                }
                .padding(.top, 4)
            }
            .padding(20)
        }
        .frame(height: 190)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    // MARK: - Categories

    private var categoryChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 14) {
                ForEach(Self.homeCategories, id: \.title) { cat in
                    let selected = selectedHome == cat.title
                    Button { selectCategory(cat) } label: {
                        VStack(spacing: 6) {
                            Text(cat.emoji).font(.system(size: 26))
                                .frame(width: 56, height: 56)
                                .background(Circle().fill(Color(.secondarySystemGroupedBackground)))
                                .overlay(Circle().stroke(Color.pink, lineWidth: selected ? 2 : 0))
                                .background(Circle().fill(selected ? Color.pink.opacity(0.1) : .clear))
                            Text(cat.title)
                                .font(.caption).fontWeight(selected ? .bold : .regular)
                                .foregroundStyle(selected ? Color.pink : .primary)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
        }
    }

    private func selectCategory(_ cat: HomeCategory) {
        selectedHome = cat.title
        viewModel.searchText = ""
        viewModel.selectedCategories = Set(cat.categories ?? Self.defaultCategories)
        analytics.log(.categorySelected(title: cat.title))
    }

    // MARK: - Analytics helpers

    private func toggleFavorite(_ item: FoodItem) {
        let wasFavorite = favoritesManager.isFavorite(item)
        favoritesManager.toggle(item)
        analytics.log(wasFavorite ? .itemUnfavorited(item, source: "home")
                                  : .itemFavorited(item, source: "home"))
    }

    private func addToCart(_ item: FoodItem) {
        order.add(item)
        analytics.log(.addToCart(item, source: "home"))
    }

    // MARK: - Search results

    private var searchResults: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(Array(viewModel.foodItems.enumerated()), id: \.element.id) { index, item in
                    FoodSearchRow(item: item,
                                  isFavorite: favoritesManager.isFavorite(item),
                                  onToggleFavorite: { toggleFavorite(item) },
                                  onAdd: { addToCart(item) })
                        .contentShape(Rectangle())
                        .onTapGesture { open(item) }
                        .onAppear { if index == viewModel.foodItems.count - 1 { viewModel.loadMore() } }
                    Divider().padding(.leading, 92)
                }
            }
            .padding(.vertical, 8)
        }
    }

    private func open(_ item: FoodItem) {
        viewModel.selectedFoodItem = item
        viewModel.isShowingDetail = true
        analytics.log(.viewItem(item))
    }

    // MARK: - Static config

    struct HomeCategory {
        let title: String
        let emoji: String
        let categories: [MenuCategory]?  // nil → All
    }

    private static let defaultCategories: [MenuCategory] = [.burgers, .pizzas, .friedChicken, .desserts]

    private static let homeCategories: [HomeCategory] = [
        HomeCategory(title: String(localized: "All"), emoji: "🍱", categories: nil),
        HomeCategory(title: MenuCategory.pizzas.title, emoji: "🍕", categories: [.pizzas]),
        HomeCategory(title: MenuCategory.burgers.title, emoji: "🍔", categories: [.burgers]),
        HomeCategory(title: MenuCategory.friedChicken.title, emoji: "🍗", categories: [.friedChicken]),
        HomeCategory(title: MenuCategory.bbqs.title, emoji: "🍖", categories: [.bbqs]),
        HomeCategory(title: MenuCategory.steaks.title, emoji: "🥩", categories: [.steaks]),
        HomeCategory(title: MenuCategory.desserts.title, emoji: "🍰", categories: [.desserts]),
        HomeCategory(title: MenuCategory.drinks.title, emoji: "🥤", categories: [.drinks])
    ]

    private static func dealBadge(_ index: Int) -> DealBadge {
        switch index % 3 {
        case 0: return DealBadge(text: "20% " + String(localized: "OFF"), free: false)
        case 1: return DealBadge(text: "15% " + String(localized: "OFF"), free: false)
        default: return DealBadge(text: String(localized: "FREE DELIVERY"), free: true)
        }
    }
}

struct DealBadge { let text: String; let free: Bool }

// MARK: - Restaurant card

private struct RestaurantCard: View {
    let item: FoodItem
    let isFavorite: Bool
    let onToggleFavorite: () -> Void
    let onTap: () -> Void

    private var priceLevel: String {
        switch item.price {
        case ..<8: return "$"
        case ..<15: return "$$"
        default: return "$$$"
        }
    }
    private var reviews: Int { 120 + abs(item.id.hashValue) % 280 }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topTrailing) {
                FoodItemRemoteImage(urlString: item.img)
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 280, height: 150).clipped()
                Button(action: onToggleFavorite) {
                    Image(systemName: isFavorite ? "heart.fill" : "heart")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(isFavorite ? .red : .secondary)
                        .padding(8).background(Circle().fill(Color(.systemBackground).opacity(0.92)))
                }
                .padding(10)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text(item.restaurantName).font(.headline)
                Text(item.country).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                HStack(spacing: 10) {
                    Label("\(item.rate).0 (\(reviews))", systemImage: "star.fill")
                        .font(.caption).foregroundStyle(.primary)
                        .labelStyle(StarLabelStyle())
                    Text(item.deliveryEstimate).font(.caption).foregroundStyle(.secondary)
                    Text(priceLevel).font(.caption).foregroundStyle(.secondary)
                }
            }
            .padding(12)
        }
        .frame(width: 280)
        .background(RoundedRectangle(cornerRadius: 18).fill(Color(.secondarySystemGroupedBackground)))
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
    }
}

private struct StarLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 3) {
            configuration.icon.foregroundStyle(.yellow)
            configuration.title
        }
    }
}

// MARK: - Dish card (recommended)

private struct DishCard: View {
    let item: FoodItem
    let isFavorite: Bool
    let onToggleFavorite: () -> Void
    let onAdd: () -> Void
    let onTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack(alignment: .topTrailing) {
                FoodItemRemoteImage(urlString: item.img)
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 150, height: 120).clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                Button(action: onToggleFavorite) {
                    Image(systemName: isFavorite ? "heart.fill" : "heart")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(isFavorite ? .red : .secondary)
                        .padding(7).background(Circle().fill(Color(.systemBackground).opacity(0.92)))
                }
                .padding(8)
            }
            Text(item.name).font(.subheadline.bold()).lineLimit(1)
            Text(item.restaurantName).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            HStack {
                Text(String(format: "$ %.0f", item.price)).font(.subheadline.weight(.heavy))
                Spacer()
                Button(action: onAdd) {
                    Image(systemName: "plus")
                        .font(.system(size: 13, weight: .bold)).foregroundStyle(Color.pink)
                        .padding(7).background(Circle().fill(Color.pink.opacity(0.15)))
                }
            }
        }
        .frame(width: 150)
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 18).fill(Color(.secondarySystemGroupedBackground)))
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
    }
}

// MARK: - Deal card

private struct DealCard: View {
    let item: FoodItem
    let badge: DealBadge
    let onTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack(alignment: .topLeading) {
                FoodItemRemoteImage(urlString: item.img)
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 170, height: 110).clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                Text(badge.text)
                    .font(.caption2.bold()).foregroundStyle(.white)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(Capsule().fill(Color.pink))
                    .padding(8)
            }
            Text(item.name).font(.caption.weight(.semibold)).lineLimit(1)
            Text(String(format: "$ %.2f", item.price)).font(.caption).foregroundStyle(.secondary)
        }
        .frame(width: 170)
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 18).fill(Color(.secondarySystemGroupedBackground)))
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
    }
}

// MARK: - Search result row

private struct FoodSearchRow: View {
    let item: FoodItem
    let isFavorite: Bool
    let onToggleFavorite: () -> Void
    let onAdd: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            FoodItemRemoteImage(urlString: item.img)
                .aspectRatio(contentMode: .fill)
                .frame(width: 64, height: 64)
                .clipShape(RoundedRectangle(cornerRadius: 14))
            VStack(alignment: .leading, spacing: 3) {
                Text(item.name).font(.subheadline.bold()).lineLimit(1)
                Text(item.restaurantName).font(.caption).foregroundStyle(.secondary)
                Text(String(format: "$ %.2f", item.price)).font(.subheadline.weight(.semibold))
            }
            Spacer()
            Button(action: onToggleFavorite) {
                Image(systemName: isFavorite ? "heart.fill" : "heart")
                    .foregroundStyle(isFavorite ? .red : .secondary)
            }
            Button(action: onAdd) {
                Image(systemName: "plus")
                    .font(.system(size: 13, weight: .bold)).foregroundStyle(Color.pink)
                    .padding(7).background(Circle().fill(Color.pink.opacity(0.15)))
            }
        }
        .padding(.horizontal, 20).padding(.vertical, 10)
    }
}

#Preview {
    MenuListView(networkManager: NetworkManager(service: APIService(urlSession: .shared)))
        .environmentObject(FavoritesManager())
        .environmentObject(Order())
        .environmentObject(NotificationsManager())
}
