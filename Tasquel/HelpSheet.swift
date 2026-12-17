import SwiftUI

// MARK: - Help Sheet

struct HelpSheet: View {
    var store: ChecklistStore? = nil
    /// An entry's title to open at (Settings ▸ Reminders' ?): its tab, scrolled to it.
    var opening: String? = nil

    init(store: ChecklistStore? = nil, opening: String? = nil) {
        self.store = store
        self.opening = opening
        _tab = State(initialValue: opening.flatMap { entry in
            Self.sections.firstIndex { $0.items.contains { $0.title == entry } }
        } ?? 0)
    }
    @Environment(\.dismiss) private var dismiss

    private var theme: AppearanceMode { store?.appearanceMode ?? .system }
    private var rc: RetroColor { store?.retroColor ?? .green }
    private var retro: Bool { Theme.isRetro(theme) }

    /// The guide in tabs, so an answer is a tap away rather than a long scroll (the user
    /// asked, 2026-11-14): a short tab name, the section's title, and its entries.
    static let sections: [(tab: String, title: String, items: [(symbol: String, title: String, detail: String)])] = [
        // The questions six new users came with (2026-11-14), answered first.
        ("Q&A", "Questions", [
            ("lightbulb", "Is there a Someday list?", "Make a card for it, like Ideas or Someday, and add each idea as Carry Over: it comes along every week until you check it off or delete it."),
            ("calendar.badge.plus", "How do I plan next week?", "Tap the › arrow at the bottom, or swipe, to go to next week and add tasks there. Or give a new task a day that has already gone by this week and pick One-Time: it goes into next week, on that day."),
            ("arrow.uturn.forward", "Will an unfinished task disappear?", "New tasks carry over: an unfinished one comes along each week until it's done, and past its date stays, late, until you check it off. A One-Time task stays behind in its week; Last Week then lists it, with Bring. For a task every week, make it Repeating: tap the icons at the end of the task."),
            ("calendar", "Is a date a deadline?", "A date is a task's last day, shown after its name. For a Carry Over task it's a deadline: the task carries over until then, and past it stays, \"late\" in orange, until it's done (a date that repeats, until its next one comes). A One-Time task goes into its date's week; if it isn't done, Last Week lists it. A reminder comes before it, as set in Settings ▸ Reminders (the day before at 9 AM unless you change it)."),
            ("arrow.uturn.forward", "Can I bring back a task from a past week?", "Yes: in that week, tap the task's type and mode and pick Carry Over or Repeating. It comes into this week's card of the same name (the card comes back too if it's gone). Carry Over brings what's unchecked; Repeating brings it back unchecked, a list with its checks. If it's already in this week, Tasquel takes you to it."),
            ("checkmark.circle", "Where do finished tasks go?", "They stay checked in their week. Tap the ‹ arrow to look back at past weeks, which are view only (tap a circle there and it says so), except that a task there can be brought into this week with its mode button."),
            ("character.cursor.ibeam", "How do I rename a card?", "Open the card and tap its edit button, the pencil, then edit its name or tap its icon."),
            ("sparkles", "Can I type a task in my own words?", "Yes. As you type, Tasquel reads the words: when they say more than a name (\"Swim 3 times a week\", \"Groceries: eggs, milk\"), a box under the field shows what Return will add; a day or a time alone (\"Dentist thu\") gets the box too, and a list's name (\"Dog list\") is a list. To add the words exactly as typed, pick Checkbox in the options. With Apple Intelligence on, ✨ Smart Add, right of the middle button on the keyboard's bar, reads them more fully, whatever you typed. Pasting several lines adds a task for each."),
            ("repeat", "Can a task repeat every month?", "Yes: give it a date, then under Repeat in the date's calendar pick Every Month (or Every Year). Once the date goes by, it comes back, unchecked, for the next. An Every Month date gone by unchecked, like a bill, carries over, late, until it's done. Smart Add reads \"Rent on the 1st of every month\". Repeating means every week."),
            ("list.bullet.rectangle", "What's due this week?", "Tap the days under the week's name: the week drops down. Dates lists what's dated this week and still to do; Goals, One-Time and Carry Over show what's left in each; Skipped, what you skipped this week, with Bring Back. Check a task off there, or tap it to see it in its card. Tap outside to close it."),
            ("person.2", "Can I share a list, or see it on my iPad?", "Your tasks stay on this device: Tasquel doesn't share or sync them. If you'd use that, say so in Settings ▸ Feature Ideas."),
            ("magnifyingglass", "How do I find a task?", "Search: tap the magnifying glass at the top right, or the one in the week's drop-down, and type part of a task's name or a list item. Each task shows once, with its card and week: tap one to go to it. ✕ brings the groups back."),
            ("star", "How can I rate or share Tasquel?", "In Settings ▸ Support, Rate Tasquel opens its App Store page to write a review, and Share Tasquel sends its link to someone."),
        ]),
        ("Weeks", "Weekly Checklist", [
            ("calendar", "Navigate Weeks", "Swipe the cards sideways, or use the arrows; to jump to a week, tap the calendar button between them, then Weeks. The Tasquel logo at the top left, or the green house by the arrows, brings you back to this week. Past weeks are view only, but a task there can come into this week with its type and mode."),
            ("calendar.circle", "Circles in the Calendar", "In the calendar's Weeks, today is green. A purple circle is a day with a task's date, or the next one of a date that repeats. Tap a week to show its cards with dated tasks, each in its own color, like Errands (2); the week's circles take those colors. Tap a card to open it on that week."),
            ("capsule", "Days of the Week", "The pills under the week's name are its days, with their dates: days gone by are blue, and today is green. Tap them to drop the week down: what's dated, goals not met yet, and tasks still to do."),
            ("list.bullet.rectangle", "The Week and Last Week", "On the first open in a new week, Last Week opens by itself; Review Last Week, at the bottom of the week's drop-down, opens it again. By card, it shows what got done, how far each goal got, what carried over (Go shows it, Drop deletes it from this week) and what was left behind (Bring brings it here)."),
            ("calendar.day.timeline.left", "Week Start", "Weeks start on Monday. Choose Sunday in Settings ▸ Week."),
            ("calendar.badge.clock", "Calendar Events", "Turn on Show Calendar Events in Settings and choose which calendars to include. The calendar button between the week arrows turns green: tap it for the week's events, and swipe them to change week. Tap an event to see that day in Calendar. Events stay on your device."),
            ("leaf", "Seasonal Look", "Settings ▸ Appearance ▸ Seasonal dresses Tasquel for spring, summer, fall or winter, and changes with the season (south of the equator, the other way round). Each season has a light and a dark look that follows your phone's setting."),
            ("app.badge", "App Icon", "Settings ▸ App Icon picks the icon on your home screen: Tasquel, Light, Retro, Notepad or Goal, or Match Theme, which follows the look you chose. iOS asks you to confirm each change."),
        ]),
        ("Cards", "Category Cards", [
            ("square.grid.2x2", "Category Cards", "Tap a card to open it; tap its name or the close button to close it. The ring shows how much of the card is done: goals, lists and sub-tasks fill their part as you go. Hold and drag a closed card to move it."),
            ("arrow.down.right.and.arrow.up.left", "Close All Cards", "Pull the cards down from the top, like refreshing a page, and let go to close every open card. (With VoiceOver, the week's title has a Close All Cards action.)"),
            ("arrow.up.arrow.down", "Sort Cards", "In Settings ▸ Categories, Sort Cards can put recently or least recently edited cards first. Sorted cards rearrange only when you open Tasquel, change week or close every card, and can't be dragged. Choose Manual to move them yourself."),
            ("square.grid.2x2", "Edit Mode", "Tap Edit at the bottom right to add categories (Add Category) or delete them. Open cards close while editing and reopen when you tap Done. A category you won't need next week: delete its card when you're done with it."),
            ("pin.circle", "Pin a Card", "Tap Edit, then the pin at a card's bottom left to keep it first, whatever Sort Cards says. Pin as many as you like; a pinned card shows a pin under its name. Tap the pin again to unpin it. Pins carry into the weeks after."),
            ("calendar", "Just This Week", "A card that says Just this week beside Completed doesn't come back next week. New ones can't be made: to stop a card coming back, delete it when you're done with it. Adding a Carry Over or Repeating task to one keeps it coming back."),
            ("character.cursor.ibeam", "Rename a Category", "Open a card and tap its edit button, then edit the name, or tap the icon to change it. The new name applies to this week and later weeks. The icon can also be any emoji: pick Choose Emoji… from the icon menu."),
            ("trash", "Deleting Categories", "Tap Edit, then the red − on a card, and confirm: it's deleted with its tasks from this week on, while past weeks keep their history. Tap Undo in the message to bring it back. It stays in Saved Categories to add again, but its tasks won't return."),
            ("square.stack", "Saved Categories", "Every category you add is saved, and Add Category offers it again. Tap Edit beside Saved Categories there to rename, re-icon or remove them; reorder them in Settings ▸ Saved Categories. A new name or icon also changes the card this week and later."),
        ]),
        ("Tasks", "Tasks", [
            ("plus.circle", "Adding Tasks", "Tap Add Task at the top of an open card and type; new tasks go first, under any pinned ones. Return adds the task and starts the next; Return on an empty line finishes. The button in the middle of the keyboard's bar sets the type, mode, day and time, in the keys' place; tap it again for the keys. Done adds what you typed; with the options up it's Cancel, back to typing."),
            ("sparkles", "Smart Add", "Type a task in your own words: \"Run 3x per week\" becomes a repeating goal of 3, \"Call the bank on Friday\" a task for Friday, \"Study every weeknight at 9pm\" one ticked Monday to Friday, \"Groceries: milk, eggs\" a list. An amount is a goal when it's something you build up (\"Read 90 pages\", \"Run 5 miles\"); things done in one go stay in the name (\"Buy 3 lemons\", \"Bake 2 pies\"). Pick another type in the options if it reads it wrong. When it reads something, the middle button lights up, a card under the field shows what Return will add, and the options open set to it, days and all. With Apple Intelligence on, ✨ Smart Add, right of the middle button, reads the words more fully. A date in the words becomes the task's date; a bill (\"Rent on the 1st\") repeats every month. A note under the new task says what was added, with Undo. It works on your device; nothing is sent."),
            ("hand.draw", "Rename, Reorder and Delete", "Tap a task's name to rename it; clear it and press Return to delete it. Swipe a task or list item left for its trash button (a swipe alone never deletes); on a Repeating task, or one whose date repeats, Skip beside the trash takes it out of this week, or moves its date on to the next. Swipe right for Move, to another card. A swipe past the middle changes the week. To reorder, tap the card's edit button and drag a task by its handle. Undo brings back a delete."),
            ("keyboard.chevron.compact.down", "Closing the Keyboard", "Tap the round keyboard button at the bottom right (Done on the keyboard's bar while adding a task), tap anywhere outside the field, or swipe down on your cards. Anything you've typed is kept: a new task or sub-task is added, and the keyboard button also sets a goal amount you've typed."),
            ("square.on.square", "Duplicates", "A task with the same name as another in its card, or a list item named like another in its list, is marked Duplicate (capitals and extra spaces don't count). When you add one, a note says so, with Undo. Tap the word Duplicate to keep both or delete that one."),
            ("pin", "Pin a Task", "Tap a card's edit button, then the pin on a task to keep it at the top of the card, up to two a card. Tap the pin again to unpin it. A pinned task shows a pin after its name, and stays pinned next week too."),
            ("link", "Links", "Paste a link into Add Task, with words or alone: the words name the task, or Tasquel asks the link's own site for the page's name. A task with a link carries over until you check it off. Its purple button after the name opens it. To change or remove a link, tap the name, or hold the link button."),
            ("creditcard", "Cancel Links", "Type a task about cancelling a subscription or free trial, like “Cancel Netflix trial by Jan 5”, and it comes with a link to the page where you cancel or manage it, for about 50 common services. For another service, tap Add Cancel Link and paste the page's link. The pages are built in: nothing is looked up."),
        ]),
        ("Types", "Task Types", [
            ("slider.horizontal.3", "Type and Mode", "Every task has a type and a mode. Tap the icons at the end of a task to change either (in a card's edit mode the calendar takes their place)."),
            ("checkmark.circle", "Checkbox", "A task to check off. Tap the + at the end of a task to add sub-tasks."),
            ("target", "Goal", "Progress toward a target, like 50 push-ups. Tap + under the bar to count a step, − to take one back, or the small + to type an amount. Its settings (the sliders) set Per Week, a total made up on any day, or Per Day, an amount on the days you pick, shown as dots: tap a past day's dot to count for it. For a limit, set Aim to Stay Under. It checks itself off at the target."),
            ("list.bullet", "List", "A checklist. Tap Add Item, type an item and press Return for the next. It checks itself off when every item is checked; checked items move below the rest (Settings ▸ Categories ▸ Sort Checked Items turns this off). Tap the arrow beside its type button to fold it. To start over, swipe it right and tap Uncheck All."),
            ("plus", "Adding Sub-Tasks", "Tap the + at the end of a checkbox task, type a sub-task and press Return to add another. Press Return on an empty line to finish."),
            ("checkmark.circle", "Completing Sub-Tasks", "Tap a sub-task's circle to check it off. When every sub-task is checked, the task checks itself off, and checking the task checks all its sub-tasks. Unchecking the task right away puts back the checks it had."),
        ]),
        ("Modes", "After This Week", [
            ("1.circle", "One-Time", "This week only, as is a task in a Just this week card. Given a date after this week, a One-Time task goes into its date's week."),
            ("arrow.uturn.forward", "Carry Over", "If it isn't finished by the end of the week, it moves to next week. New tasks start as Carry Over; a mode you pick is for that task only. A list or sub-tasks bring only what's left; a goal keeps its progress."),
            ("repeat", "Repeating", "Comes back every week, unchecked, whether or not you finished it. A repeating goal starts from zero; a repeating list keeps its items, with checked ones still checked."),
        ]),
        ("Dates", "Days and Dates", [
            ("calendar", "A Task's Day", "Tap the icons at the end of a task and pick a day. It shows after the name (\"Fri\", \"Today\"), and says late once gone by unfinished. Weekly, over the days, shows once a day is picked, in any mode: Every Week (making the task Repeating on that day), Every 2 Weeks, or Off for just this day. A new task given a day gone by stays in this week, dated next week's day; pick One-Time and it goes into next week."),
            ("clock", "A Time and an Alert", "In a task's options, tap Time under the days to pick a time, and Reminder beside it for an alert (once the task has a day, a date or a time). Typing works too: \"Call Mom 7pm\". The time shows after the name, with a bell. With no day or date, it's every day by that time: the alert comes daily until it's done, from tomorrow if today's has gone by. Goals have no time or alert; a task for certain days (\"Soccer Tue Thu 4:30pm\") keeps its time. Press and hold the notification to Mark Done or be reminded later. The switch on Reminder's page turns one task's reminders off; Settings ▸ Reminders, all of them."),
            // Settings ▸ Reminders' ? opens here (the user, 2026-12-12: "I'm not seeing anything
            // about reminders in help"; its footer explained both switches).
            ("bell.badge", "Reminders", "In Settings ▸ Reminders, Time Alerts turns on tasks' alerts: a notification at a task's time, or as long before as its alert says. Press and hold one to mark the task done, or have it come back in an hour or tomorrow. Date Reminders tell you before a task's date, or a bill's due day: Remind picks how long before, At the time of day. A task's own alert takes its place. Notifications must be allowed for Tasquel in the Settings app."),
            ("calendar", "Dates", "In a task's options, tap the calendar and pick a day or a whole week; tap the date to change it. A Carry Over task stays until then, then late until done; a One-Time task goes into its date's week. A reminder comes the day before (Settings ▸ Reminders). Repeat brings it back every week, two weeks, month or year. A Repeating task's date repeats weekly on that day from its week; Never makes it the last week."),
            // The switcher study of 2026-12-12: the user's picks (a), Skip on any repeat, and (b),
            // a missed date gives way to its next one.
            ("forward.end", "Skip or Miss a Date", "Swipe a task whose date repeats left and tap Skip: its date moves on to the next one. The week's drop-down lists it under Skipped, with Bring Back. A date shown ahead in a later week has Skip when you tap it. Left undone, a date that repeats is late until its next one comes; then Last Week lists it as missed. A bill stays late until it's paid."),
            ("repeat", "Repeat on a Weekday", "A monthly date can repeat on its weekday, like the 2nd Saturday, rather than on the same day each month. Type it with Smart Add (\"book club 2nd thursday of the month\"), or pick the date, then under Repeat pick Every Month (on the 2nd Saturday), not Every Month (on the 12th). The task's date then says \"every 2nd Sat\"."),
            ("eye.slash", "Hide Until", "A task dated after this week has Hide Until in its type and mode menu. A date that repeats offers 1 Week Before (and 1 Month Before for Every Year): the task comes back that long before each date. A date that doesn't repeat offers Week of …, hiding it until its date's week. Don't Hide, the default, keeps it on the list."),
        ]),
    ]

