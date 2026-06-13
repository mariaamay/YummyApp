import SwiftUI
import MapKit

@MainActor
final class DeliveryTrackingViewModel: ObservableObject {

    // MARK: - Output

    @Published var cameraPosition: MapCameraPosition = .automatic
    @Published var restaurant: CLLocationCoordinate2D?
    @Published var destination: CLLocationCoordinate2D?
    @Published var courier: CLLocationCoordinate2D?
    @Published var routeCoordinates: [CLLocationCoordinate2D] = []
    @Published var progress: Double = 0
    @Published private(set) var isDelivered = false
    /// Пока маршрут не построен — не показываем оценку времени
    @Published private(set) var isCalculating = true

    let courierName = String(localized: "Alex")

    /// Надпись на шторке.
    var etaText: String {
        if isCalculating { return String(localized: "Calculating delivery time…") }
        if isDelivered { return String(localized: "Your order has been delivered 🎉") }
        let minutes = max(1, Int(ceil(Double(totalMinutes) * (1 - progress))))
        return String(localized: "Arriving in \(minutes) min")
    }

    // MARK: - Private

    private let order: TrackedOrder
    /// Адрес доставки, выставленный пользователем в Home. Пусто — берём геолокацию.
    private let deliveryAddress: String
    private let locationService = LocationService()
    private let mapService = DeliveryMapService()

    /// Дефолтная точка, если геолокация и геокодинг недоступны (Сан-Франциско).
    private let defaultCoordinate = CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194)
    private let simulationDuration: TimeInterval = 25

    private var totalMinutes = 20
    private var segmentDistances: [CLLocationDistance] = []
    private var totalDistance: CLLocationDistance = 0

    init(order: TrackedOrder, deliveryAddress: String = "") {
        self.order = order
        self.deliveryAddress = deliveryAddress
    }

    // MARK: - Flow

    func start() async {
        let deliveryPoint = await resolveDeliveryPoint()
        destination = deliveryPoint

        let (restaurantPoint, route) = await resolveRestaurantAndRoute(to: deliveryPoint)
        restaurant = restaurantPoint

        if let route {
            routeCoordinates = route.polyline.coordinates
            totalMinutes = max(1, Int(ceil(route.expectedTravelTime / 60)))
        } else {
            routeCoordinates = [restaurantPoint, deliveryPoint]
            totalMinutes = 20
        }

        precomputeDistances()
        courier = routeCoordinates.first
        cameraPosition = .region(region(fitting: routeCoordinates))
        isCalculating = false

        await animateCourier()
    }

    /// Берём ближайший ресторан, до которого реально строится автомаршрут — иначе
    /// курьер «летел» бы по прямой через воду. Если ни один не маршрутизуется,
    /// подставляем точку рядом с адресом.
    private func resolveRestaurantAndRoute(
        to deliveryPoint: CLLocationCoordinate2D
    ) async -> (CLLocationCoordinate2D, MKRoute?) {
        let candidates = await mapService.nearestRestaurants(around: deliveryPoint, limit: 5)
        for candidate in candidates {
            if let route = await mapService.route(from: candidate, to: deliveryPoint) {
                return (candidate, route)
            }
        }
        // Фолбэк: ближайший без маршрута или синтетическая точка в ~900 м.
        let fallback = candidates.first ?? offset(deliveryPoint, byMeters: 900)
        return (fallback, await mapService.route(from: fallback, to: deliveryPoint))
    }

    private func resolveDeliveryPoint() async -> CLLocationCoordinate2D {
        let address = deliveryAddress.trimmingCharacters(in: .whitespacesAndNewlines)
        if !address.isEmpty, let geocoded = await mapService.geocode(address) {
            return geocoded
        }
        if let live = await locationService.currentLocation() { return live }
        return defaultCoordinate
    }

    private func animateCourier() async {
        // ~30 кадров/с
        let frameInterval: UInt64 = 33_000_000
        let startDate = Date()
        while true {
            let elapsed = Date().timeIntervalSince(startDate)
            let fraction = min(elapsed / simulationDuration, 1)
            progress = fraction
            if let point = coordinate(at: fraction) {
                courier = point
            }
            if fraction >= 1 {
                isDelivered = true
                break
            }
            try? await Task.sleep(nanoseconds: frameInterval)
        }
    }

    // MARK: - Geometry helpers

    private func precomputeDistances() {
        segmentDistances = []
        totalDistance = 0
        guard routeCoordinates.count > 1 else { return }
        for i in 0..<(routeCoordinates.count - 1) {
            let a = CLLocation(latitude: routeCoordinates[i].latitude, longitude: routeCoordinates[i].longitude)
            let b = CLLocation(latitude: routeCoordinates[i + 1].latitude, longitude: routeCoordinates[i + 1].longitude)
            let d = a.distance(from: b)
            segmentDistances.append(d)
            totalDistance += d
        }
    }

    /// Координата на маршруте по доле пути [0...1] (интерполяция по длинам сегментов).
    private func coordinate(at fraction: Double) -> CLLocationCoordinate2D? {
        guard routeCoordinates.count > 1, totalDistance > 0 else { return routeCoordinates.first }
        let target = totalDistance * min(max(fraction, 0), 1)
        var accumulated: CLLocationDistance = 0
        for i in 0..<segmentDistances.count {
            let segment = segmentDistances[i]
            if accumulated + segment >= target {
                let t = segment == 0 ? 0 : (target - accumulated) / segment
                return interpolate(routeCoordinates[i], routeCoordinates[i + 1], t)
            }
            accumulated += segment
        }
        return routeCoordinates.last
    }

    private func interpolate(_ a: CLLocationCoordinate2D, _ b: CLLocationCoordinate2D, _ t: Double) -> CLLocationCoordinate2D {
        CLLocationCoordinate2D(
            latitude: a.latitude + (b.latitude - a.latitude) * t,
            longitude: a.longitude + (b.longitude - a.longitude) * t
        )
    }

    private func offset(_ coordinate: CLLocationCoordinate2D, byMeters meters: Double) -> CLLocationCoordinate2D {
        let deltaLat = meters / 111_000
        return CLLocationCoordinate2D(latitude: coordinate.latitude + deltaLat, longitude: coordinate.longitude)
    }

    private func region(fitting coords: [CLLocationCoordinate2D]) -> MKCoordinateRegion {
        guard let first = coords.first else {
            return MKCoordinateRegion(center: defaultCoordinate,
                                      span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05))
        }
        var minLat = first.latitude, maxLat = first.latitude
        var minLon = first.longitude, maxLon = first.longitude
        for c in coords {
            minLat = min(minLat, c.latitude); maxLat = max(maxLat, c.latitude)
            minLon = min(minLon, c.longitude); maxLon = max(maxLon, c.longitude)
        }
        let center = CLLocationCoordinate2D(latitude: (minLat + maxLat) / 2, longitude: (minLon + maxLon) / 2)
        let span = MKCoordinateSpan(
            latitudeDelta: (maxLat - minLat) * 1.6 + 0.006,
            longitudeDelta: (maxLon - minLon) * 1.6 + 0.006
        )
        return MKCoordinateRegion(center: center, span: span)
    }
}

private extension MKPolyline {
    var coordinates: [CLLocationCoordinate2D] {
        var coords = [CLLocationCoordinate2D](repeating: kCLLocationCoordinate2DInvalid, count: pointCount)
        getCoordinates(&coords, range: NSRange(location: 0, length: pointCount))
        return coords
    }
}
