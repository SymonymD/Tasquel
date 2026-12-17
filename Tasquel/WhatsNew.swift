import SwiftUI

/// What's New: the features a version brings, shown in a sheet from the header's "What's New"
/// button (for someone who updated, `ChecklistStore.showsWhatsNewButton`) and from Settings
/// (the user asked, 2026-11-14). Write each in plain words: what it is and where to find it.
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
             detail: "Type “run 5 miles a week” or “study every weeknight at 9pm” and the button in the middle of the bar over the keyboard shows what it will be. Return adds it that way. Tap that button to change the type, the mode, the day or the time first.",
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

/// The What's New sheet. From the header's button it adds a note that Settings has it too
/// (`lastFromButton`: the button won't show again).
struct WhatsNewSheet: View {
    let store: ChecklistStore
    /// Opened from the header's button, and how: nil from Settings.
    var fromButton: FromButton? = nil
    @Environment(\.dismiss) private var dismiss

    enum FromButton: Identifiable {
        case again, lastTime
        var id: Self { self }
    }

    private var theme: AppearanceMode { store.appearanceMode }
    private var rc: RetroColor { store.retroColor }
    private var retro: Bool { Theme.isRetro(theme) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: retro ? .leading : .center, spacing: 6) {
                    Text(retro ? "> WHAT'S_NEW_" : "What's New")
                        .font(retro ? .system(.title2, design: .monospaced).bold() : .largeTitle.bold())
                        .foregroundStyle(Theme.textPrimary(theme, rc: rc))
                        .accessibilityAddTraits(.isHeader)
                    Text(retro ? "// TASQUEL \(WhatsNew.version)" : "in Tasquel \(WhatsNew.version)")
                        .font(retro ? .system(.subheadline, design: .monospaced) : .title3)
                        .foregroundStyle(Theme.textSecondary(theme, rc: rc))
                }
                .frame(maxWidth: .infinity, alignment: retro ? .leading : .center)
                .padding(.top, 36)
                VStack(alignment: .leading, spacing: 22) {
                    ForEach(WhatsNew.items) { item in row(item) }
                }
            }
            .padding(.horizontal, 28)
            .padding(.bottom, 24)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { footer }
        .background((Theme.hasOwnBackground(theme) ? Theme.background(theme) : Color(.systemBackground)).ignoresSafeArea())
        // A sheet doesn't inherit the app's appearance setting.
        .preferredColorScheme(store.colorScheme)
    }

    private func row(_ item: WhatsNew.Item) -> some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: item.symbol)
                .font(.title2)
                .foregroundStyle(retro || Theme.isSeasonal(theme) ? Theme.accent(theme, rc: rc) : item.color)
                .frame(width: 36)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(item.title)
                    .font(retro ? .system(.subheadline, design: .monospaced).bold() : .headline)
                    .foregroundStyle(Theme.textPrimary(theme, rc: rc))
                Text(item.detail)
                    .font(retro ? .system(.caption, design: .monospaced) : .subheadline)
                    .foregroundStyle(Theme.textSecondary(theme, rc: rc))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var footer: some View {
        VStack(spacing: 12) {
            if let fromButton {
                Text(fromButton == .lastTime
                     ? "That's the last time the What's New button shows. You can always find this in Settings ▸ Help ▸ What's New."
                     : "You can also find this anytime in Settings ▸ Help ▸ What's New.")
                    .font(retro ? .system(.caption, design: .monospaced) : .footnote)
                    .foregroundStyle(Theme.textSecondary(theme, rc: rc))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if retro {
                Button { dismiss() } label: {
                    Text("[CONTINUE]")
                        .font(.system(.headline, design: .monospaced))
                        .foregroundStyle(Theme.accent(theme, rc: rc))
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .overlay(RoundedRectangle(cornerRadius: 2).stroke(Theme.accent(theme, rc: rc), lineWidth: 1))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Continue")
            } else {
                Button { dismiss() } label: {
                    Text("Continue").font(.headline).frame(maxWidth: .infinity, minHeight: 34)
                        .foregroundStyle(Theme.onAccent(theme))  // dark on Seasonal's light accent at night
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.accent(theme, rc: rc))
                .controlSize(.large)
            }
        }
        .padding(.horizontal, 28)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .background((Theme.hasOwnBackground(theme) ? Theme.background(theme) : Color(.systemBackground)).ignoresSafeArea())
    }
}