    @State private var tab = 0
    /// Settings ▸ Reminders' ? opens Help on this entry.
    static let remindersEntry = "Reminders"
    @Namespace private var tabPill
    /// Search (the user, 2026-12-08: "a help helper"): the magnifying glass left of the tabs
    /// turns their row into a field, and every tab's entries holding the words take the pages'
    /// place (`HelpSearch`); ✕ brings the tabs back.
    @State private var isSearching = false
    @State private var searchWords = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if isSearching {
                    WeekPanelSearchField(words: $searchWords, theme: theme, rc: rc, onClose: closeSearch,
                                         placeholder: "Search Help", closeHint: "Shows the tabs again")
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                    searchResults
                } else {
                    HStack(spacing: 0) {
                        searchButton
                        tabBar
                    }
                    // Swipe between tabs too.
                    TabView(selection: $tab) {
                        ForEach(Self.sections.indices, id: \.self) { index in
                            Group {
                                if retro { retroPage(index) } else { standardPage(index) }
                            }
                            .tag(index)
                        }
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                }
            }
            .background((Theme.hasOwnBackground(theme) || retro ? Theme.background(theme) : Color(.systemGroupedBackground)).ignoresSafeArea())
            .sheetTitle("How to Use Tasquel", retro: "Help", theme: theme, rc: rc)
            .toolbar {
                // A plain glass circle rather than the blue confirm button (user's choice).
                SheetDoneItem(theme: theme, rc: rc) { dismiss() }
            }
        }
        // A sheet doesn't inherit the app's appearance setting.
        .preferredColorScheme(store?.colorScheme)
    }

    /// The tabs: a row of pills (scrolling sideways at large text sizes), the picked one
    /// filled; Retro's in brackets.
    private var tabBar: some View {
        ScrollViewReader { scroll in
            ScrollView(.horizontal, showsIndicators: false) {
                // The drop-down's look (the review's B4: separate chips here): a pill on a track,
                // or Retro's outlined words; it still scrolls where seven don't fit.
                HStack(spacing: retro ? 2 : 0) {
                    ForEach(Self.sections.indices, id: \.self) { index in
                        tabButton(index).id(index)
                    }
                }
                .padding(retro ? 0 : 3)
            }
            // The track spans the row, the pills scrolling inside it (the user, 2026-12-12: its
            // background didn't span the screen: it scrolled with the pills and ran off the
            // right edge).
            .background {
                if !retro { Capsule().fill(Theme.textTertiary(theme, rc: rc).opacity(0.2)) }
            }
            .clipShape(retro ? AnyShape(Rectangle()) : AnyShape(Capsule()))
            .padding(.leading, 2)
            .padding(.trailing, 16)
            .padding(.vertical, 8)
            .onChange(of: tab) { _, index in
                withAnimation(.snappy(duration: 0.25)) { scroll.scrollTo(index, anchor: .center) }
            }
            // Opened at an entry in a later tab: that tab in view.
            .onAppear { if tab > 0 { scroll.scrollTo(tab, anchor: .center) } }
        }
    }

    /// The magnifying glass, left of the tabs (the user's place for it, 2026-12-08).
    private var searchButton: some View {
        Button {
            withAnimation(.snappy(duration: 0.25)) { isSearching = true }
        } label: {
            Image(systemName: "magnifyingglass")
                .font(.body.weight(.semibold))
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .foregroundStyle(Theme.textSecondary(theme, rc: rc))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.leading, 8)
        .accessibilityLabel("Search Help")
        .accessibilityHint("Finds an entry in any tab")
        .accessibilityIdentifier("Help Search")
    }

    private func closeSearch() {
        withAnimation(.snappy(duration: 0.25)) {
            isSearching = false
            searchWords = ""
        }
    }

    /// What the words find, every tab's, under a line saying how many; a hint before a word
    /// is typed.
    @ViewBuilder private var searchResults: some View {
        let typed = searchWords.trimmingCharacters(in: .whitespacesAndNewlines)
        let found = HelpSearch.entries(matching: typed)
        let caption = typed.isEmpty ? "Type a word to look through every tab, like “repeat”, “delete” or “alert”."
            : found.isEmpty ? "Nothing in Help mentions “\(typed)”. Try another word."
            : found.count == 1 ? "1 entry" : "\(found.count) entries"
        if retro {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(caption)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(Theme.textTertiary(theme, rc: rc))
                        .accessibilityIdentifier("Help Search caption")
                    ForEach(found) { entry in
                        VStack(alignment: .leading, spacing: 4) {
                            Text("[\(entry.tab.uppercased())]")
                                .font(.system(.caption2, design: .monospaced).bold())
                                .foregroundStyle(Theme.textTertiary(theme, rc: rc))
                                .accessibilityLabel(entry.tab)
                            Text(retroMarked("> " + entry.title))
                                .font(.system(.subheadline, design: .monospaced).bold())
                                .foregroundStyle(Theme.accent(theme, rc: rc))
                                .accessibilityLabel(entry.title)
                            Text(retroMarked(entry.detail))
                                .font(.system(.caption, design: .monospaced))
                                .foregroundStyle(Theme.textSecondary(theme, rc: rc))
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 2)
                                .fill(Theme.cardFill(theme))
                                .overlay(RoundedRectangle(cornerRadius: 2).stroke(Theme.cardBorder(theme, rc: rc), lineWidth: 1))
                        )
                    }
                }
                .padding(16)
            }
            .scrollDismissesKeyboard(.immediately)
        } else {
            List {
                Section {
                    ForEach(found) { entry in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(entry.tab)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            HelpRow(symbol: entry.symbol, title: entry.title, detail: entry.detail, words: typed, detailColor: detailColor)
                        }
                    }
                } header: {
                    Text(caption)
                        .textCase(nil)
                        .accessibilityIdentifier("Help Search caption")
                }
                .listRowBackground(darkHelpBg)
            }
            .scrollContentBackground(Theme.hasOwnBackground(theme) ? .hidden : .automatic)
            .scrollDismissesKeyboard(.immediately)
            .tint(Theme.isSeasonal(theme) ? Theme.accent(theme, rc: rc) : nil)
        }
    }

    /// Retro's text with the words found in its bright color.
    private func retroMarked(_ text: String) -> AttributedString {
        HelpSearch.marked(text, words: searchWords) { found in
            found.swiftUI.foregroundColor = Theme.accent(theme, rc: rc)
            found.inlinePresentationIntent = .stronglyEmphasized
        }
    }

    private func tabButton(_ index: Int) -> some View {
        let picked = index == tab
        let name = Self.sections[index].tab
        return Button {
            withAnimation(.snappy(duration: 0.25)) { tab = index }
        } label: {
            Group {
                if retro {
                    Text(name.uppercased())
                        .font(.system(.subheadline, design: .monospaced).bold())
                        .foregroundStyle(picked ? Theme.accent(theme, rc: rc) : Theme.textSecondary(theme, rc: rc))
                        .padding(.horizontal, 8)
                        .frame(minHeight: 38)
                        .overlay {
                            if picked { RoundedRectangle(cornerRadius: 2).stroke(Theme.accent(theme, rc: rc), lineWidth: 1.5) }
                        }
                } else {
                    Text(name)
                        .font(.subheadline.weight(picked ? .semibold : .medium))
                        .foregroundStyle(Theme.textPrimary(theme, rc: rc))
                        .padding(.horizontal, 14)
                        .frame(minHeight: 38)
                        .background {
                            if picked {
                                Capsule()
                                    .fill(Theme.cardFill(theme))
                                    .shadow(color: .black.opacity(0.12), radius: 2, y: 1)
                                    .matchedGeometryEffect(id: "pill", in: tabPill)
                            }
                        }
                }
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        // Named as shown ("Cards"), so Voice Control's "tap Cards" finds it; the section's
        // full title is the hint. Named "Category Cards", the pill's own word didn't work.
        .accessibilityLabel(name)
        .accessibilityHint(Self.sections[index].title)
        .accessibilityAddTraits(picked ? .isSelected : [])
    }

    private var darkHelpBg: Color? { Theme.hasOwnBackground(theme) && !Theme.isRetro(theme) ? Theme.cardFill(theme) : nil }

    private func standardPage(_ index: Int) -> some View {
        let section = Self.sections[index]
        return ScrollViewReader { proxy in
        List {
            Section {
                graphic(index)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 0, trailing: 0))
            }
            Section(section.title) {
                ForEach(section.items, id: \.title) { item in
                    HelpRow(symbol: item.symbol, title: item.title, detail: item.detail, detailColor: detailColor)
                        .id(item.title)
                }
            }
            .listRowBackground(darkHelpBg)
        }
        .scrollContentBackground(Theme.hasOwnBackground(theme) ? .hidden : .automatic)
        .contentMargins(.top, 0, for: .scrollContent)
        .onAppear { scrollToOpening(in: section, proxy: proxy) }
        }
        // The season's color for the icons, not system blue (the 2026-11-15 review).
        .tint(Theme.isSeasonal(theme) ? Theme.accent(theme, rc: rc) : nil)
    }

    private func retroPage(_ index: Int) -> some View {
        let section = Self.sections[index]
        return ScrollViewReader { proxy in
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                graphic(index)
                Text("[\(section.title.uppercased())]")
                    .font(.system(.caption, design: .monospaced).bold())
                    .foregroundStyle(Theme.textTertiary(theme, rc: rc))
                    .accessibilityLabel(section.title)
                    .accessibilityAddTraits(.isHeader)
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(section.items, id: \.title) { item in
                        VStack(alignment: .leading, spacing: 4) {
                            Text("> \(item.title)")
                                .accessibilityLabel(item.title)
                                .font(.system(.subheadline, design: .monospaced).bold())
                                .foregroundStyle(Theme.accent(theme, rc: rc))
                            Text(item.detail)
                                .font(.system(.caption, design: .monospaced))
                                .foregroundStyle(Theme.textSecondary(theme, rc: rc))
                        }
                        .id(item.title)
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Theme.cardFill(theme))
                        .overlay(RoundedRectangle(cornerRadius: 2).stroke(Theme.cardBorder(theme, rc: rc), lineWidth: 1))
                )
            }
            .padding(16)
        }
        .onAppear { scrollToOpening(in: section, proxy: proxy) }
        }
    }

    /// The entry Help was opened at, scrolled to the top once its page is there.
    private func scrollToOpening(in section: (tab: String, title: String, items: [(symbol: String, title: String, detail: String)]),
                                 proxy: ScrollViewProxy) {
        guard let opening, section.items.contains(where: { $0.title == opening }) else { return }
        DispatchQueue.main.async { proxy.scrollTo(opening, anchor: .top) }
    }

    /// An entry's words: in the System and Light looks the theme's darker gray in light mode
    /// (`Theme.textSecondary`; the user, 2026-12-12: "Text on light needs more contrast"), else
    /// the system's.
    private var detailColor: Color? {
        theme == .system || theme == .light ? Theme.textSecondary(theme, rc: rc) : nil
    }

    /// The graphic at the top of each tab.
    enum Graphic: Hashable { case carryOver, weekPaging, cards, smartAdd, tidyUp, types, modes, dates }

    /// The graphic at the top of each tab (the user, 2026-12-06: Help "is currently a lot of
    /// reading"): the tour's animations where one fits, and one of its own for Dates. Smart
    /// Add's only where it runs, as in the tour.
    static func graphic(forTab tab: String, smartAdd: Bool) -> Graphic? {
        switch tab {
        case "Q&A": .carryOver
        case "Weeks": .weekPaging
        case "Cards": .cards
        case "Tasks": smartAdd ? .smartAdd : .tidyUp
        case "Types": .types
        case "Modes": .modes
        case "Dates": .dates
        default: nil
        }
    }

    /// The tab's graphic in the tour's look for this appearance, its cards on the list's row
    /// fill where the look has no background of its own (the tour's, on Help's grouped gray,
    /// didn't show).
    private func graphic(_ index: Int) -> some View {
        var look = TourLook.of(theme, rc: rc)
        if !Theme.hasOwnBackground(theme) { look.card = Color(.secondarySystemGroupedBackground) }
        return Group {
            if let graphic = Self.graphic(forTab: Self.sections[index].tab, smartAdd: SmartAddParser.current.isAvailable) {
                HelpGraphicView(graphic: graphic)
            }
        }
        .frame(maxWidth: .infinity)
        .foregroundStyle(Theme.textPrimary(theme, rc: rc))
        .fontDesign(retro ? .monospaced : nil)
        .tint(Theme.accent(theme, rc: rc))
        .environment(\.tourLook, look)
    }
}

