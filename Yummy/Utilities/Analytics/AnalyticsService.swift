import Foundation

protocol AnalyticsService {
    func log(_ event: AnalyticsEvent)
}
