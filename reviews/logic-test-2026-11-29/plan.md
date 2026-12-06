# Tasquel 1.2 logic test: plan (2026-11-29)

**Why:** 1.2 (16) was approved on 2026-11-29. The question is whether anything in it is bad enough to need a 1.2.1. The 2026-11-14 logic test covered 1.1. No logic test has covered 1.2's new rules, which are the riskiest part of the release.

**Build:** `release-1.2` at 8fd396f, which is build 16 as approved. The live version is `release-1.1.1` (62bd333). The diff is `changes-since-release-1.1.1.diff`, covering app code, tests, CLAUDE.md and docs.

## Seams (Phase 1)
- **Store:** `ChecklistStore(directory:defaults:now:calendar:)`, as the project's tests make it, with `TestClock` from TasquelTests.swift. `linkNamer` stays nil, so the store never goes online.
- **What the app does on its own** (ContentView):
  - Coming back after more than 15 minutes away, or on a new week: `navigateToDate(today)`. That creates the week, catches saved weeks up, places dates that repeat (`placeNextDates`) and removes tasks that ran out.
  - Then, on a new week's first open, `takeRollUpForNewWeek()`, which opens Last Week by itself.
  - At midnight while the app is open: `handleDayChange`, which also navigates.
  - At launch: the same roll-up step. On a first launch the welcome shows, so Last Week doesn't open.
- **The harness's versions:** `pass(days:hour:)`, `comeBack()`, `fly(to:)` and `relaunch()` do exactly those steps.
- **The add row** (TaskRowCard, UI code, private):
  - `pressReturn` copies `submitTyped`.
  - `addTyped` copies `addTask`, with what's picked in the options popup.
  - `smartAdd` copies `smartAdd` plus `finishSmartAdd`, with nothing picked and the rules only.
  - A task that goes into another week takes the screen there (`handOver`).
  - **Not copied:** the row keeps a picked type and mode for the card's next tasks while the app is open (`newTaskTypes`/`newTaskModes`). Testers pass picks each time.
- **Real-clock and locale reads outside the seam:**
  - `Week.displayTitle(now: Date())` (Models.swift:1284) and `handOverMessage(now: Date())`: UI words only.
  - `TypedDate.find(locale: .current, region: Locale.current.region)`: which holidays exist and how dates are read follow the simulator's region and language.
  - `AppleIntelligenceTaskParser`'s language.
  - DemoData's `-demoToday`.
  - The store's init defaults (`Date()`, `.current`), which the harness replaces.

## Invariants (Phase 2), checked by `check(step)` after every step
On every saved week, the viewed week and the page beside it (`previewWeek`), unless noted:
1. **Identity:** no two tasks or cards share an ID in a week, and a built page never takes a saved week's ID. (Models: `id`; the 2026-11-14 test.)
2. **One copy a week:** never two tasks of one task line in a week. (TaskLines.swift: "one rule for whether a week already has a task"; 1.2 step 1.)
3. **Caps:** at most two pinned tasks a card, in current and later weeks (`Category.maxPinnedTasks`). Card pins have had no cap since 2026-11-19.
4. **Nothing past its last day:** in current and later weeks, no task dated before its week. A task that ran out this week stays until the week ends, and an unpaid bill (`isPastDue`) stays until paid. (`expiryCutoff`, 1.2: "Past its date in the current week it stays, ran out, until the week ends.")
5. **Dates that repeat:**
   - (a) A repeat is on a single date, never a whole week (`dateRepeat`: "only with a date").
   - (b) In any saved week, nothing still repeats from a date before today: once the date has gone by, the next one is placed and this one stops repeating (`placeNextDates`).
6. **One next one:** for a card name and a task name, the tasks still repeating by date are all one line (`placeNextDates`: "one next one").
7. **Carry over:** each unfinished carry-over task (not a goal) in the latest saved week before this one, in a card that comes along, is in this week or was moved to a later week by its date. The exceptions: it was dropped or deleted here, a namesake took its place, or its card isn't here. An unpaid bill is Carry Over (`markUnpaidBills`).
8. **Last Week** (`weekRollUp`):
   - What it calls carried over is here and not done.
   - What it calls left behind isn't here, and wasn't checked off.
   - What it calls done is done.
   - Nothing is both done and left behind.
9. **The week's drop-down** (`weekOverview`, `comingUp`):
   - Each group lists tasks of the week on screen that are still to do, each once.
   - Later lists tasks still to do that are dated after that week. Each line-and-date appears once, and a date that repeats appears once.
10. **Reminders** (`expiryReminders`):
    - Each is listed once.
    - None is in the past.
    - None is for a task checked off in the week its reminder comes. (The 2026-11-14 bugs.)
11. **Goals:** no amount below zero.

Plus `checkSurvivesRelaunch(step)`:
- The data loads.
- The week start is the same.
- The saved weeks are the same. A later week that was only paged to and never saved isn't kept, as built.
- Reminders, the weeks Last Week covers, Last Week itself and this week's drop-down are the same.

**Dropped since the 2026-11-14 harness:**
- The card pin cap, removed on purpose 2026-11-19.
- The current week's expiry cutoff at today. 1.2 keeps a task that ran out until its week ends.
- The duplicate-mark check. Marks are worked out from the tasks every time (`duplicateTaskIDs`, now by day and link), so the check could only repeat the code.

