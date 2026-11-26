# Switcher study report: Jordan (from Apple Reminders), Tasquel 1.2 release build

Evidence folder: `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-26-release/Jordan/shots`. Each file name below is `<name>.png` plus `<name>.txt` (the accessibility tree). Shrunk copies are in `shots/small/`. I made 19 test runs. One run (`test08_groceries`) went over the 5-minute limit because of "App animations complete notification not received". That's the known slow-Mac trap, not the app; its screenshot was already saved.

## 1. First impressions (first minute)
- **The tour** (00-first-launch, 00-tour-1…4): I swiped through it. It called itself "Your weekly task planner that keeps you on track" and said "For each task, you choose what happens when the week ends: it stays behind, it carries over if it's unfinished, or it comes back every week." On the last page I skipped "Turn On Calendar Events".
- **What I thought it was:** a weekly whiteboard, not a reminders app. The main screen (00-main) shows "Week of Dec 7", a strip of days (7, 8, **9th**, 10–13), and cards for Errands, Work, Fitness, Study and Appointments.
- **Familiar:** the cards look like my Reminders lists.
- **Foreign:**
  - The cards don't match my life: no Family, Home or Groceries, and I have no use for Work, Fitness or Study.
  - There's no Today, Scheduled or Flagged at the top.
  - I didn't see a time or a bell anywhere.
  - Everything is framed around "this week" rather than "when it's due".
- **First worry:** "Where do my alerts go?"

## 2. Per goal

**1. Trash every Tuesday: done easily.** (01a–01h)
- In Errands I tapped "Add task" and typed the name. The icons at the end of the row ("New task options: Checkbox, Carry Over") opened a popover with TYPE, AFTER THIS WEEK and DAY sections.
- I tapped Repeating, then T. It showed "Weekly" and the hint "Comes back every Tuesday, unchecked", which is exactly what I wanted.
- After Add Task, the app jumped me to "Week of Dec 14" with a dialog: "Added to next week / Tuesday had already gone by this week." with "OK" and "Back to This Week" (01g). It was clear, if a little abrupt.

