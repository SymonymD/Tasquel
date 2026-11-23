# Switcher study report: Jordan (from Apple Reminders), Tasquel 1.2 dev build, Days study

The run took about 75 minutes and about 42 test runs. All evidence is in `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-22-days/Jordan/shots/`. File names below are the `<name>.png` / `<name>.txt` pairs in that folder.

## 1. First impressions (the first minute)
- **The tour:** I skimmed it page by page (01-tour-page1…5): "Your weekly task planner that keeps you on track", "Three Kinds of Task", "You Decide What Happens Next", "Organized by Category", "Your Calendar, Alongside". On the last page I tapped "Turn On Calendar Events", then "Let's Go!".
- **The home screen (02b):** "Week of Nov 30", a row of day bubbles (30, 1, **2nd** in green, 3…6, then a ⌄), and five starter cards: Errands, Work, Fitness, Study, Appointments. Each card says "Completed: 0/0 · No tasks yet · Tap to add".
- **What I thought it was:** a weekly checklist, not a reminders app. Things live in a week, not on a date. The day bubbles looked like a mini Scheduled.
- **What felt familiar:** cards feel like my lists.
- **What felt foreign:** "One-Time / Carry Over / Repeating" described as what happens "when the week ends". In Reminders I think "on what date", not "after this week". There was no Today or Scheduled tile, and no (i) button.

## 2. Per goal

**Goal 1. Family list: done easily.**
- Steps: Edit (bottom right), then "+" (`Add Category`), then a sheet "Add Category" with "Create New Category" and "Saved Categories".
- My first look at that sheet had no name field (03a). I tapped "Create New Category" and got the field "Category name" with a "Just this week" switch.
- I typed Family, tapped the folder icon ("Icon: Folder"), picked "Home", then "Add Category". Then the ✓ and "Done" (green) to leave Edit.
- The Family card landed after Appointments (06c, 06d).
- An open card shows "Add Task".

**Goal 2. Adding the week: done with trouble.**
- **The details button:** the button at the end of the Add Task field (labelled `New task options: Checkbox, Carry Over`) plays the part of Reminders' (i) (08a).
- **What it opens:** TYPE (Checkbox / Goal / List), AFTER THIS WEEK (One-Time / **Carry Over**, the default) and DAY (Any M T W T F S S, plus a calendar icon). The hint reads "Moves to next week if unfinished".
- **Where new tasks land:** each one went to the bottom of the card. Nothing is sorted by date.
- **Library books back:** options, One-Time, T (Thursday), Add Task. That's 4 taps after typing. The row shows a grey clock "Thu" (09b). The field then read "Add One-Time Task", so the choice sticks.
- **Trash night:** options, Repeating, M, Add Task. The hint read "Comes back every Monday, unchecked".
  - A dialog appeared: **"Added to next week / Monday had already gone by this week." [OK] [Back to This Week]**. A note in the card said "Monday had already gone by, so 'Trash night' is here, in next week" (10b). The explanation is clear, and correct.
  - **The trap:** the app then stays on "Week of Dec 7". My test didn't tap OK, but the dialog was gone by the next screenshot, and that end state is what tapping OK would leave.
- **Pick up Ava early:** I tapped options, One-Time, **W**, Add Task. It landed on **next** Wednesday, Dec 9, beside Trash night (10e). I only noticed because the header said "Week of Dec 7".
  - Fixing it took 4 tries:
    1. Tapping the "Wed" chip (`Change day of Pick up Ava early`) did nothing, twice (16a, 17a).
    2. A long press on the chip opened the options popover (18a).
    3. The calendar in that popover has every date before Dec 7 **disabled**, and its title says "Pick up Ava early, until / Pick the task's last day" (18b, 18c). So it can't be moved back to this week.
    4. I went back to this week, added it again (it shows green "**Today**", 19c) and deleted the next-week copy. Swiping left on that row only moved me to the week of Dec 14 (19d). The delete was under the card's pencil (`Edit Family`), then the trash can (20a, 20b).
- **Pay the water bill:** options, Repeating, calendar icon, "Repeat: Never" menu (Never / Every Month / Every Year), Every Month, 15, Set, Add Task. That's 8 taps.
  - The picker title said "**Pay the water bill, until**" while its footer said "Tue, Dec 15, then every month" (10f, 11d).
  - The row shows green "**Dec 15 · monthly**", in this week's list.
