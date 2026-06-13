import SwiftUI
import MapKit

/// Контент шторки отслеживания доставки: карта + информационная панель.
struct DeliveryTrackingView: View {
    
    let order: TrackedOrder

    @StateObject private var viewModel: DeliveryTrackingViewModel
    @State private var detent: PresentationDetent = .medium
    @Environment(\.dismiss) private var dismiss

    init(order: TrackedOrder, deliveryAddress: String = "") {
        self.order = order
        self._viewModel = StateObject(
            wrappedValue: DeliveryTrackingViewModel(order: order, deliveryAddress: deliveryAddress)
        )
    }
    
    var body: some View {
        VStack(spacing: 0) {
            map
            infoPanel
        }
        .ignoresSafeArea(edges: .top)
        .presentationDetents([.medium, .large], selection: $detent)
        .presentationDragIndicator(.visible)
        .task { await viewModel.start() }
    }
    
}

extension DeliveryTrackingView {
    // MARK: - Map

    private var map: some View {
        Map(position: $viewModel.cameraPosition) {
            if !viewModel.routeCoordinates.isEmpty {
                MapPolyline(coordinates: viewModel.routeCoordinates)
                    .stroke(Color.pink, lineWidth: 5)
            }
            if let restaurant = viewModel.restaurant {
                Annotation("Restaurant", coordinate: restaurant) {
                    MapBadge(systemName: "fork.knife", color: .orange)
                }
            }
            if let destination = viewModel.destination {
                Annotation("You", coordinate: destination) {
                    MapBadge(systemName: "house.fill", color: .blue)
                }
            }
            if let courier = viewModel.courier {
                Annotation(viewModel.courierName, coordinate: courier) {
                    MapBadge(systemName: "bicycle", color: .pink)
                }
            }
        }
        .overlay(alignment: .topTrailing) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.title)
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, .black.opacity(0.4))
                    .padding()
            }
        }
    }

    // MARK: - Info panel
    
    private var infoPanel: some View {
        VStack(spacing: 12) {
            Text(viewModel.etaText)
                .font(.title3.weight(.bold))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            ProgressView(value: viewModel.progress)
                .tint(.pink)
            
            HStack {
                Label("Courier \(viewModel.courierName)", systemImage: "bicycle")
                Spacer()
                Text(String(localized: "\(order.itemCount) items"))
                + Text(verbatim: " · $\(String(format: "%.2f", order.total))")
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color(.systemBackground))
        .contentShape(Rectangle())
        .onTapGesture { detent = .large }
    }

    private func MapBadge(systemName: String, color: Color) -> some View {
        Image(systemName: systemName)
            .font(.system(size: 16, weight: .bold))
            .foregroundStyle(.white)
            .padding(8)
            .background(color, in: Circle())
            .overlay(Circle().stroke(.white, lineWidth: 2))
            .shadow(radius: 3)
    }
}