**2. Dentist Thursday 3 PM with a reminder: Thursday done; the time and the alert are not possible in Tasquel. Needed Help (#1).**
- I typed "Dentist Thursday 3 PM" in Appointments (02b). The options popover had no time (02c).
- I tapped the sparkles ("Smart Add"). It added the task as Thursday, **one-time**: "Added Dentist Thursday 3 PM · one-time" (02d). "3 PM" stayed in the name only.
- I looked for a time or an alert in four places:
  - the task options (02f);
  - "Change day of…", which opens the same popover (02g);
  - holding the task: nothing happened (02h);
  - tapping the name: it only renames (02i).
- The calendar icon in the day row says "Until … Pick the task's last day", with Repeat and Never, and no time (02j).
- Settings ▸ Reminders: "Expiration Reminders – A notification at 9 AM the day before a task's date, its last day…" (02l).
- **Help #1** (Settings ▸ How to Use Tasquel ▸ Q&A, 02o-help…02o-help-6): "Is a date a deadline? … A reminder comes at 9 AM the day before." It answered me, but the answer was "you can't".
- I settled for setting the date to Thu Dec 10 (02p–02r): "Until Thu, Dec 10, then it's left behind". That means a 9 AM reminder on Wednesday, today, which is useless for a 3 PM appointment.

**3. Passport by Dec 26 with a reminder: done with trouble.** (03a–03g)
- I typed "Renew passport by Dec 26" and pressed Return.
- The note said "Added Renew passport by Dec 26 · carry over", but the date was **only offered**: "Due Sat, Dec 26?" with "Set Date" and ✕ (03b). I nearly missed it, because the note made it look done. Help had told me "Return reads a day or a date too".
- After I tapped Set Date: "Renew passport / Dec 26 · in 2 weeks", and the options say "Carries over until Sat, Dec 26" (03f, 03g).
- The only reminder is 9 AM on **Dec 25, Christmas morning**, and I can't choose "a week before".

**4. Family card, party with steps, two chores: done easily.** (04a–04k)
- Edit (bottom) ▸ "+" ("Add Category") ▸ "Create New Category" ▸ "Category name", with "Just this week" off ▸ "Add Category". It confirmed "Added Family · add another, or tap ✓" (04e).
- Closing the sheet wasn't obvious: the ✓ at the top right is the way out.
- Sub-tasks via "+" ("Add sub-task to Plan Ava's party") felt very natural (04i, 04j). The chores went in by pressing Return after each (04k).

**5. Flag "Sign permission slip": done with trouble, using a substitute. Help #2 didn't answer.**
- I looked in five places:
  - the task options (05b): no flag;
  - holding the task (05c): nothing;
  - swiping right (05d): **this moved the whole board to "Week of Nov 30 – No Categories"** (see collisions);
  - swiping left (05h): only a red Delete;
  - **Help #2** (Tasks tab, 05k-help-tasks…-3): nothing about flags, importance or pins.
- I finally found it in the card's pencil ("Edit Family"): every task has "Pin … to the top" (05i). After pinning, the slip sits at the top with an orange pin (05m). That's close enough, but nothing shows it's *important* anywhere else.

**6. Today, and this week by day: done with trouble.**
- Tapping the day strip opens a drop-down (06b-week-dropdown) with tabs "Dates | Goals | One-Time | Carry Over | Later".
- "1 due this week, soonest first: Dentist Thursday 3 PM · Appointments · tomorrow". Carry Over lists 5 tasks (06b-week-CarryOver). Later lists the passport "Sat, Dec 26 · in 2 weeks" (06b-week-Later).
- **There's no Today list.** The undated Family chores never show as "today".
- The "Go to week" calendar (06d) marks the 10th, 15th, 22nd and 26th with circles, which is the nearest thing to Reminders' Scheduled.

**7. School link: done easily.** (07a–07c)
- I typed "Swim lessons sign-up https://www.example.org/swim-signup" and pressed Return. It became "Swim lessons sign-up" with a purple link button, in Family. I didn't tap the link button.

**8. Groceries, six items, then remove two: done easily.** (08a–08e)
- I learned the pattern "Groceries: milk, eggs" from Help, typed "Groceries: milk, eggs, bread, apples, cereal, juice" and tapped the sparkles. It made a Groceries list with six items.
- Swipe left ▸ red trash ▸ "Deleted 'juice'" with Undo. That's fast and like Reminders.

**9. Monday Dec 14: as I expected.**
- What I expected: the party and chores still in Family, the trash on Tuesday, the dentist gone, the passport still there, and some word about last week.
- What I found (09a): a "Last Week" sheet: "0 done · 7 carried over · 1 left behind". Left Behind showed "Dentist Thursday 3 PM – ran out Dec 10", with "Bring".
- In Errands (09e): "Take out the trash – Tue", "Renew passport – Dec 26 · in 12 days", and Groceries with its 4 items.
- Family (09f): everything carried over, with the pinned slip still on top and the link kept.
- The drop-down (09g): "Take out the trash · tomorrow", plus a "Last Week" button to see the summary again.
- **This is the app's best moment: the family stuff stayed put.**

**10. Christmas week, Tuesday Dec 22: the passport is still in front of me.**
- Errands (10d): "Renew passport – Sat" and "Take out the trash – Today". The drop-down Dates tab (10e): "2 due this week: Take out the trash · today; Renew passport · Saturday".
- New on screen: the logo wears **string lights** (10-logo.png). There was a Last Week sheet for Dec 14: "0 done · 7 carried over", "Nothing left behind" (10a, 10b-lastweek-*).
- **The passport gets no urgency colour 4 days out**: it's green "Sat", like everything else.

## 3. Over the weeks, and collisions
- **Dec 14:** everything stayed put, exactly as I'd hoped (09a–09h). The one-time dentist left the board for "Left Behind" (I hadn't ticked it).
- **Dec 22:** the same again (10a–10e).

