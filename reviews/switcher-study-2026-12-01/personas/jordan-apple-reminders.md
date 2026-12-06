# Switcher study report: Jordan (from Apple Reminders), Tasquel 1.2 (16), 2026-12-01

Time: about 80 minutes, 35 runs. All evidence is in `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-12-01/Jordan/shots/`. Each name below has a `.png` and a `.txt`.

## 1. First impressions (the first minute)
I swiped through the tour. I took in "Your weekly task planner that keeps you on track", "Three Kinds of Task" (with a line about typing it in your own words and tapping the sparkles), "You Decide What Happens Next" and "Your Calendar, Alongside". I did not tap "Turn On Calendar Events". Evidence: `00-first-launch`, `00-tour-1` to `00-tour-4`.

On the main screen (`00b-after-first-look`) I saw:
- "Week of Jan 11, 2027" with day pills 11, 12, **13th** and so on;
- five cards (Errands, Work, Fitness, Study, Appointments), each saying "No tasks yet · Tap to add";
- a gear, ‹ calendar › and Edit at the bottom.

My first thought was that this is a paper weekly planner on the phone, not a reminders app.
- **Familiar:** the cards are like my lists, and the round check circles are the same.
- **Foreign:** everything lives inside a week. I saw no Today, Scheduled or Flagged lists, no search bar, no "New Reminder" row, and nothing about times or alerts. I wondered right away whether it would ever ping me.

## 2. Per goal

**Goal 1: set up Family, Groceries and Kids. Done easily.**
- Edit showed red − badges, pins and a "+" (`01a-edit-mode`).
- The "+" opened **Add Category**, with "Create New Category" and "Saved Categories" (only the five starters) (`01b-add-category-sheet`).
- The form has an icon menu, the placeholder "Category name", "Just this week", Cancel and Add Category (`01c-create-new-category`). The icon menu offers Home, Shopping, Heart and others (`01d-icon-picker`).
- Return added the category and left the form ready for the next: "Added Family · add another, or tap ✓" (`01e-0-Family-after-return`). That's nice.
- I deleted Study. The popover said "Delete Study? This removes the category and its tasks from this week and later weeks…" (`01f-after-delete-study`). Result: `02a-board`.
- There are no list colours as in Reminders, but icons are fine.

**Goal 2: Dentist for Ava, Thursday 3:40 PM, reminder 30 minutes before. Day: done. Time and alert: not possible in Tasquel. Needed Help.**
- I typed "Dentist for Ava Thursday 3:40 PM" in Family and tapped the glowing sparkles (`02b-dentist-typed`).
- Result: "Added Dentist for Ava 3:40 PM · one-time", with a **Thu** chip. The time stayed in the name as plain text, and nothing uses it (`02c-after-smart-add`).
- **Try 1, the Thu chip:** a popover with TYPE / AFTER THIS WEEK / DAY / "This week only". No time (`02d-1-day-chip`).
- **Try 2, "Add a date":** "Until · Pick the task's last day · Repeat Never". No time, no alert (`02e-1-add-a-date`).
- **Try 3, holding the task:** nothing happened (`02e-3-hold-task`). Tapping the title only renames it (`02f-1-tap-title`).
- In Settings ▸ Reminders, "Expiration Reminders" (on) says: "A notification at 9 AM the day before a task's date (set with the calendar in its type and mode options, or the calendar in a card's edit mode): its last day, or for a bill that repeats every month, the day it's due." (`02f-3-settings`)
- **Help #1:** Settings ▸ How to Use Tasquel ▸ Q&A (`02h-help-1`). "Is a date a deadline?" says "A reminder comes at 9 AM the day before." That answers what the app does, but nothing covers a time of day. It confirmed my goal isn't possible.
- I set the date to Jan 14 so I'd get at least something. It now reads "Until Thu, Jan 14, then it's left behind" (`02j-2-after-set`, `02j-3-dentist-with-date`).
- So the best alert is 9 AM Wednesday, which was the day I typed it. In Reminders this was one line and a 3:10 PM alert.

