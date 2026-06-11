import MapKit

/// Обёртка над MapKit для экрана доставки: поиск ресторана, маршрут, геокодинг.
struct DeliveryMapService {

    /// Ближайший ресторан рядом с точкой через `MKLocalSearch` (без ключа).
    func nearestRestaurant(around coordinate: CLLocationCoordinate2D) async -> CLLocationCoordinate2D? {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = "restaurants"
        request.region = MKCoordinateRegion(
            center: coordinate,
            latitudinalMeters: 3000,
            longitudinalMeters: 3000
        )

        guard let response = try? await MKLocalSearch(request: request).start() else { return nil }

        let here = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        return response.mapItems
            .min { lhs, rhs in
                lhs.placemark.location.map { here.distance(from: $0) } ?? .greatestFiniteMagnitude
                    < (rhs.placemark.location.map { here.distance(from: $0) } ?? .greatestFiniteMagnitude)
            }?
            .placemark.coordinate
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
