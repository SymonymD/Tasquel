import UserNotifications

/// Tasquel's local notifications: expiration reminders and time alerts. The only file that
/// imports UserNotifications, so another platform can bring its own. Which are due is worked
/// out by the store (`ChecklistStore.expiryReminders`, `timeAlerts`); this keeps the pending
/// notifications the same as those lists. Nothing leaves the device.
@MainActor
final class TaskNotifications: NSObject, UNUserNotificationCenterDelegate {
    static let shared = TaskNotifications()

    private nonisolated static let expiryPrefix = "expiry."
    private nonisolated static let alertPrefix = "alert."
    /// A time alert for a checkbox or a list: Mark Done and the snoozes; for a goal, the
    /// snoozes only.
    private nonisolated static let markDoneCategory = "time-alert"
    private nonisolated static let snoozeCategory = "time-alert-goal"
    private nonisolated static let markDoneAction = "mark-done"
    private nonisolated static let snoozeHourAction = "snooze-hour"
    private nonisolated static let snoozeTomorrowAction = "snooze-tomorrow"

    /// The lists last asked for, so an unchanged one isn't scheduled again.
    private var wantedReminders: [ExpiryReminder]?
    private var wantedAlerts: [TimeAlert]?
    /// Each update waits for the one before, so two can't mix their removals and adds.
    private var lastUpdate: Task<Void, Never>?
    /// Mark Done on a time alert, with the task's line and the alert's day: set at launch
    /// (TasquelApp), where the store checks the task off.
    var onMarkDone: ((UUID, DayKey) -> Void)?
    /// A tap on a time alert, with the task's line and the alert's day: the screen shows the
    /// task (TasquelApp, `store.alertTapped`).
    var onShow: ((UUID, DayKey) -> Void)?
    /// Remind Me in 1 Hour or Tomorrow, with the task's line and when to come again
    /// (TasquelApp: `store.snoozeAlert`).
    var onSnooze: ((UUID, Date) -> Void)?
    private var center: UNUserNotificationCenter { .current() }

    /// So a notification that comes while Tasquel is open still shows as a banner, and a time
    /// alert's Mark Done reaches the store, even when it launches the app in the background.
    func start() {
        center.delegate = self
        let done = UNNotificationAction(identifier: Self.markDoneAction, title: "Mark Done", options: [],
                                        icon: UNNotificationActionIcon(systemImageName: "checkmark.circle"))
        let hour = UNNotificationAction(identifier: Self.snoozeHourAction, title: "Remind Me in 1 Hour", options: [],
                                        icon: UNNotificationActionIcon(systemImageName: "clock.arrow.circlepath"))
        let tomorrow = UNNotificationAction(identifier: Self.snoozeTomorrowAction, title: "Remind Me Tomorrow", options: [],
                                            icon: UNNotificationActionIcon(systemImageName: "sunrise"))
        center.setNotificationCategories([
            UNNotificationCategory(identifier: Self.markDoneCategory, actions: [done, hour, tomorrow], intentIdentifiers: []),
            UNNotificationCategory(identifier: Self.snoozeCategory, actions: [hour, tomorrow], intentIdentifiers: []),
        ])
    }

    /// Asks for permission the first time a reminder or an alert is set (never at launch), then
    /// schedules what's waiting.
    func requestPermissionIfNeeded() {
        guard !ChecklistStore.launchesWithThrowawayData else { return }
        Task {
            guard await center.notificationSettings().authorizationStatus == .notDetermined else { return }
            _ = try? await center.requestAuthorization(options: [.alert, .sound])
            recheck()
        }
    }

    /// Notifications are turned off for Tasquel in iOS Settings (Settings says so).
    func isDenied() async -> Bool {
        await center.notificationSettings().authorizationStatus == .denied
    }

    /// Schedules what's wanted again, for when permission may have changed in iOS Settings
    /// while Tasquel was away: `update` skips an unchanged list, so turning notifications on
    /// there left tasks already dated without reminders until the next change (the
    /// 2026-11-15 review).
    func recheck() {
        guard !ChecklistStore.launchesWithThrowawayData else { return }
        if let wantedReminders { schedule(Self.expiryPrefix, wantedReminders.map(Self.request(for:))) }
        if let wantedAlerts { schedule(Self.alertPrefix, wantedAlerts.map(Self.request(for:))) }
    }

    /// Makes the pending expiration reminders exactly `reminders`.
    func update(_ reminders: [ExpiryReminder]) {
        guard !ChecklistStore.launchesWithThrowawayData, reminders != wantedReminders else { return }
        wantedReminders = reminders
        schedule(Self.expiryPrefix, reminders.map(Self.request(for:)))
    }

    /// Makes the pending time alerts exactly `alerts`.
    func update(alerts: [TimeAlert]) {
        guard !ChecklistStore.launchesWithThrowawayData, alerts != wantedAlerts else { return }
        wantedAlerts = alerts
        schedule(Self.alertPrefix, alerts.map(Self.request(for:)))
    }