**Goal 3: trash every Tuesday night, rent on the 1st. Done easily.**
- **Trash:** I used Smart Add with "Take out the trash every Tuesday night". A dialog said "Added to next week. Tuesday had already gone by this week", with **OK** and **Back to This Week**. The task is Repeating, on Tue. "Night" was silently dropped from it (`03a-trash-result`).
- **Rent:** I used Smart Add with "Rent on the 1st of every month". A chip offered "Mon, Feb 1, every month?" with **Set Date**. After that the task reads "Rent · Feb 1 · in 3 weeks · monthly" (`03b-rent-result`, `03c-3-rent-date-set`).
- Smart Add renamed it "Rent", which is nice. But the dialog left me in next week, and the placeholder read "Add Task · Next Week", so rent landed in next week's card without my choosing it.

**Goal 4: 12 groceries, fast. Done easily.**
Add Task plus Return adds the item and starts the next one, as in Reminders. All 12 went in at once, each as Carry Over (`04a-after-first-item`, `04c-groceries-card`).

**Goal 5: move "Buy Ava's birthday gift" from Groceries to Kids without retyping. Not possible in Tasquel; Help didn't answer.**
- **Try 1:** holding the task did nothing (`05a-2-hold-gift`).
- **Try 2:** the task's options popover has no "Move to" (`05a-3-gift-options`).
- **Try 3:** dragging the row onto the Kids card only scrolled (`05b-1-after-drag`).
- **Try 4:** dragging the ≡ handle in the card's edit mode onto Kids also did nothing (`05b-2-card-edit`, `05c-1-after-handle-drag`).
- **Help #2:** the Cards tab (`05d-help-Cards`) and the Tasks tab (`05e-help-tasks-0` to `-5`) say nothing about moving a task to another card.
- **Workaround:** I tapped the name, chose Select All ▸ Copy (`05f-2-selected`), swiped left and tapped the trash ("Deleted 'Buy Ava's birthday gift'", `05g-1-gift-deleted`), then pasted into Kids' Add Task (`05h-2-pasted`, `05h-3-kids-card`).

**Goal 6: flag "Sign permission slip" and find it by searching "slip". Flag: done with trouble, via Help. Search: not found.**
- The Tasks Help tab had "Pin a Task": "Tap a card's edit button, then the pin on a task… Up to two tasks a card can be pinned". I pinned it (`06a-1-slip-pinned-edit`, `06a-2-kids-after-pin`). The pin doesn't show in the closed card's preview (`06b-1-pull-down`).
- **Search, try 1:** pulling down at the top just closes the cards (`06b-1-pull-down`).
- **Search, try 2:** the days drop-down shows Dates / Goals / One-Time / Carry Over / Later, with no search field (`06b-2-dropdown`).
- **Search, try 3:** browsing its Carry Over tab I found the slip, but among "14 carrying over" (`06c-dropdown-carry-over`).

**Goal 7: Settings for how and when it warns me. Found, but too little.**
- All there is: Reminders ▸ "Expiration Reminders" on/off, with the 9 AM text quoted above (`07a-settings-reminders`).
- Turning it off and on again never brought up a notification permission alert (`07b-reminders-off`, `07c-reminders-on-again`).
- What I'd want there: the hour to use, a same-day option, a time and an early reminder per task, and whether notifications are actually allowed.

**Goal 8: Monday Jan 18, reuse the grocery list. Done with a lot of trouble (about 42 taps).**
- **What I expected:** trash back for Tuesday, and last week's grocery list with coffee and cereal still open.
- **What I found:** the "Last Week" sheet opened by itself. It said "10 done · 4 carried over · 1 left behind", and under Left the dentist showed "ran out Jan 14" with **Bring** (`08a-1-monday-open`). Its Done tab lists the bought items, with no Bring (`08d-2-review-done-tab`).
- Family had trash (Tue) and Rent ("Feb 1 · in 2 weeks") (`08c-2-family`). Groceries had only coffee and cereal; everything I bought stayed behind in last week (`08c-3-groceries`).
- **Try 1, untick last week's Milk:** "Past weeks are view only · 'Milk' was checked off that week." (`08e-2-tap-milk-circle`)
- **Try 2, Milk's mode button:** it says "AFTER THAT WEEK · Repeating brings it into this week, unchecked" (`08e-3-milk-options`).
- Each item then jumps me to this week with a "Brought to this week · A Repeating task comes back every week. OK" dialog (`08f-2-after-milk`). So every item means: back a week, options, Repeating, Done, OK.
- In the end all 12 were in this week, unticked (`08g-1-this-week-groceries`). That's a chore I would not repeat.

