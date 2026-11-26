import SwiftUI

/// What's New: the features a version brings, shown in a sheet from the header's "What's New?"
/// button (for someone who updated, `ChecklistStore.showsWhatsNewButton`) and from Settings
/// (the user asked, 2026-11-14). Write each in plain words: what it is and where to find it.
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
                    Text(retro ? "> WHAT'S_NEW" : "What's New")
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
