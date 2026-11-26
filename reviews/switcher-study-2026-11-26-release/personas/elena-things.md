# Switcher study report: Elena (Things 3 → Tasquel 1.2)

All evidence is in `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-26-release/Elena/shots/` as `<name>.png` plus `<name>.txt`. Help's full text is in `17-help-text.txt`. I did about 36 runs, and the simulator is back on light appearance.

## 1. First impressions (the first minute)
- **The tour, all 5 pages read:** "Welcome to Tasquel / Your weekly task planner…", "Three Kinds of Task", "You Decide What Happens Next", "Organized by Category", "Your Calendar, Alongside" (`01a-tour-p1`…`p5`).
- **What I think it is:** a weekly board. Each area is a card (Errands, Work, Fitness, Study, Appointments), sitting under "Week of Dec 7" with a strip of days and ‹ › week arrows (`01b-main`).
- **Familiar from Things 3:** areas become cards, and the look is clean.
- **Foreign:**
  - Everything lives inside a week.
  - There's no Today, Upcoming, Anytime, Someday or Logbook in a sidebar.
  - Tasks have a "mode" for what happens when the week ends (One-Time / Carry Over / Repeating).
- My guess before trying anything: this is a weekly checklist, not a project manager. My question was whether deadlines survive the week boundary.

## 2. Per goal

**1. Areas: done easily.**
- **Steps:** Edit ▸ Add Category ▸ Create New Category ▸ type the name ▸ tap "Icon: Folder" ▸ pick from a menu (Folder, Star, Heart, Home, Shopping, Work, Exercise, Reading, Art, … Ideas, Sparkles, "Choose Emoji…") ▸ "Add Category".
- I chose Clients = Art, Home = Home, Health = Heart.
- A nice hint after each one: "Added Health · add another, or tap ✓".
- I deleted the 5 starter categories. Each asked "Delete Errands? This removes the category and its tasks from this week and later weeks. Past weeks keep their history…", followed by the toast "Deleted "Appointments" Undo".
- **Misses:**
  - There is no person or people icon for Clients.
  - With the keyboard up, the icon menu shows only about 9 rows. Ideas sat below the fold, and my first Someday card got the wrong icon (my test's scroll; fixed later through the card's pencil).
- Evidence: `02b-add`, `03c-create-new`, `04b-icon-picker`, `05a-clients-art`, `05e-sheet-after-three`, `06b-delete-errands`, `06d-main-my-areas`, `20b-someday-new-menu`, `26b-someday-icon`.

**2. Project with 3 steps: done, small trouble.**
- Open Clients ▸ "Add Task" ▸ type the name ▸ the "New task options: Checkbox, Carry Over" button.
- That opens a popover:
  - TYPE: Checkbox / Goal / List
  - AFTER THIS WEEK: One-Time / Carry Over / Repeating
  - DAY: Any M T W T F S S, plus a calendar
- I chose List ▸ Add Task, then typed the steps into "Add Item".
- A project is just a list row inside a card: no project page, headings or notes.
- Right after, the add row read "Add List" instead of "Add Task": the type stuck (`09b-after-add`).
- Evidence: `07c-typed`, `08a-task-options`, `09b-after-add`, `11d-project-done`.

**3. Deadlines: done easily.**
- Task options ▸ calendar "Add a date" opens a picker titled "Until", with "Pick the task's last day" ▸ Fri 18 ▸ Set.
- The caption became "Carries over until Fri, Dec 18", and the row shows "Dec 18 · in 9 days" (`12b-date-picker`, `13b-options-after-set`, `13c-project-with-date`).
- For the invoice I typed "Send Acme invoice by the 31st" and tapped the sparkles:
  - toast "Added Send Acme invoice by the 31st · carry over";
  - chip "Due Thu, Dec 31? [Set Date] ×";
  - Set Date cleaned the title and showed "Dec 31 · in 3 weeks" (`13e-smart-add-result`, `14b-invoice-dated`).
- **Misled:** "Until", VoiceOver's value "expires in 9 days", and "Expiration Reminders" in Settings. In Things 3 a deadline is *due*; it doesn't *expire*. That wording was my first warning.

**4. Plan today: done with trouble; needed Help, which partly answered.**
- **Tries that failed:**
  - Tapping the day strip opens a drop-down (Dates / Goals / One-Time / Carry Over / Later, "Nothing due this week") (`14c`, `15a-dropdown-CarryOver`, `15a-dropdown-Later`).
  - Tapping or holding "9th" did nothing (`15c`, `15d`).
- **Help, opened once:** Settings ▸ "How to Use Tasquel". It has no "today" question; "What's due this week?" explains the drop-down.
- **What worked:**
  - DAY = W on the project shows "Today" (`18b`).
  - "Yoga class today" and "Buy printer ink wed" + Return became tasks marked "today".
  - The Dates tab then listed "3 due this week, soonest first … today" (`18f-dates-today`).
- **The catch:** giving the project a day silently removed its Dec 18 deadline (see C1).
- **Not possible:** a Today list kept separate from deadlines, and This Evening.