**Goal 9: delete the wrong family task, get it back. Done easily.**
Swiping left showed a trash button; tapping it deleted the trash task and a toast said "Deleted 'Take out the trash'" with **Undo**. Undo put it back (`09a-1-trash-deleted`, `09a-2-after-undo`).

**Goal 10: Monday Feb 1, rent day. Done.**
- The Last Week sheet said "Last Week · Week of Jan 18 · 0 done · 5 carried over", with Rent and coffee offering **Go** and **Drop** (`10a-1-feb1-open`).
- The Family card shows "Rent · **Today · monthly**" in green (`10b-2-family`). The drop-down says "2 due this week, soonest first: Rent, Family · today · every month; Take out the trash, Family · tomorrow" (`10b-3-dropdown-dates`).
- On the closed board, Rent is just a small line with a calendar icon (`10b-1-board`).
- I noticed nothing new on the screen as a whole.

## 3. Translation table

| Apple Reminders | Tasquel |
|---|---|
| Lists (Family, Groceries, Errands) | Category cards (Edit ▸ + ▸ Create New Category), icon but no colour |
| New Reminder, Return for the next | Add Task in an open card, Return for the next (same feel) |
| Natural-language date ("Thursday 3:40 PM") | Smart Add sparkles: day yes, time no (left in the name) |
| Due date | "Add a date" = the task's last day ("Until…") |
| Due time | **missing** |
| Alert at a time, Early Reminder | **missing**; only one global "9 AM the day before a date" |
| Repeat weekly | Repeating mode plus a day (Smart Add "every Tuesday") |
| Repeat monthly | Date plus Repeat Every Month (Smart Add offers "Set Date") |
| Flag | Pin (card edit ▸ pin, at most 2 per card): partial |
| Flagged / Today / Scheduled lists | Days drop-down (Dates "due this week", Later): partial, week-scoped |
| Search | **missing** |
| Drag a reminder to another list | **missing** (copy the name, paste, delete) |
| Show completed, untick to reuse | Past weeks are view only; Repeating mode does it from then on; converting is per item |
| Clear completed | Automatic: checked tasks stay in their week |
| Shared list with spouse | **missing** (Help: "Tasquel doesn't share or sync") |
| Siri | Not seen (not testable here) |
| Undo | Undo toast after a delete |
| Subtasks | "Add sub-task" + |

## 4. What I'd miss from Apple Reminders, ranked
1. An alert at a time, and an early reminder. **Dealbreaker.** The dentist at 3:40 can't ping me at 3:10.
2. A Groceries list shared with my spouse. **Dealbreaker for groceries.**
3. Search. *Annoying.*
4. Moving a task to another list. *Annoying.*
5. Unticking last week's list to reuse it. *Annoying.* It's fixed once everything is Repeating, but getting there was painful.
6. Flagged, Today and Scheduled lists across all lists. *Nice to have*; the drop-down covers part of it.
7. Siri while my hands are full. *Nice to have*; I didn't see it.

## 5. What Tasquel gives me that Reminders doesn't, ranked
1. **The Last Week sheet on the first open of a week:** done, carried and left behind, with Bring, Go and Drop. It caught the dentist I never ticked off.
2. **Carry Over by default, and Repeating on a day:** unfinished things don't vanish, and trash comes back unchecked every Tuesday.
3. **Smart Add that reads repeats:** "every Tuesday", and "Rent on the 1st of every month" became "Rent" monthly. The note "Tuesday had already gone by this week" was thoughtful.
4. **The whole family's week on one board,** with card previews.
5. **The "due this week, soonest first" drop-down.**

Honestly, none of these makes up for having no time alerts.

