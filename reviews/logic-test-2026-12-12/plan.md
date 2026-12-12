# Tasquel 1.3 logic test: plan (2026-12-12)

**Why:** the user's 1.3 feature work is done (2026-12-12: "that wraps up 1.3 feature changes/fixes"). The Dec 10 logic test covered Every Month on its weekday, Hide Until, Skip This Week, "by then" dates, deadlines and the alert changes. Since then: two a month, every N days or months, a task's order week to week, Skip's countdown, days tasks and a daily goal's time, the "everyday" split and the Weeks calendar's rings and chips. This run centers on those, against the Dec 10 features and the older rules. After it: a switcher study, What's New, /applereview, then submit.

**Build:** `release-1.3` at 9b886ae (everything committed). Live version: 1.2 (`release-1.2`, 8fd396f). Diff given to testers: `changes-since-f52ac0e.diff` (the Dec 10 test's base commit to today, app code only). Unit tests before the run: 981 pass, 1 known issue (`LogicTest12FixTests` 7), plus today's Skip tests (12).

## Seams (Phase 1)
- **Store:** `ChecklistStore(directory:defaults:now:calendar:)` with `TestClock` (`LogicPhone.makeStore`); `linkNamer` nil: never online.
- **What the app does on its own:** as on Dec 10 (launch and back after a trip away: `navigateToDate(today)`, Last Week on a new week's first open, the rating ask; midnight with the app open: `handleDayChange`). New since:
  - going to the background skips what's counting down (`confirmPendingSkips`, ContentView `scenePhase`);
  - a week change does too (`navigateToDate`);
  - Skip's countdown and its bounce run on real seconds (`beginSkip`'s and `beginSkipVanish`'s timers);
  - the Hide Until question is now a pop-up with no Cancel, asked when the screen is calm (`askHideUntilWhenCalm`, `store.hideUntilQuestion`).
- **Harness** (in the project, `TasquelTests/`): `LogicTestHarness.swift` (Nov 29), `LogicTest13Harness.swift` (Dec 7), `LogicTest13LateHarness.swift` (Dec 10) and today's `LogicTestDec12Harness.swift`. Changes today:
  - `makeStore` sets `skipCountdown` to an hour, so no countdown ends by itself mid-test; `countdownEnds()` ends them;
  - `comeBack()` (so `pass`, `fly`) and `relaunch()` skip what's counting down first, as leaving the app does;
  - the Dec 10 `skip` goes through the countdown (`beginSkip`, `confirmSkip`): no Undo message any more;
  - invariants 18, 19 and 23 know two a month (two digits, no Hide Until, back a week before), every N (a count in range; choices by the count) and Every 2 Weeks coming back a week before (2026-12-11);
  - invariant 20 accepts a task skipped in the week after too (a false failure in the proof);
  - `checkKept` knows "everyday", "quarterly", "years", spelled numbers and "and" between two places a month;
  - new steps: `startSkip` (with `voiceOver:`), `undoSkip`, `confirmSkip`, `countdownEnds`, `passWhileOpen(hours:)` (midnight with the app open), `setSundayWeeks`, `tick` (a days task's dot), `drag`, `calendarWeek(of:)`, `tapChip`;
  - `checkEvery` = `checkAll` + `checkDec12`; `checkEverySurvivesRelaunch` adds the Weeks calendar's row.
- **Real clock and locale outside the seam** (as Dec 10, plus one): ContentView's `today` (holiday look, `Locale.current.region`); `TaskNotifications` `didReceive`'s fallback `Date()` (TaskNotifications.swift:165); `TaskTime.text` (Models.swift:2116, words); `TypedDate.find`'s locale and region; `Week.displayTitle` (Models.swift:1923); the parser's language; **new:** `beginSkip`'s countdown end, `Date()` + 5 s (ChecklistStore.swift:3854), real seconds by design.
- **Randomness:** none in the logic.
- **Typed words:** Return (a day, date, time, or a list's name ending the words: Smart Add's rules; else as typed), ✨ (rules alone; model answers replayed with `smartAdd(model:)`), picks before adding. "everyday" is split into "every day" first (`correctingTypos`). No device: no recorded answers.

## Invariants (Phase 2)
`checkEvery(step)` runs all of them on every saved week, the viewed week and the page beside it, unless noted.
- **1–11** (Nov 29, `check`): IDs unique; one copy a week of a line; at most two pins a card; nothing past its last day; (5); one next one per line of a date that repeats; carry over; Last Week; the drop-down; reminders; no goal amount below zero.
- **12–17** (Dec 7, `check13`): time alerts; search; checked items; cancel link's ✕; the rating ask; pins after a move.
- **18–23** (Dec 10, `check13Late`), updated today:
  - **18.** A number on the repeat only where the repeat has one: one place or two (2026-12-11, "`dateRepeatWeek` holds both places as two digits, earlier first, 5 the last"), or every N's count, 2–3650 days or 2–120 months (2026-12-10); a weekday repeat's date is at one of its places.
  - **19.** Hide Until choices only where the repeat offers them ("two a month … no Hide Until (`RepeatShows.choices` empty)"; every N: none under 28 days, two from 28, three from 60 and for months); the question never on a copy.
  - **20.** A skipped task is out of its week and back the week after (or skipped there too).
  - **21.** No Settings reminder for a task with its own alert.
  - **22.** Leaving rows on the week on screen.
  - **23.** A next one is never before its come-back week; "a repeat with no choice (Every 2 Weeks, two a month, every N days under four weeks) … comes back a week before".
- **New today** (`checkDec12`):
  - **24. Skip's countdown** (CLAUDE.md, Skip, 2026-12-12: "`store.beginSkip` notes a `PendingSkip` and the task stays … a week change (`navigateToDate`) or the app going to the background skips what's counting down first"): each Skip counting down is for the week on screen, its task there in its card, Repeating; one a task.
  - **25. Order week to week** (the user, 2026-12-11: "The order of tasks in cards should not change week to week"; `placeLikeBefore`, `orderLikeSource`): in two weeks one after the other, a card's tasks that are in both (same line, else the same name once each) keep their order, unless the user dragged in that card either week (`userOrderedCategories`).
  - **26. No Day goal amount after today** ("+ and a typed amount go to today"; a picked day is "a gone-by day's dot"; "A Day goal in a week that hasn't started takes no amount"; days tasks: "a tap on a day up to today in the current week").
  - **27. The Weeks calendar** ("days with a task's date get a purple ring (the next ones of a date that repeats too) … Chips … one per card with a task dated on that row's days … how many tasks are dated"; "a past week never saved returns empty"): for the week on screen and every past saved week, the rings are its tasks' dates within the week and each chip counts its card's; a past week before the first saved one has none.
- Plus `checkEverySurvivesRelaunch` and `checkKept` (the Diaz check).

**Proof:** fresh data; the demo data, +7 and +37 days, relaunch; a month of "scouts on the 2nd and 4th monday", "cut hair every 40 days", "change water filter every 3 months", "study for CFP everyday at 4pm", "soccer practice tues thurs 4:30pm" (each `checkKept`), Repeating Gym and Water plants skipped by Confirm, by Undo then Confirm, by the countdown, a VoiceOver Skip ended by a week change, ticks, a drag, Sunday weeks, a relaunch: all pass (once invariant 20 accepted a skip two weeks running). Broken on purpose: 24 (a stale week), 25 (a card's order reversed), 26 (Friday ticked on Wednesday), 18 (every 1 days; two a month off its places), 19 (1 Week Before on two a month): each fails with a readable message. 27 is the store's computed output against the cards and can't be broken without changing app code. The project's Nov 29, Dec 7 and Dec 10 fix tests (57) pass on the updated harness. The proof test was deleted.

**Suspected from the diff and the code (given to testers as targets):**
- **S1** A Skip waiting for VoiceOver (or within its 5 s) survives Settings ▸ Week's switch: `setWeekStartsOnSunday` clears `leaving` but not `pendingSkips`, so its `weekStart` is stale and Confirm skips nothing.
- **S2** A card deleted (bottom bar's Edit) while one of its tasks counts down: `pendingSkips` is never cleaned.
- **S3** Midnight into a new week with the app open and a VoiceOver Skip waiting: `handleDayChange` → `navigateToDate(today)` → `confirmPendingSkips` while the week on screen has just gone by: `skipThisWeek` refuses a past week.
- **S4** A quarterly or every-N-months bill ("water bill every 3 months"): `staysUntilPaid` is Every Month only, so unpaid it runs out instead of staying late.
- **S5** Two a month skipped in its date's week, moved in the calendar, across Sunday weeks; its next date after a gap.
- **S6** Order: next ones, late bills, Hide Until and date moves, a skipped task's return, sync adding a missing copy, Move to… and back, a week-start shift.
- **S7** Days tasks: a day ticked before the task was set up (a faint dot), Sunday weeks with ticks, a carried days task, Last Week's days hit, a skipped days task.
- **S8** A daily goal's alarm: alerts on met days, on a skipped week, after a gap of more than 7 days, across DST.
- **S9** The Weeks calendar with pending and confirmed skips, Hide Until moves, next ones ahead, done tasks, Sunday weeks, past weeks.

## Features in play
**New since Dec 10 (F):**
- **F1** Two a month ("the 2nd and 4th Monday"): Smart Add's reading, next dates (the sooner place), no Hide Until, not a bill, a date moved onto a place keeps both.
- **F2** Every N days or months ("every 40 days", "every 6 weeks", "every 3 months", "quarterly", "every 2 years"): first date one period on, next dates, Hide Until by the count; "every 28–31 days" and "every 4 weeks" stay Every Month.
- **F3** A task's order never changes week to week (`placeLikeBefore`: next ones, late bills, shown ahead, Hide Until and date moves, brought back).
- **F4** Skip's countdown (`beginSkip`, `cancelSkip`, `confirmSkip`, `confirmPendingSkips`, `beginSkipVanish`; VoiceOver waits; no bottom Undo).
- **F5** Days tasks (dots to tick, `toggleGoalDay`, `isDaysTask`, `daysTaskMark`) and Smart Add leaving goal settings shut.
- **F6** A goal's Time and Alert rows; "every day at 4pm" a day-dot goal alerting at 4; "everyday" split.
- **F7** The Weeks calendar's rings and chips (`calendarDates`).
- **F8** Smaller: Every 2 Weeks back a week before ("Next Tue", 2026-12-11); next ones shown ahead in their line's place with their type and mode button; Return reads a list's name ending the words; Smart Add keeps the typed name when the model's shares no word; "Just this week" no longer set from the app; the Hide Until pop-up.

**From Dec 10 (L):** L1 Every Month on its weekday; L2 Hide Until; L3 Skip This Week (the skip itself); L4 "by then" dates; L5 deadlines; L6 alerts a day or week before, Custom…, own alert vs Settings; L7 the screen stays, Remove Date.
**Older (O):** O1 week start; O2 Just this week (old data); O3 pins; O4 duplicates; O5 renamed copies; O6 dates and running out; O7 time zones and DST; O8 saved later weeks (sync); O9 Last Week; O10 delete and Undo; O11 the drop-down and Later; O12 dates that repeat and bills; O13 goals; N1 Move to…; N3 a time and alert; N4 Mark Done/Snooze; N5 Settings ▸ Reminders; N7 Search; N8 the rating ask.

## Personas and scenarios (Phase 3)

| Tester | Persona | Scenarios (cells) |
|---|---|---|
| **Ruth** | retired teacher, church volunteer and grandmother, uses VoiceOver; Thu Jan 7, 2100 → April 2100, DST Mar 14, away Mar 8 → Mar 29 | R1 her monthly life typed (council 2nd & 4th Tuesday, bridge 1st & 3rd Thursday, prescription every 90 days, hair every 6 weeks, water bill every 3 months, rent first of every month), Hide Until where asked; Later, the Weeks calendar 8 weeks on (F1×F7, F2×L2, F2×O12 → S4). R2 VoiceOver skips: a waiting Skip through Settings ▸ Sunday weeks (S1), a card deleted while one waits (S2), one waiting overnight into a new week with the app open (S3), Confirm and Undo, a two-a-month council skipped in its week (F4×O1, F4×O10, F4×F1 → S5). R3 days tasks and a daily alarm ("walk every day at 9am", "water garden mon thu"), ticks, a tick on a day before set-up, Last Week, alerts on met days (F5×O9, F6×N3 → S7, S8). R4 three weeks away over a month's end and DST; next dates, late and run-out bills, her Errands card's order (F1/F2×gap, F3×O12, F6×O7). |
| **Marco** | restaurant manager running a kitchen's vendors and prep; Tue Sep 15, 2099 → Dec 2099, DST Nov 1, Los Angeles Nov 9–13 | M1 vendors typed (linen every other Monday, grease trap every 3 months, hood cleaning quarterly, health permit every year Oct 15, produce invoice every 2 weeks, "payroll 1st and 15th", staff meeting 1st & 3rd Wednesday, inventory last Friday), bills paid and not (F2×O12 → S4, F1×Diaz). M2 his Prep card's order: Repeating prep tasks, next ones and late bills arriving, Hide Until moves, Move to… and back, a skip's return, a week saved ahead with edits, a drag (F3×O8, F3×L2, F3×F4 → S6). M3 the countdown in busy weeks: Undo, Confirm, ending, a week change mid-count through a chip (`tapChip`), a Skip in a later week, the background mid-count, a two-a-month staff meeting and every-other-Monday linen skipped in their dates' weeks, a delete's Undo while one counts (F4×F7, F4×O8, F4×F1/F2 → S5). M4 the Weeks calendar through the holidays: rings and chip counts with next ones ahead, skips pending and done, moved tasks, done tasks, a past week, Sunday weeks, LA and DST, relaunch (F7×everything → S9). |
| **Priya** | PhD student and marathoner; Mon Jan 11, 2100 → April 2100, spring break Mar 6 → Mar 21 (DST Mar 14), Boston → Denver Feb 18–21 | P1 her training typed ("long run sat", "intervals tue thu 6am", "stretch everyday at 9pm", "strength mon wed fri", "foam roll every day", "buy everyday essentials", "run 20 miles this week", "physio every 3 weeks on thursday"), ticks, a goal's Time and Alert rows, alerts (F5×F6, F6×Diaz → S7, S8). P2 days tasks across weeks: Carry Over and Repeating ones, set up midweek with a tick before set-up, Sunday weeks with ticks, Last Week, one skipped by the countdown and one undone, Move to… (F5×O1, F5×O9, F5×F4 → S7). P3 her semester's dates: lab meeting 2nd & 4th Friday, advisor every 2 weeks, timesheet every 14 days, library books every 21 days, tuition every 4 months, Hide Until answers; her School card's order as next ones arrive; the Weeks calendar's counts (F1×F3, F2×L2, F3×F7 → S6, S9). P4 spring break: two weeks away over a month's end with DST, Denver; next dates, daily alarms after the gap, relaunch (F2×gap, F6×O7). |

**Across the panel:** Sunday weeks midway (Ruth 2, Marco 4, Priya 2); long gaps over a month's end (Ruth 4, Priya 4; Marco's quarter); planning ahead before a gap (Marco 2, Priya 3); mistakes and undos (Undo on a countdown: all; a delete's Undo: Marco 3); edits in a saved later week (Marco 2); DST (Ruth 4, Marco 4, Priya 4) and time zones (Marco 4, Priya 4); a relaunch at the end of every scenario; typed lines from each life through Return, ✨ and stubbed model answers.

**New pairs met:** F1×F2 (Ruth 1, Priya 3), F1×F4 (Ruth 2, Marco 3), F1×F7 (Ruth 1), F2×F4 (Marco 3), F2×F7 (Ruth 1, Marco 4), F3×F1/F2 (Ruth 4, Priya 3), F3×F4 (Marco 2), F4×F5 (Priya 2), F4×F7 (Marco 3–4), F5×F6 (Priya 1, Ruth 3), F6×F4 (Priya 2), F7×F3 (Priya 3); each F with L2, L3, L5, O1, O7, O8, O9, O12 at least once.

**Cells left out:** F8's Return-reads-a-list and the model's-name rule beyond the Diaz lines; old Just this week cards; cancel links, pins and the app icon beyond what the baseline re-runs.

## Baseline
Re-run in a Baseline copy, against today's harness: the Dec 10 persona tests (Ines, Desmond, Lena), the Dec 7 ones (Nadia, Omar, Jamal) and the Nov 29 ones (Grace, Rosa, Theo, Probe).