**5. Someday: needed Help, answered.**
- Help: "Is there a Someday list? Make a card for it, like Ideas or Someday, and add each idea as Carry Over".
- I made a Someday card with the lightbulb and added "Learn ceramics".
- But it sits on this week's board every week, which isn't "not this week" (`20c`, `20d`, `26b`).

**6. Tomorrow / next week: done, with surprises.**
- "Email Acme feedback tomorrow" became "Email Acme feedback", "Thu", with the toast "Added Email Acme feedback · one-time". The default was Carry Over (`20e`, `20g`).
- "Portfolio refresh next week" became "Next week", with the toast "Added Portfolio refresh · carry over · until the week of Dec 14 ends". It appears in *this* week's card right away (`20f`, `20g`).
- In the next-week view, the email isn't there (`20h-next-week`).

**7. Links: done easily.**
- The moodboard line became "Acme moodboard" with a purple Figma document button ("Open document, Figma").
- The two-link line became a List "Type refs" with items "Type one" and "Type two", each with a link button. The names come from the fake page-name lookup.
- Holding a link offers Copy Link / Edit Link / Remove Link.
- I expected one task holding two references; a list is fine.
- Evidence: `21b-type-refs`, `21c-clients-links`, `22a-link-menu`.

**8. Make it yours: done easily.**
- Settings ▸ Appearance: System, Light, Dark, "Seasonal, now Fall", Retro (green terminal with colour swatches).
- Dark is polished. Seasonal (leaves, warm paper) charmed me. Retro is fun but not me.
- System follows the phone's dark mode.
- The logo gets string lights in the Dec 14 week.
- Evidence: `24c-dark-main`, `24d-seasonal-main`, `24e-retro-settings`, `25b-retro-main`, `25c-retro-clients`, `25d-light-main`, `28a-dark-main`, `28b-dark-clients`, `31a-logo-crop` (in `small/`).

**9. Focus: done with trouble, partial.**
- **Tries:**
  - Settings ▸ Sort Cards (Manual / Recently Edited First / Least Recently Edited First), which isn't a focus tool (`27e`).
  - Edit ▸ "Pin Clients to the top" (`27d`).
  - Card pencil ▸ pin the two deadline tasks (orange pins) (`28c`, `28d`).
  - Folding lists ("0 of 3") (`28e`).
  - Closed cards preview 5 lines plus "+3 more" (`28f`).
  - Holding a card did nothing (`28g`).
- There's no way to hide a card or task for a while.
- The nearest thing to a focus view is the drop-down's Dates tab (`28h`).

**10. Later days: see section 3.**

## 3. Over the weeks, and collisions

**Monday 14, first open.**
- A "Last Week" sheet: "Last Week · Week of Dec 7", "3 done · 12 carried over · 1 left behind", with tabs Done / Goals / Carried Over / Left Behind.
- It opened on Left Behind: "Email Acme feedback [Bring]", with "Not done last week, and not in this one: One-Time tasks, and tasks whose date ran out…" (`30a`).
- On the next open it didn't show again (`31a`). I found it through the drop-down's "Last Week" button (`32a`, `32b`). Bring put the email into Clients as "Thu", Carry Over (`32c`, `32d`).
- **Logbook:** ‹ to the past week works. It's view-only, with finished tasks in green (`31f`, `31g`). The Done tab lists Buy printer ink, Groceries and Yoga class (`33f`).
- **Expected:** the project intact. **Found:** the checked "Wireframes" step was gone (C5).

**Saturday 19.**
- **Expected (from Things):** the project red and overdue, staying. **Found:**
  - "ran out Fri" in orange, still in the card;
  - VoiceOver: "ran out on Friday, December 18";
  - Dates tab: "Friday · ran out · 0 of 2" (`33b`, `33c`).
- The invoice is still coming: "Dec 31 · in 12 days"; Later shows "1 coming up" (`33d`).
- I looked ahead with › to the Week of Dec 21. The Acme project and "Portfolio refresh" are both **gone** from it (`33h`).
- Reopening the date shows "Until Fri, Dec 18, then it's left behind" (`34a`). Moving it to Dec 23 brings it back (`34c`, `34d`).
- Help had warned me on day 1 ("Is a date a deadline?"), so I wasn't surprised, only disappointed.

