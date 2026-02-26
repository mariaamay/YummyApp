import SwiftUI

final class Order: ObservableObject {
    
    @Published var items: [FoodItem] = []
    
    var totalPrice: Double {
        items.reduce(0) { $0 + $1.price }
    }
    
    func add(_ foodItem: FoodItem) {
        items.append(foodItem)
    }
    
    func deleteItems(at offsets: IndexSet) {
        items.remove(atOffsets: offsets)
    }
}
