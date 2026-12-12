import SwiftUI

// MARK: - Help Sheet

struct HelpSheet: View {
    var store: ChecklistStore? = nil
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
            ("calendar.badge.plus", "How do I plan next week?", "Tap the › arrow at the bottom, or swipe, to go to next week and add tasks there. Or give a new task a day that has already gone by this week: it goes into next week, on that day."),
            ("arrow.uturn.forward", "Will an unfinished task disappear?", "New tasks carry over: one left unfinished comes along next week until it's done. A One-Time task stays behind in its week (one with a date stays in its card past it, \"was Thu\", until the week ends); on the first open in a new week, Last Week shows what was left behind (\"was Dec 2\", and \"back Jan 15\" for one that repeats by its date), with Bring to bring it along. A Carry Over task with a date never goes by itself: past its date it stays, late, until you check it off. To have a task every week, make it Repeating: tap the icons at the end of the task."),
            ("calendar", "Is a date a deadline?", "A date is a task's last day, shown after its name. A new task with a date stays in front of you, carrying over every week until then, whether you pick the date or Smart Add reads it: \"Dec 12\", \"by Dec 12\", \"due 12/12\", a holiday's name like \"Thanksgiving groceries\", \"next Thursday\", \"next week\", \"in two weeks\" or \"the last Thursday of December\". A One-Time task goes into the week of its date. A reminder comes at 9 AM the day before. For a Carry Over task the date is a deadline: past it, the task stays, \"late\" in orange, carrying over until it's done. A One-Time task's date is when it's for: past it, it stays in its card, \"was Thu\", until the week ends; if it wasn't done, Last Week then lists it, with Bring."),
            ("arrow.uturn.forward", "Can I bring back a task from a past week?", "Yes: in that week, tap the task's type and mode and pick Carry Over or Repeating. It comes into this week's card of the same name, or the card it was renamed to (the card comes back too if this week has neither), and the weeks after follow. Carry Over brings what's unchecked; Repeating brings it back unchecked (a list with its checks). If it's already in this week, Tasquel takes you to it instead; if this week has one of its name in another mode, Tasquel asks whether to keep both or give that one the mode you picked."),
            ("checkmark.circle", "Where do finished tasks go?", "They stay checked in their week. Tap the ‹ arrow to look back at past weeks, which are view only (tap a circle there and it says so), except that a task there can be brought into this week with its mode button."),
            ("character.cursor.ibeam", "How do I rename a card?", "Open the card and tap its edit button, the pencil, then edit its name or tap its icon."),
            ("sparkles", "Can I type a task in my own words?", "With Apple Intelligence on, type it and tap the sparkles button (Smart Add): \"Gym Mon, Wed, Fri\" or \"Call Mom tomorrow\". Return reads a day, a date or a time too (\"pay crew fri\", \"due Thursday\", \"by the 20th\", \"next week\", \"call Mom 7pm\"), even without Apple Intelligence, and a list's name (\"Grocery list\"); otherwise it adds exactly what you typed. Pasting several lines adds a task for each, as typed."),
            ("repeat", "Can a task repeat every month?", "Yes: give it a date, then pick Every Month (or Every Year, for a birthday, or Every 2 Weeks) under Repeat in the date's calendar. Nothing else changes: a Carry Over task stays in your cards until its date, a One-Time task is in its date's week. Once its date has gone by, it comes back for the next one, unchecked with every item: a Carry Over task a month before its next date (a week before, for Every Month and Every 2 Weeks), carrying over until then; a One-Time task in its next date's week. Delete it, or turn Repeat off, and it doesn't come back. An Every Month date gone by unchecked, like an unpaid bill, doesn't run out: it carries over, late, until it's checked off, and the next one still comes. If you paid one and its next date went by before you opened Tasquel again, that one comes back late too. Later weeks show the next ones ahead of time, faded (they're there to see; you check them off when they come), and the drop-down's Later lists them. In Smart Add, \"Rent on the 1st of every month\" or \"Mom's birthday May 14\" gives it, and so does a bill, like \"pay electric bill dec 29th\": every month, carrying over until it's paid. Repeating means every week."),
            ("list.bullet.rectangle", "What's due this week?", "Tap the days under the week's name: the week drops down from them. It opens on Dates, the tasks with a day or a date this week that are still to do, soonest first (late ones on top); Goals, One-Time and Carry Over at its top show the goals not met yet and the tasks still to do in each mode, and Later what's dated after this week, soonest first (a date that repeats once, at its next date; tap one to go to its week). Each task says its card. Check one off there and it's checked off in its card (it stays in the list, checked, until you close it); tap a task to see it in its card. Swipe it sideways for the next or previous week. At its bottom, Last Week shows last week's review again. Tap outside it, or the days again, to close it."),
            ("person.2", "Can I share a list, or see it on my iPad?", "Your tasks stay on this device: Tasquel doesn't share or sync them. If you'd use that, say so in Settings ▸ Feature Ideas."),
            ("magnifyingglass", "How do I find a task?", "Tap the magnifying glass at the top right (or the one in the drop-down under the week's days). Type part of a task's name, or an item in a list: each task shows once, with its card and week. Tap one to go to it, or ✕ to see the groups again."),
            ("star", "How can I rate or share Tasquel?", "In Settings ▸ Support, Rate Tasquel opens its App Store page to write a review, and Share Tasquel sends its link to someone."),
        ]),
        ("Weeks", "Weekly Checklist", [
            ("calendar", "Navigate Weeks", "Swipe left or right on your cards, or use the arrows at the bottom. (A swipe left on a task shows its trash button instead; with the trash showing, a swipe right hides it. Keep going past the middle of the task and it changes the week too.) To jump to any week, tap the calendar button between the arrows, then Weeks, and pick a week (Circles in the Calendar says what its circles mean). To come back to this week, tap the Tasquel logo at the top left, the green house that comes out of the arrows on another week (to their left on a later week, where Edit is on an earlier one), or in the calendar the green house beside Go, which keeps the calendar open on this week (This Week, on Events). (In late December the logo wears string lights for two weeks, then confetti for New Year's week.) Future weeks can be filled in ahead of time. Past weeks are view only: their checkboxes are dimmed and there's no Edit. A task there can still be brought into this week by tapping its type and mode. Tasquel opens on the current week."),
            ("calendar.circle", "Circles in the Calendar", "In the calendar's Weeks, today is green and bold, as under the week's name. A purple circle is a day with a task's date, the next ones of a date that repeats too, like a monthly haircut a month on (a task with only a day of the week, like Fri, has none). Tap a week and its cards with dated tasks show under it, each in a color of its own with how many tasks are dated, like Errands (2), and the week's circles take their cards' colors (a day with two cards, both); tap one and the calendar closes, that card opens on that week, and its dated tasks light up. Tap the week again to put its cards away, and again to bring them back. Each month shows only its own days, so a week that runs into the next month is a row in each, highlighted in both, either one goes to it, and each lists the cards dated on its own days."),
            ("capsule", "Days of the Week", "The pills under the week's name are its days, with their dates. Days gone by are blue, and today is green. Tap them and the week drops down: what's for a day or dated this week, goals not met yet, and the One-Time and Carry Over tasks still to do, one at a time."),
            ("list.bullet.rectangle", "The Week and Last Week", "The days under the week's name drop the week down: Dates (dated this week, still to do), Goals (not met yet), One-Time and Carry Over (still to do), and Later (dated after this week), one at a time. A task's circle checks it off in its card; tapping the task shows it there. On the first open in a new week, Last Week opens by itself (and the drop-down's Last Week opens it again any time that week) (the last week the app was used, if it skipped one): one part at a time, picked at its top (it opens on what may need you first), each by card: what got done and which goals were met, every goal with how far it got (\"Walk · 2 of 5 days\", \"Run · 16.5 of 25 km\"), what carried over (Go shows it in its card; Drop asks, then deletes it from this week), and what was left behind, One-Time tasks and ones whose date went by (Bring brings it to this week, carrying over, without the date that went by)."),
            ("calendar.day.timeline.left", "Week Start", "Weeks start on Monday. Choose Sunday in Settings ▸ Week."),
            ("calendar.badge.clock", "Calendar Events", "Turn on Show Calendar Events in Settings. The calendar button between the week arrows turns green; tap it to see the week's events. Swipe the events left or right to change week, and your cards move with them. Tap an event to see that day in Calendar. Choose which calendars to include in Settings; events stay on your device."),
            ("leaf", "Seasonal Look", "Settings ▸ Appearance ▸ Seasonal dresses Tasquel for spring, summer, fall or winter, and changes with the season (south of the equator, the other way round). Each season has a light and a dark look that follows your phone's setting."),
        ]),
        ("Cards", "Category Cards", [
            ("square.grid.2x2", "Category Cards", "Tap a card to open it; tap its name or the close button to close it. The ring shows how much of the card is done: goals, lists and sub-tasks fill their part as you go. Hold and drag a closed card to move it."),
            ("arrow.down.right.and.arrow.up.left", "Close All Cards", "Pull the cards down from the top, like refreshing a page, and let go to close every open card. (With VoiceOver, the week's title has a Close All Cards action.)"),
            ("arrow.up.arrow.down", "Sort Cards", "In Settings ▸ Categories, Sort Cards can put recently or least recently edited cards first. Sorted cards rearrange only when you open Tasquel, change week or close every card, and can't be dragged. Choose Manual to move them yourself."),
            ("square.grid.2x2", "Edit Mode", "Tap Edit at the bottom right to add or delete categories: Add Category is the first tile. Open cards close while editing and reopen when you tap Done. In Add Category, add as many as you like, then tap Done. A category you won't need next week: delete its card when you're done with it."),
            ("pin.circle", "Pin a Card", "Tap Edit, then the pin at a card's bottom left to keep it first, whatever Sort Cards says. Pin as many cards as you like; a pinned card shows a pin under its name. Tap the pin again to unpin it, and it goes back to its place. Pins carry into the weeks after, and unpinning in a later week leaves the weeks before it pinned."),
            ("calendar", "Just This Week", "A card that says Just this week beside Completed doesn't come back next week. New ones can't be made: to stop a card coming back, delete it when you're done with it (its saved category stays for later). Adding a Carry Over or Repeating task to a Just this week card keeps it coming back."),
            ("character.cursor.ibeam", "Rename a Category", "Open a card and tap its edit button, then edit the name, or tap the icon to change it. The new name applies to this week and later weeks. The icon can also be any emoji: pick Choose Emoji… from the icon menu."),
            ("trash", "Deleting Categories", "Tap Edit, then the red − on a card. Once you confirm, it's deleted with its tasks from this week on (a This week only category, from this week alone). Past weeks keep their history. Tap Undo in the message to bring it back. The category stays in Saved Categories (unless you removed it there), so you can add it again, but its tasks won't return."),
            ("square.stack", "Saved Categories", "Add Category offers your saved categories; tap Edit beside Saved Categories there to rename, re-icon or remove them. Reorder them in Settings ▸ Saved Categories. A new name or icon also applies to the category's card this week and in later weeks. A category you add, also one for this week only, is saved automatically."),
        ]),
        ("Tasks", "Tasks", [
            ("plus.circle", "Adding Tasks", "Tap Add Task at the top of an open card and type. New tasks go first, under any pinned ones. Press Return to add the task and start the next one; press Return on an empty line to finish. The button at the end of the field picks the new task's type and mode."),
            ("sparkles", "Smart Add", "With Apple Intelligence on, type a task in your own words and tap the sparkles button: \"Run 3x per week\" becomes a repeating goal of 3, \"Swim Mon, Wed, Fri\" a goal of 3, \"Meditate 10 min daily\" a goal of 70 minutes that counts 10 a tap, \"Call the bank on Friday\" a task for this week only, \"Fix the bike when I can\" a Carry Over task, and \"Groceries: milk, eggs\" a list with those items. Any type or mode you picked is kept; with List picked, words in parts make its name and items (\"Go to the zoo and buy a panda shirt\"). A note under the new task says what was added, with Undo. It works on your device; nothing is sent anywhere. An amount is a goal that carries over until it's met (\"Read 90 pages\"); with a deadline it's a One-Time goal until then (\"Read 90 pages by Saturday\"); with another day or a time it's a One-Time task, the amount in its name (\"Diaz 40 cupcakes Saturday 9am\"). Return reads words with a day, a date or a time, or a list's name (\"Packing list\"), the same way, and adds anything else exactly as typed. Short day names (\"fri\"), \"tmrw\", \"this weekend\" and \"the day after tomorrow\" are days; \"due Friday\" or \"by Thursday\" is a date the task carries over until. A date in your words, like \"Exam 12/15\" or \"by the 20th\", isn't counted as numbers: it's the task's date at once and leaves the name (\"Exam\", Dec 15), and the note under the new task says so; tap the date beside the name to change it. A bill (\"pay electric bill dec 29th\", \"Rent on the 1st\", \"Netflix Dec 3\") repeats every month, and carries over until it's paid. \"Every 40 days\", \"every 6 weeks\", \"every 3 months\" and \"quarterly\" repeat that often. \"Every day\", \"everyday\" or \"daily\" with no amount makes dots to tick each day, with a time if you give one: \"Study for CFP every day at 4pm\" alerts at 4."),
            ("hand.draw", "Rename, Reorder and Delete", "Tap a task's or sub-task's name to rename it; clear the name and press Return to delete it. Or swipe a task, or a list item, to the left: a trash button shows at its end; tap it to delete (Undo brings it back), or swipe right to hide it. A swipe alone never deletes. On a Repeating task a Skip button shows beside the trash: it takes the task out of this week only, and it comes back next week (deleting it stops it repeating). The task stays while “Skipping this week” counts down under it, from 5: Undo keeps it, Confirm skips it at once. Swipe a task to the right and a Move button shows at its start: tap it and pick a card to move the task there (Undo takes it back), or swipe left to hide it. Any other swipe on a task changes the week, as on the rest of your cards: right, with its Move showing (or on a list item), for the week before, and left, with its trash showing, for the week after. Or keep going: a swipe that goes on past the middle of the task (you feel a tap) changes the week as you let go, unless you pull back. On a keyboard, Escape puts the old name back. Renaming a carried-over or repeating task in a later week changes only its name there: it still gets what changes in the week before, like items checked off or added. Tap a card's edit button to show a trash can and a handle on each task (drag a task by its handle to move it up or down in its card), and a red − on each sub-task or list item. Deleting doesn't ask: tap Undo in the message that appears. A Carry Over or Repeating task deleted from a later week stays out of it; to bring it back, pick its mode again (tap its type and mode button) in the week it comes from. A goal's editor also has Delete Task. Tap the green checkmark when you're done to add tasks again."),
            ("keyboard.chevron.compact.down", "Closing the Keyboard", "Tap the round keyboard button at the bottom right, tap anywhere outside the field, or swipe down on your cards. Anything you've typed is kept: a new task or sub-task is added, and the keyboard button also sets a goal amount you've typed."),
            ("square.on.square", "Duplicates", "A task with the same name as another in its card, or an item with the same name as another in its list, is marked Duplicate (capitals and extra spaces don't count; the same name on different days isn't a duplicate). When you add one, a note under it says so: tap Undo to take it back. Tap the word Duplicate to keep both (the mark goes away) or delete that one."),
            ("pin", "Pin a Task", "Tap a card's edit button, then the pin on a task to keep it at the top of the card. Up to two tasks a card can be pinned; tap a pin again to unpin the task, and it goes back to its place. A pinned task shows a pin after its name, and stays pinned next week too."),
            ("link", "Links", "Paste a link into Add Task, with words or on its own. The words name the task; with none, its address does where it can (a Wikipedia article, a place, an album), else Tasquel finds the page's own name, like a song's or a video's. A task with a link carries over until you check it off, unless you pick another mode. Its purple button after the name shows what it is (a note for a song, a microphone for a podcast, a play button for a video) and opens it, in its app if you have one. Paste several links at once for a list, one item a link. List items take links the same way: paste one into Add Item. To change or remove a link, tap the name: the link is on the line under it, and ✕ removes it. Or hold the link button for Copy Link, Edit Link and Remove Link. Next week's copies keep them. To find a name, Tasquel asks only the link's own site, as opening it would; nothing else of yours is sent."),
            ("creditcard", "Cancel Links", "Type a task about cancelling a subscription or free trial, like “Cancel Netflix trial by Jan 5”, and it comes with a link to the page where you cancel or manage it, for about 50 common services, from Netflix and Spotify to meal kits, game passes and App Store subscriptions. For another service, the task offers Add Cancel Link: paste the page's link on the line that opens, or tap ✕ for none. Tasquel has these pages built in: nothing is looked up."),
        ]),
        ("Types", "Task Types", [
            ("slider.horizontal.3", "Type and Mode", "Every task has a type and a mode. Tap the icons at the end of a task to change either (in a card's edit mode the calendar takes their place)."),
            ("checkmark.circle", "Checkbox", "A task to check off. Tap the + at the end of a task to add sub-tasks."),
            ("target", "Goal", "Progress toward a target, like 50 push-ups or 2 hours. A goal is Per Week or Per Day, in its settings (the sliders beside it). Per Week is a total for the week, made up on any day: 49 pull-ups is 7 a day, or 14 tomorrow if today didn't happen. Tap + under the bar to count one step (a day's share of the target, rounded to an easy step: 70 minutes goes by 10, 100 push-ups by 15) or − to take one back. Per Day is an amount each day, on as many days as you pick (Every Day, or 3 for \"Mon, Wed, Fri\"): the week shows as dots, one filled each day you reach it, with today's amount under them (\"Today: 5 of 8 glasses\"), and the goal is met once that many are filled, whichever days. Pick its days as a number (3 Days a Week, any days) or by name (Weekdays, Weekends, or Pick Days for Mon, Wed, Fri): named days are its plan, and a day off the plan still counts. Set up partway through a week, it needs no more than the days left that week, and of its named days only the ones left. + does today: the day's whole amount, or one at a time for a few things (2 pills, 8 glasses), a quarter of the most for something to stay under, unless you set a step. A closed card says today's (\"1/2 today\"). To count a day gone by, tap its dot: the line under the dots says that day, and +, − and the small + count for it until you tap it again (or today). For something to keep under, like \"Admin no more than 4 hours\" or \"Calories under 2,300 a day\", set Aim to Stay Under: it shows \"left\" or \"over\" and is never checked off for going over; today's dot fills as you use it up (orange once over), and a week, or a day, kept under counts as met. A goal that carries over counts until it's done, a total across weeks (\"Counts: Until Done\"): make it Repeating to count week by week, or a day at a time. Switching between Week and Day changes the target with it: 7 a day is 49 a week. For an exact amount, like 25 minutes or $40, tap the small + beside the step (or the count), type it and tap ✓. What you type is kept: a step never changes the target (a 1-hour target in 15-minute steps is 4 steps). A goal Smart Add makes is set up from what it read (\"7 pull-ups a day\" is Per Day, \"49 pull-ups this week\" Per Week): to change what it got wrong, open its settings with the sliders. Its settings also have its Time and Alert, as its options do; a tap anywhere else closes them without saving. It checks itself off when you reach the target, and + keeps counting past it."),
            ("list.bullet", "List", "A checklist like Groceries. Tap Add Item under it, type an item and press Return to start the next one. The list checks itself off when every item is checked. Checked items move below the rest as you check them, the latest first (Settings ▸ Categories ▸ Sort Checked Items turns this off); unchecked, an item goes back to its place. Tap the arrow beside its type button to fold the items away (it shows how many are checked), and again to open it. A folded list stays folded next week too, and closing its card folds it, so the card opens to its tasks. To start a list over, swipe it to the right, then tap Uncheck All beside Move (Undo puts the checks back): a Repeating list comes back each week with its checks, so this is how it's reset."),
            ("plus", "Adding Sub-Tasks", "Tap the + at the end of a checkbox task, type a sub-task and press Return to add another. Press Return on an empty line to finish."),
            ("checkmark.circle", "Completing Sub-Tasks", "Tap a sub-task's circle to check it off. When every sub-task is checked, the task checks itself off, and checking the task checks all its sub-tasks. Unchecking the task right away puts back the checks it had."),
        ]),
        ("Modes", "After This Week", [
            ("1.circle", "One-Time", "This week only, as is a task in a Just this week card. Given a date after this week, a One-Time task goes into its date's week."),
            ("arrow.uturn.forward", "Carry Over", "If it isn't finished by the end of the week, it moves to next week. New tasks start as Carry Over; a mode you pick stays picked for the next task you add to that card, and the field says which (like Add Repeating Task). A type you pick is for that task. A list or sub-tasks bring only what's left; a goal keeps its progress."),
            ("repeat", "Repeating", "Comes back every week, unchecked, whether or not you finished it. A repeating goal starts from zero; a repeating list keeps its items, with checked ones still checked."),
        ]),
        ("Dates", "Days and Dates", [
            ("calendar", "A Task's Day", "Tap the icons at the end of a task and pick a day under Day. It shows after the task's name (\"Fri\"; \"Today\" on the day), the task stays where it is in its card, and one whose day has gone by unfinished says late. With a day picked, Weekly (with the repeat arrows) appears beside Day, a menu: Every Week brings the task back every week on that day (it's the Repeating mode, which it picks for you); Every 2 Weeks gives it that day's next date, repeating every 2 weeks; Off makes it for this one day, in the mode it had. A new task given a day that has already gone by this week goes into next week, on that day (the field says \"for Next Thu\"); given to a task you already have, it isn't late this week. Smart Add picks up \"on Friday\", \"by Thursday\" or \"tomorrow\" as that one day, \"every Monday\" as Every Week, and \"every other Tuesday\" or \"biweekly\" as Every 2 Weeks. A task that carries over or repeats keeps its day."),
            ("clock", "A Time and an Alert", "In a task's options, tap Time beside Day (for a goal, also in its settings, the sliders), pick a time, and an alert: at the time, or 5, 15, 30 or 60 minutes before (or none). A task with a day or a date can be reminded 1 day before, at its time, and one with a date 1 week before; Custom… picks a date and time of its own. A task with an alert gets it in place of Settings' reminder before its date. Typing a time works too, in Smart Add or with Return: \"Call Mom 7pm\", \"Dentist at 9:30\". The time shows after the task's name, with a bell for its alert. On the task's day, or its date, the alert is a notification; a task with no day or date gets one every day until it's done, and a goal by the day on its planned days until that day's amount is in. Tap the notification to go to the task, or press and hold it: Mark Done checks a checkbox off, and Remind Me in 1 Hour or Remind Me Tomorrow brings the alert back then, if it isn't done. Once the moment has come, the bell jingles until the task is done. Settings ▸ Reminders ▸ Time Alerts turns the notifications off."),
            ("calendar", "Dates and Expiration", "For a task you only need until a certain day, like a birthday or a holiday gift list: in its type and mode options (the button beside the task, or beside Add Task while you type), tap the calendar at the end of the days and pick its last day, or a whole week. In a card's edit mode, the calendar on the task does the same. A new task with a date carries over until then unless you pick One-Time. A One-Time task dated after this week goes into the week of its date, on that day, and a pop-up says so, with Show (dated back to this week, it comes back); for a Carry Over task the date is a deadline: it carries over until then, and past it, late, until it's done. A One-Time goal dated after this week asks first: Repeat Every Week Until then (it stays, and comes back each week from zero) or Keep One-Time, in that week. A date this week is also its day, so in its own week it shows as the day (\"Fri\", \"Today\") rather than the date. A day and a date are one choice: picking a day takes the date away (a repeating task can have both: every Monday until its date). The calendar and date after a task's name (\"Nov 28\", or \"Fri\" in its week) open its date; a day's timer or calendar opens its options. A date next week says its day (\"Next Tue\"), and one further off roughly how far (\"Dec 29 · in 2 weeks\"). Past it, a One-Time task stays in its card, \"was Thu\" in orange, until the week ends, and it doesn't carry over or repeat after that (earlier weeks keep it; Last Week lists it if it wasn't done); a Carry Over task, or an Every Month date like a bill, carries over, late, until it's checked off. The edit mode's calendar turns green, with a check; tap it to change the date or remove it. At 9 AM the day before its last day, a notification reminds you (Settings ▸ Reminders sets the day and time, or turns it off). Under Repeat (every week is a day's Weekly), Every 2 Weeks, Every Month or Every Year brings it back for its next date once this one has gone by: a Carry Over task a month ahead (a week, for Every Month and Every 2 Weeks), carrying over until its date, a One-Time task in its date's week (a date on the 31st falls on a shorter month's last day); its options say how often. How far ahead it comes back is its Hide Until (below)."),
            ("repeat", "Repeat on a Weekday", "A date can repeat on its weekday, like a book club on the 2nd Thursday or a haircut on the first Saturday of every month, rather than on the same day of the month. Type it with Smart Add: \"cut hair first saturday of every month\", \"book club 2nd thursday of the month\", \"team drinks last friday of each month\" or \"pay crew every last friday\"; the task gets the next such date. Or pick its date in the calendar, then under Repeat pick Every Month (on the 2nd Saturday), not Every Month (on the 12th); where the date is also its month's last of that weekday, Every Month (on the last Saturday) is there too. The calendar says \"Sat, Dec 12, then every 2nd Saturday\", and the task's date \"every 2nd Sat\" or \"every last Fri\". Pick another date and it repeats on that date's weekday instead. \"Every 2nd Friday\", with no month in the words, is every 2 weeks."),
            ("eye.slash", "Hide Until", "A Carry Over or Repeating task given Every Month or Every Year asks, in a pop-up, when its next dates should show: Hide until 1 Week Before, 1 Month Before (Every Year, or a repeat months apart) or Don't Hide. It asks each time you open Tasquel until you answer. (A One-Time task doesn't ask: each of its dates goes into its own week.) 1 Week Before or 1 Month Before puts it away until then: if that's a later week, the task slides off and goes into that week's card, and each date after comes back that long before. One you've already checked off stays where it's done, and its next dates come back that way. Don't Hide keeps it on the list, each next date coming in as soon as the last has gone by. To change it later, open the task's date: the Repeat menu has Hide Until under the repeats."),
        ]),
    ]

    @State private var tab = 0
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
                .background {
                    if !retro { Capsule().fill(Theme.textTertiary(theme, rc: rc).opacity(0.2)) }
                }
                .padding(.leading, 2)
                .padding(.trailing, 16)
                .padding(.vertical, 8)
            }
            .onChange(of: tab) { _, index in
                withAnimation(.snappy(duration: 0.25)) { scroll.scrollTo(index, anchor: .center) }
            }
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
                            HelpRow(symbol: entry.symbol, title: entry.title, detail: entry.detail, words: typed)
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
        return List {
            Section {
                graphic(index)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 0, trailing: 0))
            }
            Section(section.title) {
                ForEach(section.items, id: \.title) { item in
                    HelpRow(symbol: item.symbol, title: item.title, detail: item.detail)
                }
            }
            .listRowBackground(darkHelpBg)
        }
        .scrollContentBackground(Theme.hasOwnBackground(theme) ? .hidden : .automatic)
        .contentMargins(.top, 0, for: .scrollContent)
        // The season's color for the icons, not system blue (the 2026-11-15 review).
        .tint(Theme.isSeasonal(theme) ? Theme.accent(theme, rc: rc) : nil)
    }

    private func retroPage(_ index: Int) -> some View {
        let section = Self.sections[index]
        return ScrollView {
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

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: symbol).font(.subheadline.bold())
            Text(words.isEmpty ? AttributedString(detail) : HelpSearch.marked(detail, words: words) { found in
                found.swiftUI.foregroundColor = .primary
                found.inlinePresentationIntent = .stronglyEmphasized
            })
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}
