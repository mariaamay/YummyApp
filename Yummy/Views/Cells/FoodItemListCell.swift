import SwiftUI

struct FoodItemListCell: View {

    @EnvironmentObject private var favoritesManager: FavoritesManager

    let foodItem: FoodItem

    var body: some View {
        HStack {
            FoodItemRemoteImage(urlString: foodItem.img)
                .aspectRatio(contentMode: .fill)
                .frame(width: 120, height: 90)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 5) {
                Text(foodItem.name)
                    .font(.title2)
                    .fontWeight(.medium)
                    .lineLimit(1)
                Text(foodItem.dsc)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
                Text("$\(foodItem.price, specifier: "%.2f")")
                    .foregroundColor(.secondary)
                    .fontWeight(.semibold)
            }
            .padding(.leading)

            Spacer()

            Button {
                favoritesManager.toggle(foodItem)
            } label: {
                Image(systemName: favoritesManager.isFavorite(foodItem) ? "heart.fill" : "heart")
                    .font(.title3)
                    .foregroundColor(.red)
            }
            .buttonStyle(.borderless)
        }
    }
}

#Preview {
    FoodItemListCell(foodItem: MockData.sampleFoodItem)
        .environmentObject(FavoritesManager())
}
