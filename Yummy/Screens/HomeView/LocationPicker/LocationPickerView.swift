import SwiftUI
import MapKit

/// Выбор адреса доставки на карте: пользователь двигает карту под фиксированным
/// пином (центр = выбранная точка), снизу показывается геокодированный адрес.
struct LocationPickerView: View {
    /// Возвращает выбранную координату и её адрес.
    let onConfirm: (CLLocationCoordinate2D, String) -> Void
    
    @StateObject private var viewModel = LocationPickerViewModel()
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                Map(position: $viewModel.cameraPosition)
                    .onMapCameraChange(frequency: .onEnd) { context in
                        viewModel.mapCenterChanged(to: context.region.center)
                    }
                    .ignoresSafeArea(edges: .bottom)
                
                // Фиксированный пин по центру (его «остриё» указывает на center).
                Image(systemName: "mappin")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(Color.pink)
                    .shadow(radius: 3)
                    .offset(y: -17)
                    .allowsHitTesting(false)
                    .frame(maxHeight: .infinity)
                
                bottomCard
            }
            .navigationTitle("Choose location")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .task { await viewModel.centerOnUser() }
        }
    }
}
    
extension LocationPickerView {
    private var bottomCard: some View {
        VStack(spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: "location.fill").foregroundStyle(Color.pink)
                Text(viewModel.addressText)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Button {
                onConfirm(viewModel.center, viewModel.addressText)
                dismiss()
            } label: {
                Text("Confirm location")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Capsule().fill(Color.pink))
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 20).fill(Color(.systemBackground)))
        .shadow(color: .black.opacity(0.12), radius: 10, y: 4)
        .padding(16)
    }
}
