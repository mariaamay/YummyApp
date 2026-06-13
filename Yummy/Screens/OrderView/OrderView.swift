import SwiftUI

/// Корзина: прогресс до бесплатной доставки, позиции с количеством,
/// комментарий к заказу, апселл «People also add» и итоговая сумма с Checkout.
struct OrderView: View {
    
    @EnvironmentObject var order: Order
    @EnvironmentObject var orderHistory: OrderHistoryManager
    @EnvironmentObject var favoritesManager: FavoritesManager
    @EnvironmentObject var deliveryAddressStore: DeliveryAddressStore
    
    private let analytics: AnalyticsService
    @StateObject private var viewModel: OrderViewModel
    @State private var trackedOrder: TrackedOrder?
    @State private var showingNote = false
    
    init(analytics: AnalyticsService) {
        self.analytics = analytics
        _viewModel = StateObject(wrappedValue: OrderViewModel(analytics: analytics))
    }
    
    private var pricing: OrderViewModel.Pricing { viewModel.pricing(subtotal: order.totalPrice) }
    
    private var suggestions: [FoodItem] {
        viewModel.suggestions(cart: order.items,
                              favorites: favoritesManager.favorites,
                              history: orderHistory.orders)
    }
    
    var body: some View {
        ZStack {
            Color(.systemGroupedBackground).ignoresSafeArea()
            
            if order.items.isEmpty {
                VStack(spacing: 0) {
                    header
                    emptyCart
                }
            } else {
                VStack(spacing: 0) {
                    header
                    ScrollView {
                        VStack(spacing: 16) {
                            deliveryProgress
                            cartItems
                            noteRow
                            if !suggestions.isEmpty { suggestionsSection }
                            summaryCard
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 16)
                    }
                }
            }
        }
        .sheet(item: $trackedOrder) { tracked in
            DeliveryTrackingView(order: tracked, deliveryAddress: deliveryAddressStore.current)
        }
        .sheet(isPresented: $showingNote) { noteSheet }
    }
}

extension OrderView {

    // MARK: - Empty state

    private var emptyCart: some View {
        VStack(spacing: 18) {
            Spacer()
            Image(systemName: "cart.badge.plus")
                .font(.system(size: 90, weight: .regular))
                .foregroundStyle(Color.pink.opacity(0.6))
            Text("You have no items in your order.\nPlease add a food item!")
                .font(.title3.weight(.semibold))
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 32)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Header

    private var header: some View {
        VStack(spacing: 2) {
            Text("Your Cart").font(.title2.bold())
            Text(String(localized: "\(order.items.count) items"))
                .font(.subheadline).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color(.systemGroupedBackground))
    }

    // MARK: - Free delivery progress

    private var deliveryProgress: some View {
        HStack(spacing: 14) {
            Image(systemName: "scooter")
                .font(.title2)
                .foregroundStyle(Color.pink)
                .frame(width: 48, height: 48)
                .background(RoundedRectangle(cornerRadius: 14).fill(Color.pink.opacity(0.18)))

            VStack(alignment: .leading, spacing: 6) {
                if pricing.isFreeDelivery {
                    Text("FREE delivery unlocked! 🎉")
                        .font(.subheadline.weight(.semibold))
                } else {
                    Text(String(localized: "You're \(String(format: "$%.2f", pricing.amountToFree)) away from FREE delivery!"))
                        .font(.subheadline.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color(.systemGray5)).frame(height: 6)
                        Capsule().fill(Color.pink)
                            .frame(width: max(6, geo.size.width * pricing.freeDeliveryProgress), height: 6)
                    }
                }
                .frame(height: 6)
            }

            VStack(alignment: .trailing, spacing: 2) {
                Text(String(format: "$%.2f", pricing.subtotal))
                    .font(.subheadline.bold()).foregroundStyle(Color.pink)
                Text(String(format: "/ $%.2f", pricing.freeDeliveryThreshold))
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 18).fill(Color.pink.opacity(0.08)))
    }

