import CoreLocation

/// Получение геопозиции устройства с запросом `when-in-use` разрешения.
/// Использует `startUpdatingLocation` (надёжнее одноразового `requestLocation`,
/// особенно на симуляторе) и берёт первый валидный фикс, затем останавливается.
/// Создаётся на главном потоке (из @MainActor VM) — колбэки делегата приходят туда же.
final class LocationService: NSObject, CLLocationManagerDelegate {

    private let manager = CLLocationManager()
    private var authContinuation: CheckedContinuation<CLAuthorizationStatus, Never>?
    private var locationContinuation: CheckedContinuation<CLLocationCoordinate2D?, Never>?
    private let timeout: TimeInterval = 6

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    /// Возвращает текущую координату или `nil`, если доступ запрещён/не получен.
    func currentLocation() async -> CLLocationCoordinate2D? {
        var status = manager.authorizationStatus
        if status == .notDetermined {
            status = await requestAuthorization()
        }
        guard status == .authorizedWhenInUse || status == .authorizedAlways else {
            return nil
        }
        return await requestLocation()
    }

    private func requestAuthorization() async -> CLAuthorizationStatus {
        await withCheckedContinuation { continuation in
            authContinuation = continuation
            manager.requestWhenInUseAuthorization()
        }
    }

    private func requestLocation() async -> CLLocationCoordinate2D? {
        await withCheckedContinuation { continuation in
            locationContinuation = continuation
            manager.startUpdatingLocation()
            // Подстраховка: если фикс не пришёл за timeout — завершаем nil.
            DispatchQueue.main.asyncAfter(deadline: .now() + timeout) { [weak self] in
                self?.finishLocation(with: nil)
            }
        }
    }

    private func finishLocation(with coordinate: CLLocationCoordinate2D?) {
        guard let continuation = locationContinuation else { return }
        locationContinuation = nil
        manager.stopUpdatingLocation()
        continuation.resume(returning: coordinate)
    }

    // MARK: - CLLocationManagerDelegate

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        guard status != .notDetermined, let continuation = authContinuation else { return }
        authContinuation = nil
        continuation.resume(returning: status)
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let coordinate = locations.last?.coordinate else { return }
        finishLocation(with: coordinate)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // kCLErrorLocationUnknown — временная ошибка, обновления продолжаются: ждём дальше.
        if let clError = error as? CLError, clError.code == .locationUnknown { return }
        finishLocation(with: nil)
    }
}
