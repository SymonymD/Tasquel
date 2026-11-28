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
    static let version = "1.2"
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
        Item(symbol: "link", title: "Links in Tasks",
             detail: "Paste a link into Add Task, or a list's Add Item, and a button after its name opens it, in its own app where there is one. With no words, a song, video or page names the task itself. Paste several links at once for a list of them.",
             color: .purple),
        Item(symbol: "target", title: "Goals by the Week or the Day",
             detail: "A goal can be a total for the week, made up on any day, or a daily one shown as seven dots: tap an earlier day's dot to log for it. Pick its days, set a limit with Stay Under, or tap the small + to type an exact amount.",
             color: .pink),
        Item(symbol: "list.bullet.below.rectangle", title: "The Week at a Glance",
             detail: "Tap the days under the week's title for what's dated this week, goals not met yet, one-time and carry-over tasks, and what's coming up later. Check them off there, or tap one to go straight to it.",
             color: .blue),
        Item(symbol: "clock.arrow.circlepath", title: "Last Week",
             detail: "When a new week starts, see what got done, what carried over, how far your goals got and what was left behind, and bring anything back. Tap the days under the week's title to find it again.",
             color: .orange),
        Item(symbol: "repeat", title: "Every 2 Weeks, Month or Year",
             detail: "Repeat a task every other week from its day, or every month or year from its date, like rent or a birthday. Each time it comes back by itself, unchecked, and later weeks show it coming. A bill left unpaid stays until you check it off.",
             color: .green),
        Item(symbol: "arrow.forward.circle", title: "New Tasks Stay Until Done",
             detail: "New tasks carry over until they're checked off, unless you pick another mode. A task with a date stays until then, and if it runs out, Last Week tells you.",
             color: .teal),
        Item(symbol: "trash", title: "Swipe to Delete",
             detail: "Swipe a task or list item left to show its trash button, then tap it. A swipe never deletes on its own, and Undo brings it back.",
             color: .red),
        Item(symbol: "sparkles", title: "Smarter Smart Add",
             detail: "It reads more of how you write: “next Thursday”, “in two weeks”, “by Friday”, “every other Tuesday”, “3 hrs”, “150 g”, “no more than 4 hours”, and bills like “pay electric bill dec 29th”. Return runs it when you type a day or a date, a date it finds waits on the task until you set it, and a goal it makes opens its settings for you to check.",
             color: .indigo),
        Item(symbol: "bolt.fill", title: "Quicker Weeks",
             detail: "Swiping between weeks is smoother, and the week you land on is ready for taps sooner.",
             color: .yellow),
        Item(symbol: "ellipsis.circle", title: "And More",
             detail: "Checked items move to the end of a list (a switch in Settings), you can pin as many cards as you like, and the week's day pills are bigger. Fixes throughout.",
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
