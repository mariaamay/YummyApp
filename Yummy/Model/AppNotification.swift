import Foundation

/// Одно уведомление для in-app экрана «Notifications».
struct AppNotification: Codable, Identifiable, Hashable {
    let id: UUID
    let title: String
    let body: String
    let icon: String        // SF Symbol
    let date: Date
    var isRead: Bool

    init(id: UUID = UUID(), title: String, body: String, icon: String, date: Date = Date(), isRead: Bool = false) {
        self.id = id
        self.title = title
        self.body = body
        self.icon = icon
        self.date = date
        self.isRead = isRead
    }
}