**Collisions (all very likely the app's behaviour, not my test code, unless noted):**
- **C1. Day and date share one slot.**
  - Choosing W replaced the Dec 18 date. The caption went from "Carries over until Fri, Dec 18" to "Moves to next week if unfinished", with no warning (`13b` → `18a`, `18b`).
  - Setting the date again removed "Today" (`19a` → `19b`, `19c`).
- **C2. A day word changes the mode.** "tomorrow", "today" and "wed" turned the Carry Over default into One-Time. The toast says "· one-time", but I missed it, and the email was left behind on Monday (`20e`, `30a`).
- **C3. "next week" is read as a last day.** "Portfolio refresh" shows now, and is absent from the Dec 21 week (`20f`, `33h`). To me, "next week" means *start* next week.
- **C4. Two meanings of overdue.**
  - A dated task "ran out" and is dropped.
  - A weekday task brought back shows "Thu · late" and keeps carrying (`33b`, `33h`).
  - So the more important deadline is the one that disappears.
- **C5. Carrying a list over drops its checked steps.** Wireframes was checked on Wednesday (`29a`) and gone on Monday (`31e`): progress went from "0 of 3" to "0 of 2". It isn't in Last Week's Done list either (`33f`).
- **C6. Mixed reference points in a past week.** Viewing Dec 7 from Dec 14, "Dec 18 · in 4 days" counts from today, while "Portfolio refresh · Next week" counts from the week being viewed, though it's this week now (`31g`). Medium confidence.
- **C7. Last Week shows once per week.** My test quit the app before I acted, so it partly comes from the test setup. It's reachable again from the drop-down. Low confidence.
- **C8. The new-task type sticks.** The row turned into "Add List" after I made a list (`09b`); after a relaunch it was "Add Task" again (`10a`). Medium confidence.

## 4. Translation table

| Things 3 | Tasquel |
|---|---|
| Areas | Category cards with an icon (Edit ▸ Add Category) |
| Projects | A List task inside a card; no page, headings or notes |
| Checklist steps | List items / "Add sub-task" |
| Today | Missing; closest is DAY = today ("Today") plus drop-down Dates ("due this week") |
| This Evening | Missing |
| Upcoming | Drop-down "Later", plus the › next-week view |
| Anytime | Carry Over with no date (the default) |
| Someday | Missing; Help says to make a "Someday" card (still visible every week) |
| Deadline | Date = "last day" ("Until"); left behind after its week ends; shares a slot with the day |
| When (start date) | DAY buttons / "tomorrow", conflated with the deadline |
| Logbook | ‹ past weeks (view only) plus the Last Week review |
| Repeat | Repeating (weekly); Every Month/Year in the date picker (not tried) |
| Reminders | Only "Expiration Reminders", 9 AM the day before |
| Notes | Not found (options popover, card pencil, hold row, swipe; `35a`, `35b`) |
| Links | A link in the title becomes a named button (Copy/Edit/Remove) |
| Search / Tags | Not found (no control on the board or in Settings) |
| Natural-language entry | Smart Add sparkles plus Return parsing |

## 5. What I'd miss from Things 3
1. **Deadlines that stay until done.** *Dealbreaker.*
2. **Separate When and Deadline** (C1–C3). *Dealbreaker-adjacent.*
3. **Today and This Evening.** *Annoying.*
4. **Notes on tasks.** *Annoying.*
5. **A Someday that's out of sight.** *Annoying.*
6. **Projects keeping their done steps and progress** (C5). *Annoying.*
7. **Project pages with headings.** *Nice to have.*
8. **Search and tags.** *Nice to have.*

## 6. What Tasquel gives me that Things 3 doesn't
1. **The looks.** Seasonal, the dark mode, the holiday logo and the progress rings. It genuinely feels good.
2. **The weekly board and the Last Week review** ("3 done · 12 carried over · 1 left behind" with Bring). That's a built-in weekly review.
3. **Links become named buttons**, and a line with several links becomes a reference list.
4. **The Set Date chip that tidies the title**, and Help that answers precisely (it even told me the bad news about dates).

Honestly, items 3 and 4 are small.

## 7. Ideas for the next update
- **Keep a dated task until it's checked.** Show it "late", as a weekday task or a monthly bill already does, or add "Keep until done" in the picker. *(Miss 1, C4)*
- **Allow a day and a last day together**, for example "Today · due Fri". *(Miss 2, C1)*
- **Treat "tomorrow" and "next week" as start days,** keep Carry Over, and hide the task until then. *(C2, C3)*
- **Tap a day in the strip to see that day's tasks:** a Today view where I first looked for one. *(Goal 4, `15c`)*
- **Keep checked steps** (greyed) in a carried-over list. *(C5)*
- **Add a notes field.** *(Miss 4)*
- **Let a card be parked or hidden until later.** *(Miss 5, goal 9)*
- **Say "Due" rather than "Until" or "expires".** *(Goal 3)*

## 8. Anything else that looked wrong
- **Two buttons both labelled "Done"** in the Last Week sheet: the ✓ and the Done tab. My test tapped the wrong one, and VoiceOver would read them alike. Medium confidence it's the app.
- **The icon menu is cut off by the keyboard** when creating a category; I needed a slow drag to reach Ideas. Low confidence: mostly my test.
- **"Seasonal, now Fall" on Dec 9,** while the logo shows string lights from Dec 14. Low.
- **Smart Add leaves "by the 31st" in the title** unless Set Date is tapped. Low: this is the simulator's stand-in.

## 9. Verdict
- I would not switch for client work.
- After a week I might keep it for Home and Health routines, and for how it looks.
- What sends me back: on Saturday the 19th, the unfinished Acme project wasn't in next week's board. Things 3 would have kept it in Today, red, until I finished it.

## 10. Test file
`/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-26-release/Elena/project/TasquelUITests/SwitcherTests.swift`
