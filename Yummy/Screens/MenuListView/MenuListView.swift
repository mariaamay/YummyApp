import SwiftUI

struct MenuListView: View {

    let networkManager: NetworkManagerProtocol
    @StateObject private var viewModel: MenuListViewModel
    @EnvironmentObject private var favoritesManager: FavoritesManager

    init(networkManager: NetworkManagerProtocol) {
        self.networkManager = networkManager
        _viewModel = StateObject(wrappedValue: MenuListViewModel(networkManager: networkManager))
    }

    var body: some View {
        ZStack {
            NavigationStack {
                VStack {
                    categorySelector

                    List {
                        ForEach(Array(viewModel.foodItems.enumerated()), id: \.element.id) { index, item in
                            FoodItemListCell(foodItem: item)
                                .onTapGesture {
                                    viewModel.isShowingDetail = true
                                    viewModel.selectedFoodItem = item
                                }
                                .onAppear {
                                    if index == viewModel.foodItems.count - 1 {
                                        viewModel.loadMore()
                                    }
                                }
                                .swipeActions(edge: .leading, allowsFullSwipe: true) {
                                    Button {
                                        favoritesManager.toggle(item)
                                    } label: {
                                        Label(
                                            favoritesManager.isFavorite(item)
                                                ? String(localized: "Remove from favorites")
                                                : String(localized: "Add to favorites"),
                                            systemImage: favoritesManager.isFavorite(item) ? "heart.slash.fill" : "heart.fill"
                                        )
                                    }
                                    .tint(.brandPrimary)
                                }
                        }

                        if viewModel.hasMore {
                            HStack {
                                Spacer()
                                ProgressView()
                                Spacer()
                            }
                            .listRowBackground(Color.clear)
                        }
                    }
                    .listStyle(.plain)
                }
                .navigationTitle("Menu")
                .disabled(viewModel.isShowingDetail)
                .searchable(text: $viewModel.searchText, prompt: "Search by name, description, country")
            }
            .task {
                await viewModel.fetchFoodItems()
            }
            .blur(radius: viewModel.isShowingDetail ? 20 : 0)
            
            if viewModel.isShowingDetail {
                FoodItemDetailView(
                    foodItem: viewModel.selectedFoodItem!,
                    isShowingDetail: $viewModel.isShowingDetail
                )
            }
            
            if viewModel.isLoading {
                LoadingView()
            }
        }
        .alert(item: $viewModel.alertItem) { alertItem in
            Alert(title: alertItem.title,
                  message: alertItem.message,
                  dismissButton: alertItem.dismissButton)
        }
    }

    private var categorySelector: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(MenuCategory.allCases) { category in
                    Button {
                        toggleCategory(category)
                    } label: {
                        Text(category.title)
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .foregroundColor(viewModel.selectedCategories.contains(category) ? .white : .primary)
                            .background(viewModel.selectedCategories.contains(category) ? Color.brandPrimary : Color.secondary.opacity(0.2))
                            .clipShape(Capsule())
                    }
                }
            }
            .padding()
        }
    }

    private func toggleCategory(_ category: MenuCategory) {
        if viewModel.selectedCategories.contains(category) {
            guard viewModel.selectedCategories.count > 1 else { return }
            viewModel.selectedCategories.remove(category)
        } else {
            viewModel.selectedCategories.insert(category)
        }
    }
}

#Preview {
    MenuListView(networkManager: NetworkManager(service: APIService(urlSession: .shared)))
}
