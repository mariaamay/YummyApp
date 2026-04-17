import SwiftUI

struct FoodItemDetailView: View {
    
    @EnvironmentObject var order: Order
    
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
                
                Text(foodItem.dsc)
                    .font(.body)
                    .multilineTextAlignment(.center)
                    .padding()
                
                HStack(spacing: 40) {
                    NutritionInfo(title: "Rate", value: "\(foodItem.rate) g")
                    NutritionInfo(title: "Country", value: "\(foodItem.country) g")
                }
            }
            
            Spacer()
            
            Button {
                order.add(foodItem)
                isShowingDetail = false
            } label: {
                Text("$\(foodItem.price, specifier: "%.2f") - Add To Order")
            }
            .modifier(StandardButtonStyle())
            .padding(30)
        }
        .frame(width: 300, height: 525)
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
    
    var title: String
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
