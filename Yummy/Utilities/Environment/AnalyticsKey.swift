import SwiftUI

private struct AnalyticsKey: EnvironmentKey {
    static let defaultValue: AnalyticsService = FirebaseAnalyticsService()
}

extension EnvironmentValues {
    var analytics: AnalyticsService {
        get { self[AnalyticsKey.self] }
        set { self[AnalyticsKey.self] = newValue }
    }
}