    /// Replaces the pending notifications whose ids start with `prefix` with `requests`.
    private func schedule(_ prefix: String, _ requests: [UNNotificationRequest]) {
        let previous = lastUpdate
        lastUpdate = Task {
            await previous?.value
            let center = self.center
            let pending = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(prefix) }
            center.removePendingNotificationRequests(withIdentifiers: pending)
            let status = await center.notificationSettings().authorizationStatus
            guard status == .authorized || status == .provisional || status == .ephemeral else { return }
            for request in requests {
                try? await center.add(request)
            }
        }
    }

    /// The Gregorian calendar the days are kept in; a trigger without a time zone comes at
    /// that wall-clock time wherever the user is.
    private static var gregorian: Calendar { Calendar(identifier: .gregorian) }

    private static func request(for reminder: ExpiryReminder) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = reminder.title
        content.body = reminder.body
        content.sound = .default
        var components = DateComponents(year: reminder.day.year, month: reminder.day.month, day: reminder.day.day,
                                        hour: reminder.time / 60, minute: reminder.time % 60)
        components.calendar = gregorian
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        return UNNotificationRequest(identifier: expiryPrefix + reminder.id, content: content, trigger: trigger)
    }

    private static func request(for alert: TimeAlert) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = alert.title
        content.body = alert.body
        content.sound = .default
        content.threadIdentifier = "time-alerts"
        content.categoryIdentifier = alert.canMarkDone ? markDoneCategory : snoozeCategory
        content.userInfo = ["line": alert.line.uuidString, "day": alert.day.description,
                            "moment": alert.moment.timeIntervalSince1970]
        var calendar = gregorian
        calendar.timeZone = .current
        var components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: alert.moment)
        components.calendar = gregorian
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        return UNNotificationRequest(identifier: alertPrefix + alert.id, content: content, trigger: trigger)
    }

    /// The completion-handler forms, not `async`: a nonisolated async one finished off the
    /// main thread, and UIKit asserts its handler for a response is called on it, so a tap on
    /// a time alert crashed Tasquel as it opened (the user, on the phone, 2026-12-02).
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                            withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .list, .sound])
    }

    /// Mark Done on a time alert checks the task off (`onMarkDone`), Remind Me in 1 Hour or
    /// Tomorrow snoozes it (`onSnooze`), and a tap on it opens Tasquel at the task (`onShow`).
    /// An expiration reminder's tap just opens Tasquel.
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                            withCompletionHandler completionHandler: @escaping () -> Void) {
        let info = response.notification.request.content.userInfo
        let action = response.actionIdentifier
        let known = [Self.markDoneAction, Self.snoozeHourAction, Self.snoozeTomorrowAction, UNNotificationDefaultActionIdentifier]
        var target: (line: UUID, day: DayKey)?
        if known.contains(action),
           let line = (info["line"] as? String).flatMap(UUID.init(uuidString:)),
           let day = (info["day"] as? String).flatMap(DayKey.init(saved:)) {
            target = (line, day)
        }
        let now = Date()
        let moment = (info["moment"] as? Double).map(Date.init(timeIntervalSince1970:)) ?? now
        let until = Self.snoozeUntil(hour: action == Self.snoozeHourAction, alertMoment: moment, now: now, calendar: .current)
        Self.finishResponse(markingDone: target, markDone: { line, day in
            let notifications = TaskNotifications.shared
            switch action {
            case Self.markDoneAction: notifications.onMarkDone?(line, day)
            case Self.snoozeHourAction, Self.snoozeTomorrowAction: notifications.onSnooze?(line, until)
            default: notifications.onShow?(line, day)
            }
        }, completion: completionHandler)
    }

    /// When a snoozed alert comes again: an hour from `now`, or tomorrow (the day after
    /// today) at the alert's own time.
    nonisolated static func snoozeUntil(hour: Bool, alertMoment: Date, now: Date, calendar: Calendar) -> Date {
        if hour { return calendar.date(byAdding: .hour, value: 1, to: now) ?? now.addingTimeInterval(3600) }
        let time = calendar.dateComponents([.hour, .minute], from: alertMoment)
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) ?? now
        return calendar.date(bySettingHour: time.hour ?? 9, minute: time.minute ?? 0, second: 0, of: tomorrow)
            ?? now.addingTimeInterval(86_400)
    }

    /// On the main thread, whatever thread it's called on: Mark Done (or showing the task)
    /// first, then the response's completion handler, which UIKit requires there.
    nonisolated static func finishResponse(markingDone target: (line: UUID, day: DayKey)?,
                                           markDone: @escaping @MainActor (UUID, DayKey) -> Void,
                                           completion: @escaping () -> Void) {
        DispatchQueue.main.async {
            MainActor.assumeIsolated {
                if let target { markDone(target.line, target.day) }
            }
            completion()
        }
    }
}
