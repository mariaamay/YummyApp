import SwiftUI

struct FoodItemDetailView: View {
    
    @EnvironmentObject var order: Order
    @EnvironmentObject var favoritesManager: FavoritesManager
    @Environment(\.analytics) private var analytics

    let foodItem: FoodItem
    @Binding var isShowingDetail: Bool
    
    var body: some View {
        VStack {
            FoodItemRemoteImage(urlString: foodItem.img)
                .aspectRatio(contentMode: .fill)
                .frame(width: 235, height: 225)
                .cornerRadius(8)
                .padding()
            VStack {
                Text(foodItem.name)
                    .font(.title2)
                    .fontWeight(.semibold)
                    .padding(.top)

                Text(foodItem.dsc)
                    .font(.body)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding()

                HStack(spacing: 40) {
                    NutritionInfo(
                        title: "Rate",
                        value: String(repeating: "★", count: min(max(foodItem.rate, 0), 5))
                             + String(repeating: "☆", count: 5 - min(max(foodItem.rate, 0), 5))
                    )
                    NutritionInfo(title: "Country", value: "\(foodItem.country)")
                }
            }

            HStack(spacing: 12) {
                Button {
                    favoritesManager.toggle(foodItem)
                } label: {
                    Image(systemName: favoritesManager.isFavorite(foodItem) ? "heart.fill" : "heart")
                        .font(.title2)
                        .foregroundColor(.red)
                        .frame(maxHeight: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(.red.opacity(0.3))
                .controlSize(.large)

                Button {
                    order.add(foodItem)
                    analytics.log(.addToCart(foodItem, source: "detail"))
                    isShowingDetail = false
                } label: {
                    (Text(verbatim: "$\(String(format: "%.2f", foodItem.price)) - ") + Text("Add To Order"))
                        .frame(maxHeight: .infinity)
                }
                .modifier(StandardButtonStyle())
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(30)
        }
        .frame(width: 300)
        .frame(minHeight: 525)
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 40)
        .overlay(Button {
            isShowingDetail = false
        } label: {
            XDismissButton()
        }, alignment: .topTrailing)
    }
}


struct NutritionInfo: View {

    var title: LocalizedStringKey
    var value: String
    
    var body: some View {
        VStack(spacing: 5) {
            Text(title)
                .bold()
                .font(.caption)
            Text(value)
                .foregroundStyle(.secondary)
                .fontWeight(.semibold)
                .italic()
        }
    }
}

#Preview {
    FoodItemDetailView(foodItem: MockData.sampleFoodItem, isShowingDetail: .constant(true))
}