Collisions and disagreements:
1. **Swiping a task row to the right changes the whole week.** Swiping right on "Sign permission slip" took me to "Week of Nov 30 – No Categories / Nothing was planned this week." (05d). Swiping left on the same row gives Delete, so I expected the row to react, not the screen. Relaunching returned to this week (05g). Fairly sure it's the app (XCUITest's `swipeRight` started on the row's text).
2. **Smart Add quietly chose One-Time.** "Dentist Thursday 3 PM" became one-time (02d) without my picking it. With the date set it said "Until Thu, Dec 10, then it's left behind" (02q). So an unticked appointment disappears from the board next week (09a). Coming from Reminders, where it would stay overdue, this surprised me. Sure it's the app.
3. **A missed repeating task vanishes silently.** I never ticked the Dec 15 trash. On Dec 22 the Last Week sheet says "0 done · 7 carried over" and "Nothing left behind" (10a, 10b-lastweek-LeftBehind, 10b-lastweek-Done). The missed trash isn't mentioned anywhere; it's just "Today" again. Sure it's the app's design.
4. **The "Added" note vs the date.** On Return, the note "Added Renew passport by Dec 26 · carry over" looked final, but the date was still only a question ("Due Sat, Dec 26?", 03b). The offer did survive a relaunch (03e). Help says both "Return reads a day or a date too" and, elsewhere, "its line offers the date … until you tap Set Date". Sure it's the app.
5. **Two parts disagree about the season.** In Christmas week the logo has string lights (10-logo.png), but Settings says "Seasonal, now Fall" (10f-settings.txt; it also said Fall on Dec 9). Low confidence: the season label may read the Mac's real date (Nov 26) rather than the app's test clock.
6. **The passport shows in two tabs** of the drop-down: Carry Over and Later (06b-week-CarryOver, 06b-week-Later). Minor, not wrong.
7. **A pin under the bottom bar.** My first tap on the last row's pin, which sat under the floating bottom bar, landed on the bar instead and opened the board's edit mode. Low confidence: likely XCUITest tapping under an overlay. The screenshot was overwritten by the retry; the retry after scrolling worked (05l-before-pin, 05m).

## 4. Translation table
| Apple Reminders | Tasquel |
|---|---|
| Lists (Family, Errands) | Category cards (Edit ▸ + ▸ Create New Category) |
| Groceries list | A List task inside a card (Smart Add "Groceries: …"), or a card |
| Reminder at a time (3 PM) | **missing**; the time stays only in the name |
| Alert before (at 2 PM) | **missing**; only a global "Expiration Reminders" at 9 AM the day before a date |
| Due date | A date = "the task's last day" (calendar in options): "Dec 26 · in 2 weeks" |
| Repeat weekly | Repeating + day: "Comes back every Tuesday, unchecked" |
| Flag | **missing**; closest is "Pin … to the top" in the card's pencil mode |
| Today view | Partial: "Today" tag on a task, drop-down Dates tab ("today/tomorrow") |
| Scheduled view | Drop-down Later tab + the "Go to week" calendar circles |
| Subtasks | Sub-tasks via "+" (very good) |
| URL field | A link pasted in the name: purple link button |
| Swipe to delete | Swipe left ▸ trash, Undo |
| Overdue (red, stays) | "ran out" ▸ Left Behind with "Bring" (one-time); missed repeats vanish |
| Natural language entry | Smart Add (sparkles), and Return reads days/dates |
| Siri | not seen |
| Shared list with spouse | **missing** (Help: "Tasquel doesn't share or sync them") |

## 5. What I'd miss from Apple Reminders (ranked)
1. **Time-of-day alerts per task** ("Dentist 3 PM, alert at 2"): *dealbreaker*.
2. **Shared Groceries with my spouse:** *dealbreaker* for groceries; I'd keep Reminders for that list.
3. **Choosing how early a dated reminder comes:** the passport alert lands at 9 AM on Christmas Day. *Annoying.*
4. **Overdue things staying in front of me:** the left-behind dentist, and the missed trash not mentioned. *Annoying.*
5. **Flags and a Flagged view:** the pin is hidden in edit mode. *Annoying.*
6. **Siri adding hands-free:** *annoying.*
7. **A real Today list:** *nice to have*, because the drop-down nearly does it.

