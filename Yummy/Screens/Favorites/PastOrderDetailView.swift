import SwiftUI

/// Состав прошлого заказа: список позиций с количеством и итоговой суммой.
/// Только просмотр — повтор заказа доступен по кнопке ↻ на карточке.
struct PastOrderDetailView: View {

    let order: PastOrder

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .short
        return f
    }()

    /// Позиции, сгруппированные по количеству (как в корзине).
    private var lines: [(item: FoodItem, quantity: Int)] {
        var ids: [String] = []
        var map: [String: (item: FoodItem, quantity: Int)] = [:]
        for item in order.items {
            if map[item.id] == nil { ids.append(item.id) }
            map[item.id, default: (item, 0)].quantity += 1
        }
        return ids.compactMap { map[$0] }
    }

    var body: some View {
        List {
            Section {
                ForEach(lines, id: \.item.id) { line in
                    HStack(spacing: 12) {
                        FoodItemRemoteImage(urlString: line.item.img)
                            .aspectRatio(contentMode: .fill)
                            .frame(width: 56, height: 56)
                            .clipShape(RoundedRectangle(cornerRadius: 12))

                        VStack(alignment: .leading, spacing: 2) {
                            Text(line.item.name).font(.subheadline.bold()).lineLimit(1)
                            Text(line.item.restaurantName).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(String(format: "$ %.2f", line.item.price)).font(.subheadline.weight(.semibold))
                            if line.quantity > 1 {
                                Text("×\(line.quantity)").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
            } header: {
                Text(String(localized: "\(order.itemCount) items"))
            }

            Section {
                HStack {
                    Text("Total").font(.headline)
                    Spacer()
                    Text(String(format: "$ %.2f", order.totalPrice)).font(.headline)
                }
            }
        }
        .navigationTitle(Self.dateFormatter.string(from: order.date))
        .navigationBarTitleDisplayMode(.inline)
    }
}
