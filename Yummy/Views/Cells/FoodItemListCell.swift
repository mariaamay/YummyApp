import SwiftUI

struct FoodItemListCell: View {
    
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
                Text("$\(foodItem.price, specifier: "%.2f")")
                    .foregroundColor(.secondary)
                    .fontWeight(.semibold)
            }
            .padding(.leading)
        }
    }
}

#Preview {
    FoodItemListCell(foodItem: MockData.sampleFoodItem)
}
