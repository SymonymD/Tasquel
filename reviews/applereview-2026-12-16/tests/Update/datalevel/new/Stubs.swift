import SwiftUI
enum AppInfo {
    static let privacyPolicyURL = URL(string: "https://jbfentner.com/tasquel/privacy")!
    static let supportURL = URL(string: "https://jbfentner.com/tasquel/support")!
    /// Tasquel on the App Store (id confirmed by the user, 2026-12-01): Share Tasquel's link,
    /// and Rate Tasquel's, which opens straight to writing a review (1.3 step 8).
    static let appStoreURL = URL(string: "https://apps.apple.com/us/app/tasquel/id6822969878")!
    static let writeReviewURL = URL(string: "https://apps.apple.com/app/id6822969878?action=write-review")!

    /// "1.0 (1)" style values from the app's Info.plist.
    static func version(from info: [String: Any]? = Bundle.main.infoDictionary) -> String {
        info?["CFBundleShortVersionString"] as? String ?? "—"
    }

    static func build(from info: [String: Any]? = Bundle.main.infoDictionary) -> String {
        info?["CFBundleVersion"] as? String ?? "—"
    }
}
enum WhatsNew {
    /// The version these items are for. A later version with its own items changes it, and
    /// those who update to it get the button again.
    static let version = "1.3"
    /// Opened this many times from the header's button, the button goes; Settings keeps it.
    static let buttonOpens = 2

    struct Item: Identifiable {
        let symbol: String
        let title: String
        let detail: String
        let color: Color
        var id: String { title }
    }

    static let items: [Item] = [
        Item(symbol: "text.cursor", title: "Add Task Reads as You Type",
             detail: "Type “run 5 miles a week” or “study every weeknight at 9pm” and the button beside Add Task shows what it will be. Return adds it that way. Tap the button to change the type, the mode, the day or the time first.",
             color: .purple),
        Item(symbol: "bell.badge", title: "Reminders at a Time",
             detail: "Give a task a time and an alert: at the time, a few minutes before, a day or a week before, or on a date and time of your own. Check a task off right from its notification, or have it remind you again in an hour or tomorrow. Settings ▸ Reminders sets when reminders before a date come.",
             color: .orange),
        Item(symbol: "magnifyingglass", title: "Search",
             detail: "Tap the magnifying glass at the top right to find a task, or an item in a list, in any week. Tap one to go straight to it.",
             color: .blue),
        Item(symbol: "calendar.badge.exclamationmark", title: "Dates That Wait for You",
             detail: "A Carry Over task with a date stays after it, marked late, until you check it off, or until the next one comes for a date that repeats. A task you send to another week shows where it went, and you stay where you are.",
             color: .red),
        Item(symbol: "repeat", title: "Repeats Your Way",
             detail: "Type “haircut every 6 weeks”, “book club first Saturday of the month” or “car insurance quarterly”, and the date and how often are set. Then pick when it shows up: a week or a month before, or always.",
             color: .cyan),
        Item(symbol: "rectangle.2.swap", title: "Move to Another Card",
             detail: "Swipe a task to the right and tap Move to put it in another card.",
             color: .indigo),
        Item(symbol: "forward.end", title: "Skip a Week or a Date",
             detail: "Swipe a Repeating task to the left and tap Skip: it's gone for this week only. On a date that repeats, Skip moves it on to the next one. Changed your mind? It's under Skipped in the week's drop-down: tap Bring Back.",
             color: .teal),
        Item(symbol: "creditcard", title: "Cancel Links",
             detail: "Type “Cancel Netflix by Friday” and the task gets a button to Netflix's cancel page. It knows nearly 50 common subscriptions; for others, paste the page's link yourself.",
             color: .purple),
        Item(symbol: "checklist.unchecked", title: "Uncheck All",
             detail: "Swipe a list to the right and tap Uncheck All to start it over.",
             color: .green),
        Item(symbol: "app.badge", title: "Choose Your App Icon",
             detail: "Pick one of five in Settings ▸ App Icon, or let it match your theme.",
             color: .pink),
        Item(symbol: "ellipsis.circle", title: "And More",
             detail: "Add Task is at the top of each card, with new tasks first. A date you type is the task's at once. Lists fold when you close their card. Checked items move below the rest at once, the latest first. A long swipe across a task goes on to the next week. Help shows how things work, with pictures. Fixes throughout.",
             color: .mint),
    ]

    /// Whether version `a` is older than `b`, comparing numbers ("1.0.3" < "1.1" < "1.10").
    static func isVersion(_ a: String, olderThan b: String) -> Bool {
        let x = a.split(separator: ".").map { Int($0) ?? 0 }, y = b.split(separator: ".").map { Int($0) ?? 0 }
        for i in 0..<max(x.count, y.count) {
            let l = i < x.count ? x[i] : 0, r = i < y.count ? y[i] : 0
            if l != r { return l < r }
        }
        return false
    }
}
enum Season { case x; static var current: Season { .x }; var symbol: String { "leaf" } }
enum Thanksgiving {
    /// The US and the territories with their own region codes: Puerto Rico, Guam, the US Virgin
    /// Islands, American Samoa, the Northern Mariana Islands.
    static let usRegions: Set<String> = ["US", "PR", "GU", "VI", "AS", "MP"]

    static func day(in year: Int, region: String?) -> DayKey? {
        guard let region, region == "CA" || usRegions.contains(region) else { return nil }
        let (month, weekday, nth) = region == "CA" ? (10, 2, 2) : (11, 5, 4)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let first = calendar.date(from: DateComponents(year: year, month: month, day: 1))!
        let firstWeekday = calendar.component(.weekday, from: first)
        let firstMatch = 1 + (weekday - firstWeekday + 7) % 7
        return DayKey(year: year, month: month, day: firstMatch + 7 * (nth - 1))
    }

    static func isWeek(of today: DayKey, firstWeekday: Int, calendar: Calendar, region: String?) -> Bool {
        let weekStart = { (day: DayKey) in
            DayKey(Week.startOfWeek(containing: day.date(in: calendar), firstWeekday: firstWeekday, calendar: calendar), in: calendar)
        }
        guard let thanksgiving = day(in: today.year, region: region) else { return false }
        return weekStart(today) == weekStart(thanksgiving)
    }
}
enum SwipeRowTouch { case none, closed, open }
enum WeekDayStrip {
    static func ordinal(_ number: Int, locale: Locale = .current) -> String {
        let formatter = NumberFormatter(); formatter.locale = locale; formatter.numberStyle = .ordinal
        return formatter.string(from: number as NSNumber) ?? "\(number)"
    }
}
struct AddRowAccessoryContent {}
enum ExpiryPicker {
    static func summary(picked: DayKey?, wholeWeek: Bool, repeats: DateRepeat?, repeatWeek: Int? = nil, lateSince: DayKey?, calendar: Calendar) -> String { "" }
}