**Proof:** fresh data, demo data (and the same data 7 and 37 days on), and an ordinary month and a year of a card with Return, Smart Add, Set Date, a monthly bill, a link, a date and a pin. Every invariant passes there. Each of 1–7, 11 and the relaunch check fails once when its state is broken on purpose. 8–10 check the store's computed output and can't be broken without changing app code; they're proven only to pass.

## Features in play
**New or changed in 1.2:**
- **N1 Links:** a link alone or with words; several links make a list; page names; copies keep links; duplicates count the link; a link carries over.
- **N2 Dates that repeat:** Every Month, Every Year, Every 2 Weeks.
  - `placeNextDates`, and the day of the month (`dateRepeatDay`: the 31st falls on Apr 30).
  - Bills stay until paid (`isPastDue`): carried, late. Reminders say "due".
- **N3 Carry Over by default:**
  - A This week only card makes new tasks One-Time.
  - A date after this week with no mode picked makes the task One-Time, in its date's week.
  - Lists and links carry over.
- **N4 Ran out:** a dated task past its date stays, ran out, until the week ends. Last Week then lists it, and Bring brings it without the date.
- **N5 Last Week:**
  - Done, Carried Over (Drop = delete) and Left Behind (Bring = `bringIntoCurrentWeek`, Carry Over).
  - After a gap it covers every week since the app was last opened.
  - It opens once per new week.
- **N6 The drop-down:** Dates, Goals, One-Time, Carry Over, and Later (`comingUp`).
- **N7 Smart Add dates:**
  - Dates said from today ("next Thursday", "in two weeks", "by Friday", "every other Tuesday").
  - Written dates, offered on the task's line until Set Date or ✕, including holidays and "the 20th".
  - A day gone by sends the task into next week, and the screen follows.
  - Return on a line with a day or date runs Smart Add.
- **N8 Goals:**
  - Week and Day goals, named days, limits and typed amounts.
  - Amounts keep their dates across a week-start change (`goalOffWeekProgress`).
- **N9 Repeating lists keep their checks** (`checksChangedHere`, `followingRepeating`).
- **N10 Swipe to delete and Undo** (`deleteTask`, `undoLastDelete`).
- **N11 Copies across weeks:** one rule (TaskLines), syncing with saved later weeks, and edits in a later week's copy.

**Older features they touch:**
- **O1** Week start Monday/Sunday
- **O2** This week only cards
- **O3** Pins
- **O4** Duplicates and Keep Both
- **O5** Renaming copies (`hasOwnTitle`)
- **O6** Expiry reminders
- **O7** Time zones
- **O8** Deleting a card and bringing it back (Saved Categories)
- **O9** DST and the year end

## Personas and scenarios (Phase 3)

| Tester | Persona | Scenarios (cells) |
|---|---|---|
| **Rosa** | runs a household's bills and dates; mid-November 2099 to February 2100 | R1 bills set up and lived through a month: on the 1st, "the 15th", the 31st, a yearly one, a link, reminders (N2×N7, N2×N1, N2×O6, N2×N4). R2 a missed bill and Last Week: Drop by mistake, Undo, Bring (N2×N5, N5×N10, N2×N11). R3 planning ahead into January, a This week only hosting card, an edit in a saved later week, then the original changed (N2×O2, N11, N7 deadlines). R4 two weeks away across the year end (gap×N2×N5×N6, O9). R5 Sunday weeks with a past-due bill, then back (O1×N2). R6 the same bill typed twice, and a later occurrence deleted (O4×N2, N10×N2) |
| **Theo** | freelance designer living in links and typed deadlines; June to July 2099, with a trip to London | T1 links: alone, with words, a list of links, a copy renamed, pins (N1×N3, N1×N11, N1×O4, O3). T2 typed deadlines that run out (N7×N3, N7×N4, N4×N5, N7×N6). T3 a This week only launch card, then turned off (O2×N3×N7×N1). T4 planning ahead into saved later weeks, a swipe-delete there, Undo after another change (N11×N10×N7). T5 London and back across Monday midnight (O7×N5×N7×O6). T6 Drop and Bring after a busy week, then a relaunch (N5×N11×N10) |
| **Grace** | night-shift nurse keeping goals and a standing grocery list; March to April 2099, across DST (Sun Mar 8, 2099) | G1 Day goals, limits and a weekly goal logged at night across the DST Sunday (N8×O9, N8×N5). G2 a repeating grocery list that keeps its checks, with a later week saved ahead (N9×N11, N9×N5). G3 Sunday weeks mid-month with logged amounts and a carry-over task with a day, then back (O1×N8×N3). G4 three weeks' leave across a month end, with a month's goal, a yearly date and repeating goals (gap×N8×N2×N5×N6). G5 a This week only shift card with goals and lists, then turned off (O2×N8×N3). G6 Undo after swipe-deleting a logged goal and a later week's list (N10×N8×N11) |

**Covered across the panel:**
- a settings change midway (R5, G3);
- a long gap (R4, G4);
- planning ahead before a gap (R3, T4);
- a mistake and its undo (R2, T4, G6);
- an edit in a saved later week (R3, T4, G2);
- DST (G1) and the year end (R4);
- the same name twice (R6, T1);
- a relaunch at the end of every scenario.

**Matrix cells left out:**
- N1×N8 (a goal with a link);
- O8 (a card deleted and brought back) with anything new;
- O7 with N8.
