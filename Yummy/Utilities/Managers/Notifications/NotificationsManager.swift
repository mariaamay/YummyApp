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

    /// Стало `true`, когда пользователь тапнул по пушу — открываем экран уведомлений.
    @Published var shouldOpenNotifications = false

    var unreadCount: Int { items.filter { !$0.isRead }.count }

    /// Отдельный NSObject-делегат (без @MainActor-нюансов с @objc-методами).
    private let pushDelegate = PushNotificationDelegate()

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.items = Self.load(from: defaults, key: "appNotifications")
        // Делегат ставим сразу, чтобы ловить доставку и тап по пушу (в т.ч. холодный старт).
        pushDelegate.onForeground = { [weak self] notification in
            Task { @MainActor in self?.record(from: notification) }
        }
        pushDelegate.onTap = { [weak self] notification in
            Task { @MainActor in
                self?.record(from: notification)
                self?.shouldOpenNotifications = true
            }
        }
        UNUserNotificationCenter.current().delegate = pushDelegate
    }

    // MARK: - Lifecycle

    /// Полная инициализация: seed → дневной in-app айтем → разрешение + планирование пушей.
    func bootstrap() {
        seedIfNeeded()
        refreshDailyInApp()
        syncDelivered()
        requestAuthorizationAndSchedule()
    }

    /// Заносит доставленное системой уведомление в in-app список (с дедупом по содержимому за день).
    func record(from notification: UNNotification) {
        let content = notification.request.content
        let title = content.title
        let body = content.body
        guard !title.isEmpty else { return }
        if items.contains(where: {
            $0.title == title && $0.body == body && Calendar.current.isDateInToday($0.date)
        }) { return }
        let icon = (content.userInfo["icon"] as? String) ?? "bell.fill"
        prepend(AppNotification(title: title, body: body, icon: icon, date: notification.date))
    }

    /// Переносит в список уже доставленные уведомления из Центра уведомлений
    /// (например, пришедшие в фоне и не тапнутые).
    func syncDelivered() {
        let center = UNUserNotificationCenter.current()
        center.getDeliveredNotifications { delivered in
            guard !delivered.isEmpty else { return }
            Task { @MainActor [weak self] in
                for notification in delivered { self?.record(from: notification) }
                // Перенесли в список — убираем из Центра, чтобы не дублировать при следующем .active.
                center.removeDeliveredNotifications(withIdentifiers: delivered.map { $0.request.identifier })
            }
        }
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

    /// Удаляет одно уведомление из списка.
    func delete(_ notification: AppNotification) {
        items.removeAll { $0.id == notification.id }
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
            Task { @MainActor in
                self?.scheduleDaily()
            }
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

// MARK: - UNUserNotificationCenterDelegate (отдельный NSObject)

/// Простой NSObject-делегат: показывает баннер в foreground и обрабатывает тап по пушу.
private final class PushNotificationDelegate: NSObject, UNUserNotificationCenterDelegate {

    var onForeground: (UNNotification) -> Void = { _ in }
    var onTap: (UNNotification) -> Void = { _ in }

    /// Доставка во время работы приложения — заносим в список (баннер тоже показываем).
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        onForeground(notification)
        completionHandler([.banner, .list, .sound, .badge])
    }

    /// Тап по пушу → заносим в список и открываем экран уведомлений.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        onTap(response.notification)
        completionHandler()
    }
}
