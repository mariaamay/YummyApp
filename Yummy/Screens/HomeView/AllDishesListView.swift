import SwiftUI

/// Экран «все блюда» — открывается по «See all» на Home. Один столбик ячеек
/// в стиле блока «All dishes»; тап по ячейке открывает `FoodItemDetailView`.
struct AllDishesListView: View {

    var title: String = String(localized: "All dishes")
    let dishes: [FoodItem]

    @EnvironmentObject private var favoritesManager: FavoritesManager
    @EnvironmentObject private var order: Order
    @Environment(\.analytics) private var analytics

    @State private var selected: FoodItem?
    @State private var showingDetail = false

    var body: some View {
        ZStack {
            Color(.systemGroupedBackground).ignoresSafeArea()

            ScrollView {
                LazyVGrid(
                    columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
                    spacing: 12
                ) {
                    ForEach(dishes) { item in
                        DishCard(
                            item: item,
                            isFavorite: favoritesManager.isFavorite(item),
                            quantity: order.quantity(of: item),
                            onToggleFavorite: { toggleFavorite(item) },
                            onAdd: { addToCart(item) },
                            onRemove: { removeFromCart(item) },
                            onTap: { open(item) }
                        )
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .blur(radius: showingDetail ? 20 : 0)
            .disabled(showingDetail)

            if showingDetail, let item = selected {
                FoodItemDetailView(foodItem: item, isShowingDetail: $showingDetail)
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func toggleFavorite(_ item: FoodItem) {
        let wasFavorite = favoritesManager.isFavorite(item)
        favoritesManager.toggle(item)
        analytics.log(wasFavorite ? .itemUnfavorited(item, source: "all_dishes")
                                  : .itemFavorited(item, source: "all_dishes"))
    }

    private func addToCart(_ item: FoodItem) {
        order.add(item)
        analytics.log(.addToCart(item, source: "all_dishes"))
    }

    private func removeFromCart(_ item: FoodItem) {
        order.removeOne(item)
        analytics.log(.orderItemRemoved(item))
    }

    private func open(_ item: FoodItem) {
        selected = item
        showingDetail = true
        analytics.log(.viewItem(item))
    }
}