- **Ava's birthday:** options, calendar, Repeat, Every Year, › twice, 3, Set, Add Task. That's 9 taps. The footer read "Wed, Feb 3, then every year" (11j), and the row shows "**Feb 3 · yearly**" (11m). Both dated rows have a small green partial ring on their circle, and I didn't know what it meant.
- **Holiday gifts:** options, List, Carry Over, calendar, 25, Set, Add Task.
  - The footer said "**Until Fri, Dec 25, then it's gone**" (12c). That scared me, because I get nervous when things disappear. The popover hint was "Carries over until Fri, Dec 25" (12d).
  - The items went in after "Add item to Holiday gifts": Ava: art set, Leo: Lego, Grandma: scarf (15a, 15b). The row shows "Dec 25".

**Goal 3. Scheduled: done with trouble (found on the first try, but it's thin).**
- I tapped the day bubbles (`Week days`, with the ⌄). A panel drops down with the tabs Dates / Goals / One-Time / Carry Over (21b).
  - Dates read: "**2 due this week, soonest first**": Pick up Ava early ("Family · today") and Library books back ("Family · tomorrow").
  - Under it: "Checking one off here checks it off in its card. Tap a task to see it there."
- The calendar button in the bottom bar only shows calendar events (Team Standup, Dentist, Lake Trip), not tasks (22a). Its Weeks tab is a week picker (22b).
- For next week, the drop-down listed only "Trash night, Family · Monday" (24a).
- What I expected and didn't get:
  - day-by-day headings (Monday / Tuesday …);
  - more than one week at a time;
  - all my dated things: the gift list (Dec 25) appears only under Carry Over, and the water bill and birthday don't appear until their week;
  - overdue items at the top.

**Goal 4. Check off from that view, go to the gift list: done easily.**
- Tapping the circle by Library books back changed it to "Family · checked off" (23a).
- The gift list wasn't in Dates. I tried Carry Over: "1 carrying over until done / Holiday gifts / Family · until Fri, Dec 25 · 0 of 3" (23b).
- Tapping the row jumped to the card with the list highlighted (23c).
- In the card, Library books back is struck through, with a green circle (23d).

**Goal 5. Trash to Tuesday: done easily (once I remembered it lives in next week).**
- Next week, Trash night's options, then T.
- The hint changed to "**Comes back every Tuesday, unchecked**", with "Weekly" lit (25b).
- The rows show Tuesday in the weeks of Dec 7 and Dec 14 (25d, 25e).

**Goal 6. Order kept: done easily.**
- I added Pack lunches and Sign reading log.
- In the card's pencil mode each row has a ≡ handle (26d). I dragged them into my order: Pack lunches, Library books back, Pay the water bill, **Sign reading log**, Ava's birthday, Holiday gifts, Pick up Ava early (27b, 27c).
- I gave the middle one (Sign reading log) Friday. It stayed in place, also after a relaunch (28b, 28d, 28e), and it appears in the drop-down as "Family · Friday" (28f).
- In Reminders, Scheduled would have re-sorted it by date, so this is better.

**Goal 7. Gift list every week until Christmas and back next year: done with trouble.**
- Gift options, Repeating. The hint read "Comes back every week until Fri, Dec 25" (29b).
- Then `Date: Fri, Dec 25`, Repeat, Every Year. The footer read "**Fri, Dec 25, then every year**" (30b), and the row shows "Dec 25 · yearly" (30e).
- The water bill says "Tue, Dec 15, then every month" and the birthday "Wed, Feb 3, then every year" (30f-water-date, 30h-bday-date).
- **The app never says when they come back.** Only Help does (see Help visits below).

**Goal 8. Undo a wrong check and a wrong delete: needed Help.**
- **The wrong check-off:** tapping the circle again unchecked it (31b, 31c). That was easy.
- **The delete:** pencil, trash can, then the note "**Deleted 'Sign reading log' Undo**" at the bottom (31d).
  - By the time I reached for it (about 6 s, a slow test step), it had gone.
  - Tries to get the task back: the main Edit mode (32a); Settings, with no Recently Deleted (32b–32d); Help.
  - I added it again by hand. A delete with a prompt Undo works and keeps its place (35a).
- **Help visit 1 (Settings ▸ How to Use Tasquel ▸ Q&A, 33a):** nothing on getting back a deleted task. I did find "Can a task repeat every month?" ("…a carry-over task a month before its next date (a week before, for Every Month)…") and "What's due this week?".
- **Help visit 2 (Tasks tab, 34-help-Tasks):** "**Deleting doesn't ask: tap Undo in the message that appears.**" It answered, but too late: once the note fades there's no way back.

**Goal 9. Coming back on later Mondays: done with trouble.**
- **What I expected for Monday, Dec 7:**
  - Trash on Tuesday, unchecked.
  - Library books gone, since they're done.
  - Ava's pickup gone, since it was one day.
  - The gift list still there, with the art set checked. I'd checked it as bought in 31a.
- **What I saw on Dec 7:** a "Last Week" sheet: "Last Week · Week of Nov 30 / **1 done · 2 carried over · 1 left behind**". It listed Library books back as done, and Pack lunches and Sign reading log under "Carried Over", each with "Drop" (36a). The "Left Behind" section was below the fold, and the sheet didn't come back after a relaunch.
  - The Family card matched every expectation: Trash night Tuesday, the library books and the pickup gone, the art set still checked (37c). The drop-down listed "Trash night · tomorrow" and "Sign reading log · Friday" (37e).
- **Dec 21:** no Last Week sheet.
  - The **water bill was gone without ever being checked**: it had shown "Tue · monthly" in the week of Dec 14 (19d).
  - The gift list was in Dates: "Holiday gifts / Family · Friday · every year · 1 of 3" (38d, 38g).
- **Dec 28:** Last Week said "0 done · 2 carried over" (39a), with nothing about the gift list ending or when it comes back. The gift list is gone from the card (39d).
- **When things come back:** I found this only by paging ahead.
  - Next week ›, ›: the water bill reappears in the weeks of Jan 4 and Jan 11, 2027 (40 shots).
  - The calendar's Weeks tab took me to the week of Nov 22, 2027 and the week of Dec 20, 2027. Both show "Holiday gifts · Dec 25 · yearly" with every item unchecked (41e, 41f).
  - I didn't find the exact first week it comes back.

**Goal 10. Speed: done easily.**
- A weekly Tuesday task ("Swim lesson") took 7 taps plus typing: open the card, Add Task, options, Repeating, T, Add Task, Done (41b, 41d). The hint read "Comes back every Tuesday, unchecked".
- In Reminders, from memory and possibly out of date: New Reminder, type, (i), Date switch, pick a Tuesday on the calendar, Repeat, Weekly, back, Done. That's about 8 taps.
- They're about even. Tasquel is quicker when the card is already open, and one tap on "T" beats a calendar.

**End of the first day (41g):** the closed Family card lists every task with a small icon each. It's a nice glance at one category, but it isn't a week.

## 3. Translation table
| Apple Reminders | Tasquel |
|---|---|
| List (Family, Groceries) | Category card (Edit ▸ + ▸ Create New Category) |
| New Reminder | "Add Task" in an open card |
| (i) details | The button at the end of the field / row (`Task options: …`) |
| Date (a specific day) | DAY row (this displayed week only), or the calendar icon, which is titled "until / Pick the task's last day" |
| Time / alert | Missing per task. Settings ▸ "Expiration Reminders" only gives "a notification at 9 AM the day before a task's date". Not tested. |
| Repeat: Never | One-Time (or Carry Over, the default) |
| Repeat: Weekly | Repeating + a day |
| Repeat: Monthly / Yearly | The date calendar ▸ Repeat ▸ Every Month / Every Year |
| Repeat: Daily | Not checked |
| Today tile | Green day bubble, plus "· today" in the drop-down. No Today list. |
| Scheduled | Day-bubble drop-down ▸ Dates: one week, soonest first, no day headings |
| Overdue (red, stays) | Missing: a dated task is gone the day after its date |
| Show Completed | Checked tasks stay in their week; ‹ shows past weeks |
| Swipe to delete | Card pencil ▸ trash can (a swipe changes the week) |
| Recently Deleted | Missing (only a short Undo note) |
| Drag to reorder | Card pencil ▸ ≡ handle (works) |
| Subtasks | "Add sub-task", or the List type with items |
| Flag | "Pin to the top" (2 per card) |
| Calendar alongside | Calendar button (events only) |
| Shared list | Missing (Help: "Tasquel doesn't share or sync them") |

## 4. What I'd miss from Apple Reminders (ranked)
1. **Overdue items that stay until done.** The water bill vanished unpaid after Dec 15, and no roll-up told me on Dec 21. *Dealbreaker* for bills.
2. **Time alerts** ("Pick up Ava early" at 2:30). *Annoying*: I'd keep Reminders for timed things.
3. **Scheduled across all coming weeks, with day headings.** *Annoying.*
4. **Plain "on this date" dates.** The "Until / Pick the task's last day / then it's gone" wording keeps scaring me. *Annoying.*
5. **Moving a task to any date,** including back to this week. *Annoying.*
6. **Swipe to delete, and Recently Deleted.** *Annoying.*
7. **A shared Family list.** *Nice to have.*

## 5. What Tasquel gives me that Reminders doesn't (ranked)
1. **The Last Week roll-up** ("1 done · 2 carried over · 1 left behind", with Drop). It's the Sunday-night review I do by hand.
2. **Carry Over:** unfinished things follow me automatically.
3. **A gift List that comes back each year with its items unchecked,** while bought items stay checked week to week.
4. **My manual order survives adding a day,** and items are checked off in one place and shown everywhere.
5. **Calendar events beside my tasks.**
6. **Honest notes** like "Monday had already gone by this week."

Overall it's moderate: the week cards are pleasant, but the week drop-down is weaker than Scheduled.

## 6. Ideas for the next update
- **A Coming Up / Scheduled list** grouped by day (Mon, Tue…), showing several weeks, including dated tasks in any mode. *(Goal 3; item 4.3)*
- **Never silently drop an unchecked dated task.** Keep it as late, or list it in Last Week ("Water bill: date passed, not checked · back Jan 8"). Show the roll-up even after a skipped week. *(Goal 9; item 4.1)*
- **Say when a task comes back,** on the row or in the options ("Next: Nov 2027"), and in Last Week when something ends for the year. *(Goal 7, goal 9)*
- **Fix the "next week" trap.** After "Added to next week ▸ OK", either return to this week, or show dates on the DAY row (M 30, T 1…) so I can see which week W means. *(Goal 2, Ava)*
- **Allow moving a task to an earlier week from the date picker,** and make a plain tap on the day chip open it. *(Goal 2)*
- **Fix the date picker wording.** Title it "On" (not "Until") for One-Time and monthly or yearly dates, and soften "then it's gone". *(Goal 2; item 4.4)*
- **Make deleting recoverable.** Swipe-to-delete with Undo, plus a short Recently Deleted, for example in Last Week. *(Goal 8; item 4.6)*
- **Per-task time alerts.** *(Item 4.2)*

## 7. Anything that looked broken or wrong
1. **An unchecked monthly task disappears after its date with no notice.**
   - Evidence: "Tue · monthly" in the week of Dec 14 (19d); gone on Dec 21 (38d); back in the week of Jan 4 (40).
   - The behaviour matches Help, so this is a design issue, not a bug. There was no Last Week sheet on Dec 21, though one appeared on Dec 7 and Dec 28.
   - I'm sure of what I saw. I'm unsure whether skipping the week of Dec 14 is supposed to skip the roll-up.
2. **Tapping the day chip does nothing; a long press opens options.**
   - Evidence: `Change day of Pick up Ava early`, tapped twice (16a, 17a); long press (18a).
   - Medium confidence: the tap went to the element's own centre.
3. **A task can't be moved back to this week from next week's view.** Earlier dates are Disabled in the picker (18b txt). High confidence.
4. **The date picker always says "until / Pick the task's last day",** even for One-Time tasks and "then every month" dates (10f, 11d, 18c). Certain; it's a wording issue.
5. **After "Added to next week" the view stays on next week,** and the next task's "W" goes to next week (10b, 10e). Certain of the behaviour.
   - My test didn't tap OK: the dialog was still showing behind the options popup in 10c and gone by 10e. Tapping OK would leave the same state.
6. **The new-task mode didn't stay sticky** after Trash night (Repeating): the next one was back to Carry Over (10c). After Library books back (One-Time) it kept One-Time (09b). It may come from the week change. Low confidence.
7. **The Undo note is short.** It was gone in under about 6 s in my slow test, but a quick Undo works (35a). Probably not a bug, given a busy Mac.

## 8. Verdict
- **Would I switch?** Not fully. I'd try Tasquel for the family's weekly routine and the gift list, beside Reminders.
- **Would I still use it after a week?** Maybe, for routines, Carry Over and the Last Week review.
- **What would send me back:** the water bill vanishing unpaid with no warning, no timed alerts for pickups, and no real Scheduled across weeks.
- **My test:** "Will I see each day's family things at a glance, and will the bills and birthdays come back on their own?" Half yes. They do come back on their own. But I can't see the days at a glance beyond this week, and an unpaid bill leaves without telling me.

## 9. Test file
`/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-22-days/Jordan/project/TasquelUITests/SwitcherTests.swift`

It holds tests test00 to test41. My helper scripts are in `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-22-days/Jordan/tools/`. I changed no app code.
