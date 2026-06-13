import SwiftUI

/// Экран «все блюда» — открывается по «See all» на Home. Один столбик ячеек
/// в стиле блока «All dishes»; тап по ячейке открывает `FoodItemDetailView`.
struct AllDishesListView: View {
    let title: String
    let dishes: [FoodItem]
    let analytics: AnalyticsService

    @StateObject private var viewModel: AllDishesListViewModel
    @EnvironmentObject private var favoritesManager: FavoritesManager
    @EnvironmentObject private var order: Order

    init(title: String = String(localized: "All dishes"), dishes: [FoodItem], analytics: AnalyticsService) {
        self.title = title
        self.dishes = dishes
        self.analytics = analytics
        _viewModel = StateObject(wrappedValue: AllDishesListViewModel(analytics: analytics))
    }

    var body: some View {
        ZStack {
            Color(.systemGroupedBackground).ignoresSafeArea()

            ScrollView {
                LazyVGrid(
                    columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
                    spacing: 12
                ) {
                    ForEach(dishes) { item in
                        DishCardView(
                            item: item,
                            isFavorite: favoritesManager.isFavorite(item),
                            quantity: order.quantity(of: item),
                            onToggleFavorite: { viewModel.toggleFavorite(item, favoritesManager: favoritesManager) },
                            onAdd: { viewModel.addToCart(item, order: order) },
                            onRemove: { viewModel.removeFromCart(item, order: order) },
                            onTap: { viewModel.open(item) }
                        )
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .blur(radius: viewModel.showingDetail ? 20 : 0)
            .disabled(viewModel.showingDetail)

            if viewModel.showingDetail, let item = viewModel.selected {
                FoodItemDetailView(foodItem: item, analytics: analytics, isShowingDetail: $viewModel.showingDetail)
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