## 6. What Tasquel gives me that Reminders doesn't (ranked)
1. **The whole family week on one board,** with unfinished things carrying over by default. On Monday and in Christmas week everything was still there (09e, 09f, 10d). This is real value for "stays put".
2. **The Last Week summary** (done / carried over / left behind, with Bring): good for a Monday reset.
3. **"Due this week, soonest first"** with today/tomorrow, plus the Later tab.
4. **Smart Add lists** ("Groceries: milk, eggs…" became six items at once).
5. Sub-tasks that are quick to add.
6. The "Go to week" calendar with circles on dated days.

The link button and the string-lights logo are pleasant but small.

## 7. Ideas for the next update
1. An optional time and alert per task, e.g. "3 PM, remind me at 2" (goal 2; miss #1).
2. A lead-time choice for dated reminders (1 day, 3 days, 1 week), at a time I pick (goal 3, Christmas morning; miss #3).
3. Ask for notification permission when the first date is set, and show a bell on tasks that will alert (see item 8 below).
4. Keep unticked dated or one-time tasks on the board as "overdue" until I dismiss them. Mention missed repeats in Last Week, e.g. "Trash: missed Tue" (collisions 2 and 3; miss #4).
5. Put Pin (or "Important") in the task options popover, where I looked first, and add an Important tab to the drop-down (goal 5; miss #5).
6. A Today tab in the drop-down: today's dated tasks plus undated carry-overs (goal 6).
7. Give the right-swipe on a row its own action, such as Pin, instead of changing the week (collision 1).
8. When Return finds "by Dec 26", say "date not set yet" in the Added note, or just set it (collision 4).
9. Shared lists, even if paid, for Groceries (miss #2).
10. Starter cards for a family (Family, Home, Groceries), and an easy way to drop the empty Work, Fitness and Study cards (first impressions; 11b-all-open-2 shows three empty cards taking space).

## 8. Anything else that looked broken or wrong
- **No notification permission was ever asked (medium confidence).**
  - What I did: I set dates on two tasks with "Expiration Reminders" on.
  - What I saw: no system alert in any run. My `allowSystemAlert()` found no "Allow" button in the date-setting runs (run logs for `test03`/`test04`).
  - What the simulator shows: Tasquel is not in its notification registry (`~/Library/Developer/CoreSimulator/Devices/6407327D-…/data/Library/BulletinBoard/VersionedSectionInfo.plist` has no entry).
  - Why it matters: if this holds on a phone, the 9 AM reminders can never arrive, which is the one thing I'm judging the app by.
  - My test couldn't find "Notifications" in the iOS Settings app to confirm.
- **Red dots before every task on the closed cards** (06a-board, 10c-board) are never explained. I read them as "late". Sure it's the app; design question.
- **The passport has no urgency colour** 4 days before its date ("Sat" in green, 10d).
- "Seasonal, now Fall" on Dec 22: see collision 5, low confidence.
- Small things I'm not sure about: the last tour page has no Skip; the first keyboard tip "slide to type" overlapped the card (01c), but that's iOS.

## 9. Verdict
**Would I switch?** Only partly. For the family's weekly chores and plans, yes: Tasquel kept everything put across three weeks without babysitting, and the Monday summary is nice.

**Would I still use it after a week?** Probably, as the family whiteboard.

**What sends me back to Reminders:**
- anything with a time ("Dentist 3 PM, alert at 2");
- anything my spouse needs to see (Groceries).

Tasquel doesn't do either, and the only reminder it has, 9 AM the day before, may not even reach me (I never saw a permission prompt). By my own test, "come up when it's due", it fails today. By "stay put", it passes well.

## 10. Test file
`/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-26-release/Jordan/project/TasquelUITests/SwitcherTests.swift`
