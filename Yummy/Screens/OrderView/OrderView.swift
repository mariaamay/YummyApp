import SwiftUI

struct OrderView: View {

    @EnvironmentObject var order: Order
    @EnvironmentObject var orderHistory: OrderHistoryManager
    @State private var showOrderPlacedAlert = false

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
                        Text("$\(order.totalPrice, specifier: "%.2f") - Place Order")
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
            .alert("Order Placed", isPresented: $showOrderPlacedAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("Thanks! Your order has been placed. Find it under Reorder anytime.")
            }
        }
    }

    private func placeOrder() {
        guard !order.items.isEmpty else { return }
        orderHistory.record(items: order.items)
        order.items.removeAll()
        showOrderPlacedAlert = true
    }
}

#Preview {
    OrderView()
}
