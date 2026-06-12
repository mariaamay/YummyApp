import FirebaseAnalytics

/// Реализация аналитики поверх Firebase Analytics.
struct FirebaseAnalyticsService: AnalyticsService {
    func log(_ event: AnalyticsEvent) {
        Analytics.logEvent(event.name, parameters: event.parameters)
    }
}
