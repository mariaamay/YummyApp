import SwiftUI

struct MenuListView: View {

    let networkManager: NetworkManagerProtocol
    @StateObject private var viewModel: MenuListViewModel

    init(networkManager: NetworkManagerProtocol) {
        self.networkManager = networkManager
        _viewModel = StateObject(wrappedValue: MenuListViewModel(networkManager: networkManager))
    }

    var body: some View {
        ZStack {
            NavigationStack {
                List(viewModel.foodItems) { item in
                    FoodItemListCell(foodItem: item)
//                        .listRowSeparator(.hidden)
//                        .listRowSeparatorTint(.brandPrimary)
                        .onTapGesture {
                            viewModel.isShowingDetail = true
                            viewModel.selectedFoodItem = item
                        }
                }
                .navigationTitle(" 🍕 Menu")
                .listStyle(PlainListStyle())
                .disabled(viewModel.isShowingDetail)
            }
//            .onAppear {
//                viewModel.getFoodItems()
//            }
            .task {
                viewModel.fetchFoodItems()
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
}

#Preview {
    MenuListView(networkManager: NetworkManager(service: APIService(urlSession: .shared)))
}
