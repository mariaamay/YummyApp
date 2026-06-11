import SwiftUI

struct OrderView: View {

    @EnvironmentObject var order: Order
    @EnvironmentObject var orderHistory: OrderHistoryManager
    @State private var trackedOrder: TrackedOrder?

    var body: some View {
        NavigationStack {
            ZStack {
                VStack {
                    List {
                        ForEach(order.items) { item in
                            FoodItemListCell(foodItem: item)
                        }
                        .onDelete(perform: order.deleteItems)
                    }
                    .listStyle(PlainListStyle())
                        
                    
                    Spacer()
                    Button {
                        placeOrder()
                    } label: {
                        Text(verbatim: "$\(String(format: "%.2f", order.totalPrice)) - ") + Text("Place Order")
                    }
                    .modifier(StandardButtonStyle())
                    .disabled(order.items.isEmpty)
                    .padding(.bottom, 25)
                }
                
                if order.items.isEmpty {
                    EmptyState(imageName: "empty-order",
                               message: "You have no items in your order.\nPlease add a food item!")
                }
            }
            .navigationTitle(Text("Order"))
            .sheet(item: $trackedOrder) { tracked in
                DeliveryTrackingView(order: tracked)
            }
        }
    }

    private func placeOrder() {
        guard !order.items.isEmpty else { return }
        let placed = order.items
        orderHistory.record(items: placed)
        order.items.removeAll()
        trackedOrder = TrackedOrder(
            itemCount: placed.count,
            total: placed.reduce(0) { $0 + $1.price },
            originHint: placed.first?.country
        )
    }
}

#Preview {
    OrderView()
}
