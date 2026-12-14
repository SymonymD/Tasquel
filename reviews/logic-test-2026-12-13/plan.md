# Tasquel 1.3 logic test: plan (2026-12-13)

**Why:** JB asked to "run logic-gist" (no skill or mode of that name exists; read as /logic-test). Since the Dec 12 logic test's fixes (a05d0ce, 9d62b7b), release-1.3 gained the Dec 12 switcher study's picks and the Dec 13 changes: missed dates giving way, Skip on any date that repeats, the drop-down's Skipped with Bring Back, Every Week and Week Of, Set's and the add row's Hide Until, duplicates that tell dates and times apart, "is tomorrow" reminders, Return reading "days a week". This run centers on those, against the Dec 12 features and older rules.

**Build:** `release-1.3` at 07e3f59 (pushed; everything committed). Live version: 1.2 (`release-1.2`, 8fd396f). Diff given to testers: `changes-since-9d62b7b.diff` (app code since the Dec 12 logic test's fixes). Unit tests at 07e3f59 (this morning, from project memory): 1061 of 1063 pass (1 skipped, 1 known issue). Not re-run here.

## Seams (Phase 1)
- **Store:** `ChecklistStore(directory:defaults:now:calendar:)` with `TestClock` (`LogicPhone.makeStore`); `linkNamer` nil: never online. Views call the store directly (no view models that write).
- **What the app does on its own:** as on Dec 12 (launch and back after a trip away: `confirmPendingSkips` then `navigateToDate(today)`, which places next dates and notes dates missed while away; Last Week on a new week's first open; the rating ask; midnight with the app open: `handleDayChange`).
- **Harness:** the four earlier files (`LogicTestHarness.swift` Nov 29, `LogicTest13Harness.swift` Dec 7, `LogicTest13LateHarness.swift` Dec 10, `LogicTestDec12Harness.swift` Dec 12) and today's `LogicTestDec13Harness.swift`. Changes today:
  - `addTyped(…, hideUntil:)`: Hide Until picked in the add row's calendar (`ParsedTask.dateRepeatShows`, both add paths);
  - new steps: `skipAhead` (Skip in a next one's "Not here yet" pop-up, `skipForeseen`), `skippedLines` (the drop-down's Skipped), `bringBack`, `bringFromLastWeek` (Bring on Left Behind: `bringMissed` for a date noted while away, else `bringIntoCurrentWeek`), `setEveryWeek(_:in:_:hide:)` (a Repeating task's calendar, Every Week, Set's "Hide until the week of …?" answered), `reminders(for:)`;
  - `startSkip`/`confirmSkip`/`countdownEnds` (Dec 12) already skip a date for a task whose date repeats (`canSkip`, `PendingSkip.date` → `skipDate`);
  - `checkToday` = `checkEvery` + `checkDec13`; `checkTodaySurvivesRelaunch` adds the week's Skipped and the missed dates noted.
- **Real clock and locale outside the seam** (as Dec 12, plus): `TaskTimePage.wheelDate` (Calendar.current, Date(); the Reminder wheel's display) and its "from tomorrow" words (`TaskTime.minutes(of: Date())`), `customDefault` (Date() for Custom…'s first moment); all view-only. Still: `beginSkip`'s real seconds, ContentView's `today`, `TaskNotifications.didReceive`'s fallback, `TaskTime.text`, `TypedDate.find`'s locale, `Week.displayTitle`, the parser's language.
- **Randomness:** none in the logic.
- **Typed words:** Return (a day, date, time, "days a week" (`holdsDaysAWeek`, new), or a list's name ending the words: Smart Add's rules; else as typed), ✨ (rules alone; model answers replayed with `smartAdd(model:)`). No device: no recorded answers.

## Invariants (Phase 2)
`checkToday(step)` runs all of them on every saved week, the viewed week and the page beside it, unless noted.
- **1–27** as on Dec 12 (`checkEvery`; 9 now reads the drop-down's Skipped in place of Later).
- **New today** (`checkDec13`):
  - **28. Missed dates give way** (CLAUDE.md, Missed dates: "a repeat's date gone by unfinished stays, late, until its next one comes, then gives way: from the week holding its next one it isn't carried (`givesWayIn`)"; "Bills (`staysUntilPaid`) still stay late until paid, one row"): (a) no unfinished copy carried past its date is in the week it gives way in, or later; (b) in this week and later, no card holds a late date of a repeat (before the week, not an unpaid bill) beside a later one of its name.
  - **29. A skipped date isn't due** (Skip a date: "`skipDate` moves its date on to the next one … its untouched copies on the way going"; "the line keeps the date (`skipsDates`) … `nextRepeatDate` steps over it"): no task dated on a date its skips hold; while a skip can come back, no unfinished task of its name and card, this week or later, still dated on it.
  - **30. Dates missed while away** ("noted in the week it was opened in (`Week.missedDates`)"): each noted date before today, not skipped, a card's task noted once a week, dates once each, none still a date an unfinished task of that name and card is due on.
  - **31. Every Week** ("the date's weekday becomes its day … Week Of … picked, the task hides until its date's week … then every week on its day"): a Repeating task on Every Week has its date's weekday as its day; with Week Of, in no week before its date's week (this week on).
  - **32. Duplicates** ("never two with different dates or different times"): each task marked Duplicate has one of its name in its card with no date or time apart from its.
  - **33. Date Reminders** (one per task and date; a skipped date moves on): no reminder for a date a line skips, nor a skipped date that can still come back.
- Plus `checkTodaySurvivesRelaunch` and `checkKept` (the Diaz check).

**Proof:** fresh data; an ordinary month (an Every 2 Weeks carry-over skipped and brought back, every 3 days missed while away 19 days and brought from Last Week, a monthly One-Time skipped ahead, morning and evening Pills, Bins on Every Week this week, Gym on Every Week with Week Of, Book club with the add row's Don't Hide, a water bill every 3 months), relaunch. Broken on purpose, each failing with a readable message: 28a (a late copy marked to give way in its week), 28b (a late copy beside its next one), 29 (dated on a skipped date; 33 fired with it), 30 (a missed date in the future), 31 (off its day; Week Of too early). 32 is the store's computed output (`duplicateTaskIDs`) and can't be broken without app code. The proof test was deleted.

**Found by the proof (real, given to testers as already known):**
- **K1.** A Repeating task on Every Week shows twice in its week from the day after its date: its gone-by date's row (given way in this week, but it's history in its own week) and its next one's ("Next Fri"), both Repeating on the same day. Bins every Friday: on Saturday, two Bins rows. (`placeNextDates`: Every Week's Don't Hide places the next one in this week at once.) No invariant fails on it; don't report it again unless you find a new effect.
- **K2.** Invariant 25 (order): a next one placed into a later week that isn't saved yet goes first there, above the week's Repeating copies that sync adds after it (Recycling every 2 weeks placed in next week above Bins, below it this week). Reported failures of 25 of that shape are K2; others are new.

**Suspected from the diff and the code (given to testers as targets):**
- **S3** Skip on the next one while a late copy of the line still stands (and Skip on a late copy: it has no repeat, so no Skip).
- **S4** A date skipped in a later saved week, then Settings ▸ Sunday weeks: `SkippedDate.movedFrom`, `place(among:)` and Bring Back's target week.
- **S5** A next one skipped ahead (`skipForeseen`), then away past it: missed-date noting must step over it; Bring Back after its date has gone.
- **S6** Every Week with Week Of across the week-start switch, a gap, and a saved later week.
- **S7** Every Week on a Carry Over task (offered for any mode): a deadline that repeats weekly, its reminder "is tomorrow", gives way each week.
- **S8** Last Week's Bring on a missed date brings a task with no date beside its next one: Duplicate?
- **S9** A bill (every 3 months, Every Month on a date) skipped by date: paid/unpaid, late, reminders "is due".
- **S10** A Repeating task with an Every Week date skipped: Skip moves its date (`skipDate`) rather than skipping the week (`skipThisWeek`); its copies in saved later weeks; Bring Back.
- **S11** Bring Back of a week's skip in a later saved week after the task changed meanwhile.
- **S12** Two a month: its sooner place skipped, then missed while away, then given way.
- **S13** `bringMissed` and `bringBack` while a Skip counts down; a delete's Undo after a skip.

## Features in play
**New since Dec 12 (G):**
- **G1** Missed dates give way (`givesWayIn`), dates missed while away noted (`Week.missedDates`, `noteMissed`), Last Week's "missed …" and Bring (`bringMissed`); bills stay late until paid; Every Month on a weekday isn't a bill (gives way).
- **G2** Skip on any date that repeats (`canSkip`, `skipDate`, `relocate`), on a next one shown ahead (`skipForeseen`, `skipsDates`), the drop-down's Skipped (replacing Later) with Bring Back (`bringBackSkippedDate`, `bringBackSkippedTask`, `canBringBack`).
- **G3** Every Week (`.everyDays` 7), a Repeating task's date starting on it, Week Of (opt-in), Set's "Hide until the week of …?", the add row's Hide Until.
- **G4** The options' Reminder and Time row: Any day + a time is every day by then; the Reminder wheel is the alert's lead.
- **G5** Duplicates tell dates and times apart; the parser's fixes; Return reads "days a week" (`holdsDaysAWeek`); "is tomorrow" vs "is due" (`isDue`).
- **G6** Smaller: the Weeks calendar rings every date of a repeat under a week apart (bug 4); Dates sorts a late date by its date (bug 11); search reads later saved weeks as they'll be (bug 9).

**From Dec 12 (F):** F1 two a month; F2 every N days/months; F3 a task's order week to week; F4 Skip's countdown; F5 days tasks; F6 a goal's time and alert; F7 the Weeks calendar.
**Older:** L2 Hide Until; L3 Skip This Week; L5 deadlines; L6 alerts; O1 week start; O7 time zones and DST; O8 saved later weeks; O9 Last Week; O10 delete and Undo; O12 dates that repeat and bills; N3 a time and alert; N5 Settings ▸ Reminders; N7 search.

## Personas and scenarios (Phase 3)

| Tester | Persona | Scenarios (cells) |
|---|---|---|
| **Hana** | ER nurse on rotating shifts, Chicago; Mon Feb 1, 2100 → late April, DST Mar 14, away Mar 1–Mar 19 | H1 her life typed (shifts every 3 days, union meeting 1st & 3rd Wednesday, rent on the 1st, car insurance every 6 months, gym "3 days a week" by Return, morning and evening meds at 8am and 8pm, "call mom every sunday"), duplicates, reminders "is due" / "is" (G5, G1×bills). H2 shifts traded: Skip a shift's date, Skip ahead, Bring Back, a shift missed then its next; Skip while a late one stands (S3, S12, G1×G2). H3 away Mar 1–19 over DST: dates noted missed, Last Week's Bring beside the next one (S5, S8), an unpaid bill skipped (S9). H4 back to routine: meds' alerts (G4, any day + time), reminders, relaunch. |
| **Felix** | divorced dad, alternating weekends, Denver; Thu Oct 1, 2099 → Dec, DST Nov 1 | F1 kids' weeks: kids every other weekend (Every 2 Weeks), soccer Every Week from Oct 17 with Week Of, piano Every Week this week, child support (monthly bill), "school pickup weekdays" (G3, K1 effects). F2 Sunday weeks midway: Every Week's day, Week Of's hidden week, a skip in a later saved week (S4, S6). F3 holidays: Skip This Week vs Skip a date on a Repeating Every Week task (S10), Skipped's Bring Back in a later saved week after edits (S11), countdown ended by a week change, a delete's Undo (S13), card order (F3). F4 two weeks away at Thanksgiving in Chicago: Every Week missed while away, Week Of after a gap, saved later weeks; relaunch. |
| **Amara** | freelance bookkeeper, Atlanta; Mon Nov 30, 2099 → Feb 2100, year end, away Dec 21 → Jan 11 | A1 her clients typed through ✨ and Return with model shapes (client invoices 1st & 3rd Monday, quarterly estimated taxes, payroll every 14 days, "renew domain every year Feb 3", "back up laptop every week" on Carry Over (S7), "bank rec every month on the 5th", "client call 3 days a week"), checkKept. A2 holiday skips: Skip ahead the Dec 21 invoices and payroll (S5), Skip the quarterly taxes' date (S9), Skipped in each week, Bring Back one. A3 away over the year end: missed dates noted, bills late, Last Week's Bring, two a month after the gap, reminders (none for skipped, "is due" only for bills and one-off deadlines). A4 January: the Weeks calendar and Dates with late ones, search, relaunch. |

**Across the panel:** Sunday weeks midway (Felix 2); long gaps over a month's end (Hana 3) and a year's end (Amara 3); planning ahead before a gap (Amara 2, Felix 3); mistakes and undos (Bring Back: all; a delete's Undo: Felix 3); edits in a saved later week (Felix 3); DST (Hana 3, Felix 4) and a time zone (Felix 4 flies to Chicago for Thanksgiving); relaunch at the end of every scenario; typed lines through Return, ✨ and stubbed model answers (Amara 1, Hana 1).

**New pairs met:** G1×G2 (Hana 2, Amara 2–3), G1×G3 (Felix 4, Amara 1), G1×bills (Hana 3, Amara 3), G1×G5 duplicates (Hana 3), G2×G3 (Felix 3), G2×L2 Hide Until (Felix 2, Amara 2), G2×F3 order (Felix 3), G2×F4 countdown (Felix 3), G2×O8 (Felix 3), G2×O1 (Felix 2), G2×reminders (Amara 3), G3×O1 (Felix 2), G3×gap (Felix 4), G4×alerts (Hana 4), G5×Return (Hana 1, Amara 1).

**Cells left out:** G6 beyond the invariants (the Weeks calendar and search are in Amara 4); old Just this week cards; pins, links, goals beyond days tasks.

## Baseline
Re-run in a Baseline copy, on today's code and harness: all 13 persona files of the Dec 12 folder (the Dec 12, Dec 10, Dec 7 and Nov 29 testers, updated to the rules of c0ca030) and `VerifyDec12Repros.swift`.