// MARK: - Help Graphic

/// A Help tab's graphic: the tour's animation, or Dates' own.
struct HelpGraphicView: View {
    let graphic: HelpSheet.Graphic

    var body: some View {
        switch graphic {
        case .carryOver: WeekCarryOverAnimation()
        case .weekPaging: CalendarEventsAnimation()
        case .cards: CategoryCardsAnimation()
        case .smartAdd: SmartAddAnimation()
        case .tidyUp: TidyUpAnimation()
        case .types: TaskTypesAnimation()
        case .modes: TaskModesAnimation()
        case .dates: DatesAnimation()
        }
    }
}

// MARK: - Help Row

struct HelpRow: View {
    let symbol: String
    let title: String
    let detail: String
    /// Words searched for, marked in the text (Help's search); none on the tabs.
    var words = ""
    /// The words' color; nil, the system's secondary.
    var detailColor: Color? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: symbol).font(.subheadline.bold())
            Text(words.isEmpty ? AttributedString(detail) : HelpSearch.marked(detail, words: words) { found in
                found.swiftUI.foregroundColor = .primary
                found.inlinePresentationIntent = .stronglyEmphasized
            })
            .font(.subheadline)
            .foregroundStyle(detailColor.map(AnyShapeStyle.init) ?? AnyShapeStyle(.secondary))
        }
        .padding(.vertical, 4)
    }
}
