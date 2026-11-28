import SwiftUI
enum AppInfo {
    static let privacyPolicyURL = URL(string: "https://jbfentner.com/tasquel/privacy")!
    static let supportURL = URL(string: "https://jbfentner.com/tasquel/support")!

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
    static let version = "1.1"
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
        Item(symbol: "calendar", title: "Days for Tasks",
             detail: "Give a task a day of the week in its options, or type “on Friday” in Smart Add. On its day it reads Today, and its card gives a little wiggle when you open the app. A new task for a day that's already gone by this week goes into next week.",
             color: .blue),
        Item(symbol: "clock", title: "Dates and Reminders",
             detail: "Give a task a date: a one-time task goes into that week, and a carry-over one comes along until then. The date shows after its name, and a notification reminds you the day before. Smart Add spots dates you type.",
             color: .green),
        Item(symbol: "pin.fill", title: "Pins",
             detail: "Keep up to two cards first in the grid, and up to two tasks at the top of a card. Pin them in edit mode; a pinned task shows a pin.",
             color: .orange),
        Item(symbol: "circle.dashed", title: "Progress Rings",
             detail: "A card's ring fills as you go, counting each step of a goal and each item of a list.",
             color: .pink),
        Item(symbol: "square.on.square", title: "Duplicates Flagged",
             detail: "Tasks or list items with the same name in one card are marked, so nothing gets done twice.",
             color: .red),
        Item(symbol: "delete.left", title: "Clear to Delete",
             detail: "Clear a task's, sub-task's or list item's name and press Return to delete it. Undo brings it back.",
             color: .purple),
        Item(symbol: "leaf.fill", title: "Seasonal Look",
             detail: "Settings ▸ Appearance ▸ Seasonal changes Tasquel's colors with the season. In every look, the logo dresses up for the holidays, and Retro's text fields now look like DOS.",
             color: .mint),
        Item(symbol: "house.fill", title: "Back to This Week",
             detail: "On another week, tap the green house in the bottom bar. Go to Week now rings the days your tasks are dated or set for.",
             color: .teal),
        Item(symbol: "bolt.fill", title: "Faster",
             detail: "Scrolling, opening cards and checking off tasks are much quicker, even with lots of tasks.",
             color: .yellow),
        Item(symbol: "questionmark.circle", title: "Help in Tabs",
             detail: "Help is now in tabs, starting with answers to common questions, so you can go straight to an answer. Swipe between them.",
             color: .cyan),
        Item(symbol: "sparkles", title: "And More",
             detail: "Add several categories in one go. Escape on a keyboard cancels a rename, and past weeks no longer push the cards down with a banner. Fixes for VoiceOver, iPad and smaller iPhones.",
             color: .indigo),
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
