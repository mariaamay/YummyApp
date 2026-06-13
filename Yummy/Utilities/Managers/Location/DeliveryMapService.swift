import MapKit

/// Обёртка над MapKit для экрана доставки: поиск ресторана, маршрут, геокодинг.
struct DeliveryMapService {

    /// Ближайшие рестораны рядом с точкой, отсортированные по расстоянию (ближайший — первый).
    func nearestRestaurants(around coordinate: CLLocationCoordinate2D, limit: Int = 5) async -> [CLLocationCoordinate2D] {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = "restaurants"
        request.region = MKCoordinateRegion(
            center: coordinate,
            latitudinalMeters: 4000,
            longitudinalMeters: 4000
        )

        guard let response = try? await MKLocalSearch(request: request).start() else { return [] }

        let here = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        return response.mapItems
            .compactMap { item -> (CLLocationCoordinate2D, CLLocationDistance)? in
                guard let location = item.placemark.location else { return nil }
                return (item.placemark.coordinate, here.distance(from: location))
            }
            .sorted { $0.1 < $1.1 }
            .prefix(limit)
            .map { $0.0 }
    }

    /// Ближайший ресторан рядом с точкой через `MKLocalSearch` (без ключа).
    func nearestRestaurant(around coordinate: CLLocationCoordinate2D) async -> CLLocationCoordinate2D? {
        await nearestRestaurants(around: coordinate, limit: 1).first
    }

    /// Маршрут между двумя точками для авто.
    func route(from source: CLLocationCoordinate2D, to destination: CLLocationCoordinate2D) async -> MKRoute? {
        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: source))
        request.destination = MKMapItem(placemark: MKPlacemark(coordinate: destination))
        request.transportType = .automobile

        guard let response = try? await MKDirections(request: request).calculate() else { return nil }
        return response.routes.first
    }

    /// Геокодинг адреса/страны — фолбэк, когда геолокация недоступна.
    func geocode(_ address: String) async -> CLLocationCoordinate2D? {
        let placemarks = try? await CLGeocoder().geocodeAddressString(address)
        return placemarks?.first?.location?.coordinate
    }

    /// Обратный геокодинг: координата → человекочитаемый адрес (город, улица).
    func placeName(for coordinate: CLLocationCoordinate2D) async -> String? {
        let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        guard let p = try? await CLGeocoder().reverseGeocodeLocation(location).first else { return nil }
        var street = p.thoroughfare ?? ""
        if let num = p.subThoroughfare, !street.isEmpty { street += " \(num)" }
        let parts = [p.locality, street.isEmpty ? nil : street].compactMap { $0 }
        return parts.isEmpty ? p.name : parts.joined(separator: ", ")
    }
}
