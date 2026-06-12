import SwiftUI
import MapKit

/// Логика экрана выбора адреса: геопозиция устройства, положение карты и
/// обратный геокодинг центра с дебаунсом.
@MainActor final class LocationPickerViewModel: ObservableObject {

    /// Дефолтная точка, если геолокация недоступна (центр Москвы).
    static let fallback = CLLocationCoordinate2D(latitude: 55.7558, longitude: 37.6173)

    private let locationService = LocationService()
    private let mapService = DeliveryMapService()
    private var geocodeTask: Task<Void, Never>?

    @Published var cameraPosition: MapCameraPosition = .region(
        MKCoordinateRegion(center: fallback, span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02))
    )
    @Published var center = fallback
    @Published var addressText = String(localized: "Locating…")

    /// Центрирует карту на текущей геопозиции (или на фолбэке).
    func centerOnUser() async {
        let coordinate = await locationService.currentLocation() ?? Self.fallback
        center = coordinate
        cameraPosition = .region(
            MKCoordinateRegion(center: coordinate, span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01))
        )
        scheduleGeocode()
    }

    /// Карту подвигали — обновляем выбранную точку и пересчитываем адрес.
    func mapCenterChanged(to coordinate: CLLocationCoordinate2D) {
        center = coordinate
        scheduleGeocode()
    }

    /// Геокодим центр с дебаунсом, чтобы не дёргать CLGeocoder на каждом кадре.
    private func scheduleGeocode() {
        geocodeTask?.cancel()
        let coordinate = center
        geocodeTask = Task {
            try? await Task.sleep(nanoseconds: 400_000_000)
            guard !Task.isCancelled else { return }
            let name = await mapService.placeName(for: coordinate)
            guard !Task.isCancelled else { return }
            addressText = name ?? String(localized: "Set your location")
        }
    }
}