    // MARK: - Cart items

    private var cartItems: some View {
        VStack(spacing: 0) {
            ForEach(Array(order.lines.enumerated()), id: \.element.item.id) { index, line in
                SwipeToDeleteRow {
                    order.removeAll(of: line.item)
                    analytics.log(.orderItemRemoved(line.item))
                } content: {
                    CartItemRow(
                        item: line.item,
                        quantity: line.quantity,
                        isFavorite: favoritesManager.isFavorite(line.item),
                        onToggleFavorite: { favoritesManager.toggle(line.item) },
                        onIncrement: { order.add(line.item) },
                        onDecrement: {
                            if line.quantity > 1 { order.removeOne(line.item) }
                            else { order.removeAll(of: line.item) }
                            analytics.log(.orderItemRemoved(line.item))
                        }
                    )
                    .background(Color(.secondarySystemGroupedBackground))
                }
                if index < order.lines.count - 1 {
                    Divider().padding(.leading, 92)
                }
            }
        }
        .padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: 18).fill(Color(.secondarySystemGroupedBackground)))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    // MARK: - Note

    private var noteRow: some View {
        Button { showingNote = true } label: {
            HStack(spacing: 14) {
                Image(systemName: "note.text")
                    .font(.system(size: 16))
                    .foregroundStyle(Color.pink)
                    .frame(width: 44, height: 44)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.pink.opacity(0.15)))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Add a note for restaurant")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(viewModel.note.isEmpty ? String(localized: "E.g. No onions, extra sauce...") : viewModel.note)
                        .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 18).fill(Color(.secondarySystemGroupedBackground)))
        }
        .buttonStyle(.plain)
    }

    private var noteSheet: some View {
        NavigationStack {
            VStack {
                TextField(String(localized: "E.g. No onions, extra sauce..."), text: $viewModel.note, axis: .vertical)
                    .lineLimit(3...6)
                    .padding()
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemGroupedBackground)))
                    .padding()
                Spacer()
            }
            .navigationTitle("Add a note for restaurant")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { showingNote = false }
                }
            }
        }
        .presentationDetents([.medium])
    }

    // MARK: - Suggestions

    private var suggestionsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(String(localized: "People also add") + " ✨")
                .font(.headline)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(suggestions) { item in
                        SuggestionCard(item: item) {
                            order.add(item)
                            analytics.log(.addToCart(item, source: "cart_suggestion"))
                        }
                    }
                }
            }
        }
    }

    // MARK: - Summary

    private var summaryCard: some View {
        VStack(spacing: 16) {
            VStack(spacing: 10) {
                summaryLine(String(localized: "Subtotal"), String(format: "$%.2f", pricing.subtotal))
                summaryLine(String(localized: "Delivery Fee"),
                            pricing.isFreeDelivery ? String(localized: "Free") : String(format: "$%.2f", pricing.deliveryFee),
                            highlight: pricing.isFreeDelivery)
                summaryLine(String(localized: "Service Fee"), String(format: "$%.2f", pricing.serviceFee), info: true)
                Divider()
                HStack {
                    Text("Total").font(.headline)
                    Spacer()
                    Text(String(format: "$%.2f", pricing.total)).font(.headline)
                }
            }

            Button {
                if let tracked = viewModel.placeOrder(order: order, history: orderHistory) {
                    trackedOrder = tracked
                }
            } label: {
                HStack {
                    Spacer()
                    Text("Checkout").font(.headline)
                    Text("•").font(.headline)
                    Text(String(format: "$%.2f", pricing.total)).font(.headline)
                    Spacer()
                    Image(systemName: "arrow.right")
                        .font(.subheadline.bold())
                        .foregroundStyle(Color.pink)
                        .padding(8)
                        .background(Circle().fill(.white))
                }
                .foregroundStyle(.white)
                .padding(.vertical, 16)
                .padding(.horizontal, 18)
                .background(Capsule().fill(Color.pink))
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 18).fill(Color(.secondarySystemGroupedBackground)))
    }

    private func summaryLine(_ title: String, _ value: String, info: Bool = false, highlight: Bool = false) -> some View {
        HStack(spacing: 4) {
            Text(title).foregroundStyle(.secondary)
            if info { Image(systemName: "info.circle").font(.caption).foregroundStyle(.secondary) }
            Spacer()
            Text(value).fontWeight(.semibold)
                .foregroundStyle(highlight ? Color.pink : .primary)
        }
        .font(.subheadline)
    }
}

