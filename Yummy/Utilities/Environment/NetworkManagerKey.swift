import SwiftUI

private struct NetworkManagerKey: EnvironmentKey {
    static let defaultValue: NetworkManagerProtocol = NetworkManager(
        service: APIService(urlSession: .shared)
    )
}

extension EnvironmentValues {
    var networkManager: NetworkManagerProtocol {
        get { self[NetworkManagerKey.self] }
        set { self[NetworkManagerKey.self] = newValue }
    }
}