## 6. Ideas for the next update
- **A time and an alert on a dated task** (ties to 4.1, goal 2). Use the time Smart Add already sees: "3:40 PM?", as a chip like rent's "Set Date", with "Remind me 30 min before".
- **Choose the hour in Settings ▸ Reminders, and allow a same-day option** (4.1, goal 7). Also show whether notifications are actually allowed.
- **"Move to [card]" in the task's options popover,** or a drop onto a card (4.4, goal 5).
- **A search field at the top of the days drop-down** (4.3, goal 6).
- **"Bring all back unchecked" for a card in Last Week ▸ Done, or "Uncheck all"** (4.5, goal 8). Converting to Repeating from a past week should stay in that week, without a dialog per item.
- **Say when Smart Add drops part of what I typed.** "3:40 PM" and "night" were dropped without a word; a note like "No times: reminders come 9 AM the day before" would do.
- **A pinned mark in the closed card preview, and a Pinned tab in the drop-down** (4.6).

## 7. Anything that looked broken or wrong
1. **"Last Week" points at the wrong week after a skipped one.**
   - On Feb 1 the sheet was titled "Last Week · Week of Jan 18". But the week of Jan 25 exists, with the trash and rent in it (`10a-1-feb1-open`, `10c-1-week-jan25`, `10c-2-week-jan25-family`).
   - The missed trash night (Tue Jan 26) is reported nowhere.
   - Medium-high confidence it's the app. It may be intended as "the last week you used", but it reads as wrong.
2. **The "Add Category" + is hidden from accessibility by "Done Editing".** In edit mode the + (x 246–298) sits inside Done Editing's frame (x 246–382). XCUITest says the + isn't hittable every time; a coordinate tap works (`01c-edit.txt`). Likely a VoiceOver touch problem. Medium confidence.
3. **No notification permission prompt appeared at any point:** not when setting dates, not when turning Expiration Reminders off and on (`07c`). The simulator may already have allowed it. Low confidence.
4. **After the "Added to next week" dialog the view stays on next week,** and my next item (rent) went into next week's card. My test never tapped OK, so partly test-driven. Low-medium confidence.
5. **A dentist with only a day (Thu) is listed as due ("Family · tomorrow"),** but Settings says reminders need a calendar date. It's unclear whether a day-only task notifies. Ambiguity, not a proven bug.
6. **The pin isn't shown in the closed card preview** (`06b-1`). Cosmetic.
7. **Not the app:** a stray task "T" came from my test pressing the field during the keyboard animation (`05g-2`). I deleted it.

## 8. Verdict
I wouldn't switch. My one test was "will it tell me when it's due, at the time it's due?", and it can't: there are no times, and the only alert is 9 AM the day before.
- I might keep Tasquel next to Reminders for weekly chores and the Monday review.
- Appointments and the shared grocery list stay in Reminders.
- After a week I'd probably have drifted back, because every timed thing needs Reminders anyway.
- What would send me back is the first missed appointment.

## 9. Test file
`/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-12-01/Jordan/project/TasquelUITests/SwitcherTests.swift`

## 10. Over the weeks

**Monday Jan 18**
- **Expected:** trash for Tuesday, and last week's list with coffee and cereal open.
- **Found:**
  - The Last Week sheet opened by itself; the dentist was "ran out Jan 14" with Bring (`08a-1`).
  - Trash was there for Tue, and Rent showed "in 2 weeks" (`08c-2`).
  - Groceries showed only coffee and cereal; the bought items stayed checked in last week, which is view only (`08c-3`, `08e-2`).
- **What it did while I was away:** it carried over what was unfinished, left the One-Time dentist behind, and put the Repeating trash in place. That makes sense, but rebuilding the grocery list didn't.

**Monday Feb 1**
- **Expected:** rent in front of me, and maybe a note about the week I skipped.
- **Found:**
  - The sheet said "Week of Jan 18 · 5 carried over", and Rent had Go and Drop (`10a-1`).
  - Rent shows "Today · monthly" in green inside Family (`10b-2`), and the drop-down lists it first (`10b-3`).
  - Groceries came back 0/12 unticked, so the Repeating conversion paid off (`10b-1`).
  - The skipped week of Jan 25 had been filled in and is view only (`10c-1`). Nothing said the trash was missed that Tuesday.
- **Overall:** rent is there if I open the app. Whether it pinged me at 9 AM on Jan 31 couldn't be seen in the simulator.