// MARK: - Swipe-to-delete

/// Оборачивает строку: свайп влево открывает красную кнопку удаления.
private struct SwipeToDeleteRow<Content: View>: View {
    let onDelete: () -> Void
    @ViewBuilder let content: Content

    @State private var offset: CGFloat = 0
    private let actionWidth: CGFloat = 84

    var body: some View {
        ZStack(alignment: .trailing) {
            Button(role: .destructive) {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) { offset = 0 }
                onDelete()
            } label: {
                Image(systemName: "trash.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: actionWidth)
                    .frame(maxHeight: .infinity)
                    .background(Color.red)
            }

            content
                .offset(x: offset)
                .gesture(drag)
        }
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 12)
            .onChanged { value in
                let dx = value.translation.width
                offset = dx < 0 ? max(dx, -actionWidth) : min(0, -actionWidth + dx)
            }
            .onEnded { value in
                withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                    offset = value.translation.width < -actionWidth * 0.5 ? -actionWidth : 0
                }
            }
    }
}

// MARK: - Cart row

private struct CartItemRow: View {
    let item: FoodItem
    let quantity: Int
    let isFavorite: Bool
    let onToggleFavorite: () -> Void
    let onIncrement: () -> Void
    let onDecrement: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack(alignment: .topLeading) {
                FoodItemRemoteImage(urlString: item.img)
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 64, height: 64)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                Button(action: onToggleFavorite) {
                    Image(systemName: isFavorite ? "heart.fill" : "heart")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(isFavorite ? .red : .secondary)
                        .padding(5)
                        .background(Circle().fill(Color(.systemBackground).opacity(0.92)))
                }
                .padding(5)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(item.name).font(.subheadline.bold()).lineLimit(1)
                Text(item.restaurantName).font(.caption).foregroundStyle(.secondary)
                Text(String(format: "$ %.2f", item.price)).font(.subheadline.weight(.semibold))
            }

            Spacer(minLength: 4)

            stepper
        }
        .padding(12)
    }

    private var stepper: some View {
        HStack(spacing: 14) {
            Button(action: onDecrement) {
                Image(systemName: "minus").font(.system(size: 13, weight: .bold))
            }
            Text("\(quantity)").font(.subheadline.bold()).frame(minWidth: 16)
            Button(action: onIncrement) {
                Image(systemName: "plus").font(.system(size: 13, weight: .bold))
            }
        }
        .foregroundStyle(Color.pink)
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(Capsule().fill(Color.pink.opacity(0.12)))
    }
}

// MARK: - Suggestion card

private struct SuggestionCard: View {
    let item: FoodItem
    let onAdd: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            FoodItemRemoteImage(urlString: item.img)
                .aspectRatio(contentMode: .fill)
                .frame(width: 104, height: 84)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            Text(item.name).font(.caption.weight(.semibold)).lineLimit(1)
            HStack {
                Text(String(format: "$ %.2f", item.price)).font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button(action: onAdd) {
                    Image(systemName: "plus")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color.pink)
                        .padding(6)
                        .background(Circle().fill(Color.pink.opacity(0.15)))
                }
            }
        }
        .frame(width: 116)
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color(.secondarySystemGroupedBackground)))
    }
}

#Preview {
    OrderView(analytics: FirebaseAnalyticsService())
        .environmentObject(Order())
        .environmentObject(OrderHistoryManager())
        .environmentObject(FavoritesManager())
        .environmentObject(DeliveryAddressStore())
}
