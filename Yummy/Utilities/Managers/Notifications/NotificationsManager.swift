import Foundation
import UserNotifications

/// Стор уведомлений: in-app список (персист в `UserDefaults`) + планирование
/// локальных пушей по одному в день. По образцу `OrderHistoryManager`.
@MainActor
final class NotificationsManager: ObservableObject {

    /// Шаблон ежедневного уведомления.
    private struct Template {
        let title: String
        let body: String
        let icon: String
    }

    private let key = "appNotifications"
    private let maxStored = 30
    private let scheduleDays = 14            // на сколько дней вперёд планируем пуши
    private let notifyHour = 12              // время доставки (локально)
    private let idPrefix = "yummy.daily."
    private let defaults: UserDefaults

    /// Уведомления, свежие сверху.
    @Published private(set) var items: [AppNotification]

    var unreadCount: Int { items.filter { !$0.isRead }.count }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.items = Self.load(from: defaults, key: key)
    }

    // MARK: - Lifecycle

    /// Полная инициализация: seed → дневной in-app айтем → разрешение + планирование пушей.
    func bootstrap() {
        seedIfNeeded()
        refreshDailyInApp()
        requestAuthorizationAndSchedule()
    }

    /// Добавляет ровно один «дневной» айтем, если за сегодня его ещё не было.
    /// Зовётся на запуске и при возврате приложения в активное состояние.
    func refreshDailyInApp() {
        let calendar = Calendar.current
        if let last = items.first?.date, calendar.isDateInToday(last) { return }

        let template = Self.templates[Self.dayIndex() % Self.templates.count]
        prepend(AppNotification(title: template.title, body: template.body, icon: template.icon))
    }

    // MARK: - Mutations

    func markAllRead() {
        guard unreadCount > 0 else { return }
        items = items.map { var n = $0; n.isRead = true; return n }
        persist()
    }

    func clearAll() {
        items = []
        persist()
    }

    private func seedIfNeeded() {
        guard items.isEmpty else { return }
        prepend(AppNotification(
            title: String(localized: "Welcome to Yummy! 🎉"),
            body: String(localized: "Tap the bell anytime to see your latest offers and updates."),
            icon: "party.popper.fill"
        ))
    }

    private func prepend(_ notification: AppNotification) {
        items.insert(notification, at: 0)
        if items.count > maxStored { items = Array(items.prefix(maxStored)) }
        persist()
    }

    // MARK: - System notifications

    private func requestAuthorizationAndSchedule() {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .badge, .sound]) { [weak self] granted, _ in
            guard granted else { return }
            Task { @MainActor in self?.scheduleDaily() }
        }
    }

    /// Планирует по одному уведомлению в день на ближайшие `scheduleDays` дней,
    /// каждое — с разным текстом из пула. Предыдущие наши pending снимаем.
    private func scheduleDaily() {
        let center = UNUserNotificationCenter.current()
        let ids = (0..<scheduleDays).map { "\(idPrefix)\($0)" }
        center.removePendingNotificationRequests(withIdentifiers: ids)

        let calendar = Calendar.current
        for day in 0..<scheduleDays {
            guard let fireDay = calendar.date(byAdding: .day, value: day, to: Date()) else { continue }
            var components = calendar.dateComponents([.year, .month, .day], from: fireDay)
            components.hour = notifyHour
            components.minute = 0

            // Сегодняшнее время уже прошло — пропускаем, чтобы не дублировать «за сегодня».
            if day == 0, let fireDate = calendar.date(from: components), fireDate <= Date() { continue }

            let template = Self.templates[(Self.dayIndex() + day) % Self.templates.count]
            let content = UNMutableNotificationContent()
            content.title = template.title
            content.body = template.body
            content.sound = .default

            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            let request = UNNotificationRequest(identifier: "\(idPrefix)\(day)", content: content, trigger: trigger)
            center.add(request)
        }
    }

    // MARK: - Content pool

    private static func dayIndex() -> Int {
        Calendar.current.ordinality(of: .day, in: .era, for: Date()) ?? 0
    }

    private static let templates: [Template] = [
        Template(title: String(localized: "Hungry already? 🍔"),
                 body: String(localized: "Your favorites are waiting. Order now and enjoy!"),
                 icon: "fork.knife"),
        Template(title: String(localized: "Today's deal is here 🎉"),
                 body: String(localized: "Fresh discounts just dropped for you. Don't miss out!"),
                 icon: "tag.fill"),
        Template(title: String(localized: "Treat yourself 🍰"),
                 body: String(localized: "Discover today's top-rated dishes near you."),
                 icon: "sparkles"),
        Template(title: String(localized: "Free delivery time 🛵"),
                 body: String(localized: "Order over $25 today and delivery is on us."),
                 icon: "scooter"),
        Template(title: String(localized: "Lunch break? 🥗"),
                 body: String(localized: "Quick and tasty meals are a tap away."),
                 icon: "takeoutbag.and.cup.and.straw.fill"),
        Template(title: String(localized: "We miss you! 💛"),
                 body: String(localized: "Here's something delicious to brighten your day."),
                 icon: "heart.fill"),
        Template(title: String(localized: "Dinner sorted 🍝"),
                 body: String(localized: "Browse tonight's most popular picks."),
                 icon: "flame.fill")
    ]

    // MARK: - Persistence

    private func persist() {
        guard let data = try? JSONEncoder().encode(items) else { return }
        defaults.set(data, forKey: key)
    }

    private static func load(from defaults: UserDefaults, key: String) -> [AppNotification] {
        guard let data = defaults.data(forKey: key),
              let stored = try? JSONDecoder().decode([AppNotification].self, from: data) else {
            return []
        }
        return stored
    }
}
