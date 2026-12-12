# Tasquel 1.3 logic test: plan (2026-12-07)

**Why:** before the switcher study and App Review, to see whether 1.3's new rules collide with each other or with the older ones. Focus (the user's): Move to…, Uncheck All, time alerts with Snooze and Mark Done, holiday ends, Search, the rating ask, checked items' order, cancel links, Add Task on top (new tasks first), folding on close, the app icon choice.

**Build:** `release-1.3` at f52ac0e plus the uncommitted work of 2026-12-06/07 (cancel links, phrasing fixes, checked order, item trash, Help graphics, app icons). The live version is 1.2 (`release-1.2`, 8fd396f). The diff is `changes-since-release-1.2.diff` (app code, tests, CLAUDE.md, docs; the untracked new Swift files appended). Unit tests before the run: 757 passed, 1 known issue (`LogicTest12FixTests` 7, still open).

## Seams (Phase 1)
- **Store:** `ChecklistStore(directory:defaults:now:calendar:)` with `TestClock`, as the project's tests make it (`LogicPhone.makeStore`). `linkNamer` stays nil: never online. Cancel links come from a list in the app (`CancelLink.services`); nothing is looked up.
- **What the app does on its own** (ContentView, TasquelApp):
  - Launch and coming back after a trip away (>15 min, or a new week): `navigateToDate(today)`; then Last Week on a new week's first open (`takeRollUpForNewWeek`); then, 2 s on, the rating ask (`askForRatingIfDue` → `shouldAskForRating`, `noteAskedForRating`) unless a sheet (Last Week) is up.
  - Midnight while open: `handleDayChange` → `navigateToDate`.
  - Notifications: Mark Done → `completeFromAlert(line:day:)`; Remind Me in 1 Hour / Tomorrow → `snoozeUntil` (with `Calendar.current`) → `snoozeAlert(line:until:)`; a tap → `alertTapped` → `showAlertTask` (the day's week, `shownTask(ofLine:)`).
  - TasquelApp keeps iOS's pending notifications equal to `expiryReminders` and `timeAlerts` (on every change and on becoming active).
  - A card closed (arrow, Close All, pull): `foldLists(categoryID:)` 0.1 s later if still closed.
- **The harness** (`TasquelTests/LogicTestHarness.swift`, the 2026-11-29 one, brought up to 1.3: Return reads times (`readsOnReturn`), a picked time and alert, `after:` for pasted lines, Smart Add's `model:` to replay Apple Intelligence's answers, the rating ask in `opens()`), plus `TasquelTests/LogicTest13Harness.swift`: 1.3's controls as the UI calls them, `check13`, `checkAll`, `checkAllSurvivesRelaunch`, `checkKept`.
- **Real clock and locale outside the seam:**
  - `TaskNotifications.userNotificationCenter(_:didReceive:)`: `Date()` and `.current` for the snooze's moment (`snoozeUntil`), not the store's clock or calendar.
  - ContentView's `today` (`@State Date()`, refreshed from `store.currentDate` on becoming active and at midnight): the holiday look and character (`HolidayMark.of`, `CameoKind.of`) read it, with `Locale.current.region`.
  - `TaskTime.text` (`Date()`, `.current`): words only.
  - `TypedDate.find` (`.current` locale and region: which holidays exist), `Week.displayTitle`, `handOverMessage`: as in 1.2.
  - `AppleIntelligenceTaskParser`'s language; `CalendarService` (events only).
- **Randomness:** only the raccoon's way out (`CameoKind`, UI). None in the logic.
- **Typed words:** Return (a day, date or time: Smart Add; else as typed, pasted lines each a task), the ✨ button (rules alone in the simulator; the model's answers replayed with `smartAdd(model:)`), and picks before adding (type, mode, day, date, time and alert). No device recording this run.

## Invariants (Phase 2)
`checkAll(step)` = the 2026-11-29 set (`check`, 1–11) + 1.3's (`check13`, 12–16). On every saved week, the viewed week and the page beside it, unless noted.

From the 1.2 test (see `reviews/logic-test-2026-11-29/plan.md` for their spec lines):
1. Identity: no two tasks or cards share an ID in a week; a built page never takes a saved week's ID.
2. One copy of a task line a week (TaskLines).
3. At most two pinned tasks a card (current and later weeks).
4. Nothing past its last day (`expiryCutoff`; a bill unpaid stays).
5. Dates that repeat: on a single date; none still repeating from a date gone by.
6. One next one per card and task name.
7. Last week's unfinished carry-over tasks are here (or moved by date, dropped, deleted, a namesake).
8. Last Week matches this week (carried over here and not done; left behind not here, not checked; done is done).
9. The drop-down's groups and Later list tasks still to do, each once.
10. Expiry reminders: each once, none gone by, none for a task checked off in its week. (Now at Settings ▸ Reminders' day and time.)
11. No goal amount below zero.

New for 1.3 (CLAUDE.md, the lines quoted in `LogicTest13Harness.swift`):
12. **Time alerts** ("Time alerts … notify on the days `alertsOn` gives: its day, or its date; with neither … every day until it's done; none once done or past its last day … the next seven days', soonest first, at most 48"; snoozes "only while that week's copy still has its alert and isn't done"):
    - each once; at most 48; soonest first; none gone by; non-snoozed ones within today…today+6;
    - in a saved current or past week: the task is there once, not done, has a time and an alert, not past its last day; on its day if it has one; at its time less the alert's minutes; titled as the task;
    - (12b) completeness: every unfinished task this week with a time and alert that alerts later today is listed (unless 48 sooner ones fill the list).
13. **Search** ("each line once at this week's copy, else the nearest later, else the latest earlier week … this week's unfinished first, then this week's done, later weeks', earlier weeks'"): searching a task of this week by its name finds it once, at this week's copy, in its card; no line twice; results in that order; every result is in the week it names and holds the words.
14. **Checked items** ("the latest check first among the checked … cleared on uncheck and Uncheck All"): an unchecked item has no check number; shown unchecked first in saved order, then checked latest first.
15. **Add Cancel Link's ✕** ("sets `skipsCancelLink` on the task's line from that week on … copies take it"): no later copy offers it again.
16. **The rating ask** ("the week after a week of 8+ tasks at least 75% done, from its second day, 7+ days with changes, 2+ past weeks with something done, once a version"): when the store says ask, all of those hold, and it never asks twice in a version.

Plus `checkAllSurvivesRelaunch(step)`: the 1.2 relaunch check (weeks, week start, reminders, Last Week, the drop-down) and time alerts, snoozes, Settings ▸ Reminders, Sort Checked Items, and search results.

Plus, for typed lines, `checkKept(typed:placed:step)` (the Diaz check): every typed word is in the name or items, or in a field the task shows (day, date or offered date, time, goal amount and unit, repeat, link), or one the spec drops ("on", "by", "at", "every", "remind me to"…).

**Proof:** fresh data, demo data (+7, +37 days), and a month of Errands and Work with Return, a list, item checks, Uncheck All and Undo, a repeating timed task, a cancel link, Move to…, a fold, two snoozes, Mark Done and 30 days: every invariant passes. Broken on purpose, 14 (a check number on an unchecked item), 15 (a later copy offering the cancel link again) and the Diaz check (a lost "40 cupcakes") fail with readable messages. 12, 13 and 16 check the store's computed output and can't be broken without changing app code (as 8–10 last time). The scratch test was deleted.

## Features in play
**New in 1.3:**
- **N1 Move to…** (`moveTask(…toCategoryID:)`): keeps type, mode, day, date, time, link, checks; pin if room; One-Time into a Just this week card; untouched copies in saved later weeks move; Undo.
- **N2 Uncheck All** (`uncheckAll`): a list and its items; later untouched copies follow (`checksChangedHere`); Undo.
- **N3 A time and alert on a task** (`setTaskTime`, the add row's Time page, Return and Smart Add reading times), `timeAlerts`.
- **N4 Mark Done, Snooze, a tapped alert** (`completeFromAlert`, `snoozeAlert`, `shownTask(ofLine:)`).
- **N5 Settings ▸ Reminders' day and time** (`setExpiryReminder`), Time Alerts switch.
- **N6 Holiday looks end the day after** (`HolidayMark.of`, `CameoKind.of` with today).
- **N7 Search** (`search`), its tap (the week, the card, a folded list opens).
- **N8 The rating ask** (`shouldAskForRating`, active days, Undo's minute, a version's first launch).
- **N9 Checked items' order** (`checkNumber`, Sort Checked Items, copies keep it).
- **N10 Cancel links** (`CancelLink`, `takeCancelPage`, `offersCancelLink`, `skipCancelLink`).
- **N11 New tasks first** (`insertNew`; pasted lines keep their order).
- **N12 Folding on close** (`foldLists`), unfolding from search and the drop-down.
- **N13 The app icon choice** (`AppIconChoice`, Match Theme with the theme).
- **N14 1.3's fixes** of the 1.2 logic test (bills after a gap, namesakes and links, item links, dates before a later week…): re-run as the baseline.

**Older features they touch:** O1 week start; O2 Just this week cards; O3 pins; O4 duplicates and Keep Both; O5 renamed copies; O6 dates, running out and expiry reminders; O7 time zones and DST; O8 repeating lists and saved later weeks (sync); O9 Last Week (Bring, Drop); O10 delete and Undo; O11 the drop-down and Later; O12 dates that repeat and bills; O13 goals.

## Personas and scenarios (Phase 3)

| Tester | Persona | Scenarios (cells) |
|---|---|---|
| **Nadia** | home-health nurse running her father's medications and appointments; Oct 26, 2099 → Jan 2100, across the DST end (Sun Nov 1), L.A. for Thanksgiving, away over Christmas | N1 pills three ways across DST, Mark Done with next week on screen, a goal's alert, snoozes (N3×O7, N3×O13, N4×O8, N4×N3). N2 appointments typed, reminders 2 days before at 7, L.A. and back, Move to… after an alert is listed, Mark Done after the move, rename then Undo, Thanksgiving look in two zones (N1×N3×N4, N1×O10×O5, N5×O6×O7, N6×O7). N3 repeating pill organizer: checked order, Uncheck All with a saved later week, Undo with a check between, fold on close, search an item (N2×O8, N9×O8, N2×O10, N12×O8, N7×N12). N4 Sunday weeks with timed day tasks, a monthly premium with reminder settings, the lights with Sunday weeks (N3×O1, N5×O12, N6×O1). N5 away Dec 19 → Jan 4 with snoozes, Last Week, old Mark Done, a tap (N4×gap×year end, O12×gap). |
| **Omar** | grad student moving apartments over winter break; Nov 30, 2099 → Jan 2100, away Dec 18 → Jan 11 | O1 pasted packing lines with pins, duplicates, a list's checked order, Uncheck All, Sort Checked Items, fold (N11×O3, N11×O4, N9×N2, N12). O2 Move to… with a saved later week and a renamed copy, pins at the cap, into and out of a Just this week card, a list with checks, a timed task, Undo after a fold and rename (N1×O8, N1×O5, N1×O3, N1×O2, N1×N9, N1×N3, N1×O10×N12). O3 cancel links typed, ✕ with a saved later week, moved, run out and brought back, duplicates, searched (N10×O8, N10×N1, N10×O6×O9, N10×O4, N7×N10). O4 January planned ahead, a move with copies there, folds ahead, a three-week gap over the year end, search for past-only and later-only tasks, Move and fold in a past week (N7×O8, N1×O8, N12×O8, N7×gap). O5 the same name twice: namesakes, renamed copies, a move into a namesake, search, Undo after an unfold (N7×O4×O5, N1×O4, N12×O10). |
| **Jamal** | teacher and cross-country coach, heavy steady user, Retro theme; Sep 7 → Dec 2099 | J1 five good weeks and the rating ask: when, once, Monday/Tuesday, Sunday weeks, Undo's minute, first launch, Last Week first (N8×O1, N8×O10, N8×O9, N8×O13). J2 a repeating meet bag: checked order across copies and a saved later week, Uncheck All and Undo, items added and deleted, the setting, fold (N9×O8, N2×O8, N2×O10, N12×O8). J3 typed practice lines, a Day goal with planned days and a time, a goal's snooze across the week's end, 48 alerts, Time Alerts off and on, a timed goal moved (N3×O13, N4×O13, N4×O1, N1×O13). J4 the Invitational Just this week card with moves in and out, pins and new tasks first, search for a folded list's item, Thanksgiving with Sunday weeks, the icon with Retro and a relaunch (N1×O2, N11×O3, N7×N12, N6×O1, N13). |

**Covered across the panel:** a settings change midway (week start: Nadia 4, Jamal 1; reminders' day and time: Nadia 2; Sort Checked Items: Omar 1, Jamal 2; Time Alerts: Jamal 3); a long gap over the year end (Nadia 5, Omar 4); planning ahead before it (Omar 4); a mistake and its undo with a change between (Nadia 2 and 3, Omar 2 and 5, Jamal 2); edits in a saved later week (Omar 2, Nadia 3, Jamal 2); DST (Nadia 1) and a time zone (Nadia 2); the same name twice (Omar 1 and 5); a relaunch at the end of every scenario; typed lines from each persona's life through Return, ✨ and replayed model answers.

**Pairs of new features met:** N1×N3 (Nadia 2, Omar 2), N1×N4 (Nadia 2), N1×N9 (Omar 2), N1×N10 (Omar 3), N1×N12 (Omar 2), N1×N11 (Jamal 4), N1×N7 (Omar 5), N2×N9 (Nadia 3, Omar 1, Jamal 2), N2×N12 (Nadia 3, Jamal 2), N3×N4 (Nadia 1), N3×N5 (Nadia 2), N3×N6 (Nadia 2), N4×N8 (Jamal 1: Undo's minute isn't N4; Mark Done counts as a change?), N7×N9 (Nadia 3), N7×N10 (Omar 3), N7×N12 (Nadia 3, Jamal 4), N9×N11 (Omar 1), N10×N11 (Omar 3), N11×N12 (Omar 1), N13 alone with the theme (Jamal 4).

**Cells left out:** N8 with N3/N4 beyond what Jamal's weeks reach; N13 with anything but the theme; N6 with anything but week start and time zones (it's a pure function of the week and today); N5×O1.
