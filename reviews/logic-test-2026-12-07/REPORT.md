# Tasquel 1.3 logic test: 2026-12-07

**What was tested:** 1.3's new rules, and how they collide with each other and with the older rules they touch:
- Move to…, Uncheck All, the checked-items order;
- time alerts with snooze and Mark Done;
- holiday ends, Search, the rating ask, cancel links;
- Add Task on top and new tasks first, folding on close, the app icon choice.

**Build:** `release-1.3` at f52ac0e, with the working tree's uncommitted changes (cancel links, the icon picker, Help's graphics, the phrasing fixes).

## How it was tested
- **3 persona testers.** Each wrote scenario tests of `ChecklistStore` with a fake clock:
  - **Nadia**, a home-health nurse running her father's medications and appointments. Oct 26, 2099 → Jan 4, 2100, across the clock change, a trip to L.A. and Christmas away.
  - **Omar**, a grad student moving apartments over winter break. Nov 30 → Jan 25, away three weeks over the year's end.
  - **Jamal**, a teacher and cross-country coach, a heavy steady user in Retro. Sep 7 → Dec 13.
- **After every step they checked:**
  - unique IDs, the pin cap, copies, Last Week and the drop-down;
  - nothing past its end date;
  - reminders and time alerts: listed once, none past their day, none for a done task, every one that should be there;
  - search: each line once, at the right week's copy;
  - the checked-items order;
  - a skipped cancel link staying skipped;
  - the rating ask's conditions, once a version;
  - everything the same after a relaunch.
- **Each tester also typed** their persona's own lines by Return, by ✨ with the rules alone, and with replayed model answers in four shapes, checking that no typed word was lost.
- **I re-ran** all seven persona files together in one copy: 78 tests, 79 issues. The three new testers' failures came back exactly (11, 8 and 44), so every finding below is reproduced. Every cause's code is new in 1.3 except item 11, settled with `git grep` and `git blame` on `release-1.2`.
- **Baseline:** the 31 tests from 2026-11-29, re-run against 1.3. **Nothing came back.**
  - 7 of that test's repros now pass.
  - What still fails is a test artifact, open issue 7, or two fixed findings the old files' own copy of the harness predates (see `verification-notes.md`, C11).

**Tests:** `tests/`:
- `PersonaNadiaTests.swift`, `PersonaOmarTests.swift`, `PersonaJamalTests.swift`;
- the harness: `LogicTestHarness.swift`, `LogicTest13Harness.swift`.

Every finding has a repro there. Plan, invariants and matrix: `plan.md`.

## Fix before submitting (new in 1.3)
1. **A task moved into a Just this week card loses its mode for good.**
   - Turn Just this week off, and the moved task stays One-Time (Omar's router ended in Left Behind).
   - Move a repeating list in for the meet and back out, and it's One-Time and gone next week (Jamal's meet bag).
   - Cause: `ChecklistStore.swift:3169`, `placeMoved`, sets One-Time itself instead of through `madeOneTime`, which remembers the mode as the switch and sync's arrivals do.
   - Fix: remember it there. Moving back out: see decision 10.
   - Also affects: the task's untouched copies in later weeks, moved the same way.
   - Repros: Omar `reproMovedIntoJustThisWeek`; Jamal's two "moved into a Just this week card" repros.
2. **Move to… in a week saved ahead doesn't stick.** The moved task vanishes on the next visit to that week, then reappears in its old card.
   - Cause: `moveTask` leaves the moved copy linked and untouched. Sync (`ChecklistStore.swift:2441–2503`) looks for its source only in the card of the same name in the week before, doesn't find it, and removes it.
   - Fix: a move made in a later week makes that copy the user's own (`markEdited`). Like any task changed in its week, it then neither follows nor goes, and the one rule for copies still sees its line there.
   - Also affects: that week's alerts, reminders and search results for the task, while it's missing.
   - Repro: Omar `reproMoveInSavedLaterWeek`.
3. **Remind Me Tomorrow on the week's last day never comes for a one-time task.** For a repeating one it still comes after the task is checked off.
   - The snooze is judged by next week's copy: a one-time task has none, and a repeating one's is unchecked.
   - Cause: `ChecklistStore.swift:2229–2233`, `timeAlerts`, looks the task up in the week the snooze lands in.
   - Fix: save the alert's day with the snooze, and judge by that week's copy.
   - Also affects: Remind Me in 1 Hour after 11 PM on the week's last day.
   - Repros: Nadia `reproSnoozeAcrossWeekEnd`, `reproSnoozeRepeatingAcrossWeekEnd`; Omar `reproSnoozeAcrossWeekEnd`.
4. **A snoozed alert comes the day after the task ran out.** A dated task, snoozed Tomorrow on its date, alerts the next day.
   - Cause: the same loop never checks the last day; a ran-out task stays in its week until the week ends.
   - Fix: skip a snooze past `expiresOn`, as `alertsOn` does for the task's own alerts.
   - Repros: Nadia `reproSnoozePastLastDay`; Jamal's "Remind Me Tomorrow on a task's last day".
5. **Mark Done on an old notification can check off a goal with nothing logged.** A notification delivered while the task was a checkbox keeps Mark Done after it's made a goal.
   - Cause: `ChecklistStore.swift:2319`, `completeFromAlert`, checks only that it isn't done.
   - Fix: do nothing for a goal (its notification already offers no Mark Done).
   - Repro: Nadia `reproMarkDoneGoal`.
6. **With Apple Intelligence, "return U-Haul by Sunday 6pm" can be a goal of 6.**
   - When the model reads 6 from "6pm", the deadline rule keeps its goal. The same answer without a deadline ("Movers arrive Saturday 8am") becomes a checkbox.
   - Cause: `TaskTextHints.goalByWhen` (ParsedTask.swift:892) keeps a goal by a deadline, and `dropInvented` accepts 6 because "6pm" holds one.
   - Fix: check a model's amount against the words without their times of day (`withoutTimesOfDay`).
   - Medium confidence: it needs the model to answer so, which it has done with a street number.
   - Repro: Omar `reproDeadlineKeepsTimeAsGoal`.

## Decisions needed (two rules collide)
7. **Remind Me Tomorrow, then a flight: two alerts the next morning.** Snoozed in New York, the snooze comes at 5 AM in L.A. and the task's own alert at 8. "Alerts follow the phone's clock" meets "a snooze comes once more, not where it alerts then anyway".
   - (a) Save Tomorrow as a day and a clock time, floating with the zone like the task's own alerts, and merged with that day's own alert.
   - (b) Keep the fixed moment, but drop it when the task has its own alert that day.
   - Recommended: (a). It's what "Tomorrow at 8" means to a person, and it fits fix 3, which already saves the day.
8. **A list with a time: Mark Done empties it for next week.**
   - Nadia's repeating pill organizer alerts Sundays at 6 PM to refill it. Mark Done on that alert checks every slot, and the list comes back with its checks, so next week's starts done and never alerts again until Uncheck All.
   - Checking the last slot that morning also ends that evening's alert.
   - "A repeating list comes back with its checks" meets "none once done", with Mark Done meaning the checkbox.
   - (a) No Mark Done on a list's notification, as on a goal's.
   - (b) Mark Done on a list means Uncheck All.
   - (c) Keep it, and say so in Help.
   - Recommended: (a). Checking every item from the lock screen is rarely what's meant, and a list keeps its own checks.
9. **A Day goal alerts every day: on days off its plan, and after the day's amount is in.**
   - "Morning run" on Mon/Wed/Fri at 6 AM nudges on Tue, Thu, Sat and Sun, and on Monday after the run is logged.
   - "Practice 3:30pm weekdays" (a Day goal) alerts on weekends.
   - "With no day or date, every day until it's done" meets a Day goal's planned days ("Today isn't one of its days").
   - (a) A Day goal alerts only on its planned days (any day when none are planned), and not once that day's amount is reached.
   - (b) Keep alerting daily.
   - Recommended: (a). Both testers' goals were made by typing, and the extra nudges have no Mark Done to silence them.
10. **A task moved out of a Just this week card:** does it get back the mode it had before it went in (with fix 1)?
    - (a) Yes: moving out gives the remembered mode back, so a round trip changes nothing.
    - (b) No: it stays One-Time, as it was in that card.
    - Recommended: (a). Jamal's meet bag went in for one week and was meant to come back every week.

## For later (already in the live version, or small)
11. **"Run 20 miles, this week" (with a comma) is named "Run , this week".**
    - Cause: `ParsedTask.swift:347` allows only spaces before "this week".
    - Live since 1.2 (40bf47b).
    - Repro: Jamal's "Run 20 miles, this week".

## Spec silent
- **Uncheck All against Last Week and the rating:**
  - Reset the meet bag on Sunday, and Monday's Last Week leaves it out of Done.
  - Wait until Monday, and the new week's bag starts checked, counted done on day one.
  - Either way one week's record is off. (Jamal's probe.)
- **A Week limit with nothing logged counts as done for the rating ask** (`goalIsKept`), while Last Week says "nothing logged". It can tip a week over 75%.
- **A late bill with a time never alerts after its date.** `alertsOn` stops at the last day, though a late bill carries over until paid.
- **Two months of a bill's reminders are listed at once** (Jan 19 and Feb 19): the next one ahead counts from the one already placed.
- **With 12 timed tasks a day, the soonest 48 alerts reach only four days ahead.** Friday's come only if the app is opened again before then.
- **A Repeating checkbox with a time and no day alerts once a week.** Checked Monday, it's done for the week. That follows "every day until it's done".
- **Search reads a saved later week as saved.** Its repeating list's checks follow only once that week is opened.
- **"Cancel Comcast internet before the 15th"** gets neither a cancel page nor the offer: no plan word.
- **Typed words left behind:**
  - "return U-Haul Sunday by 6pm" is "return U-Haul Sunday by".
  - With mock model answers: "Dad's pills AM", and list items "Thursday" and "2:30pm" beside the day and time read from them.
  - If a model's title drops words ("Cancel" for "Cancel Hudl trial") and its invented amount is then dropped, should the name fall back to the words as typed?
- **"Practice 3:30pm weekdays" is a Day goal of 1 a weekday,** with no unit and no Mark Done. Was a timed weekday checkbox meant? (See 9.)
- **The reminder list's order isn't the same after a relaunch** (same reminders). Harmless: notifications are matched by id.

## Checked and fine
- **Time alerts** across the clock change (8:00 local either side, a 1:30 AM alert once), in another zone, after a week-start switch; Time Alerts off and on; the 48 limit; a snooze across the week's end merged with next week's own alert.
- **Mark Done** while another week is on screen (the screen stays); before the app has opened that week; on a Dec 20 notification in January (nothing); after a move.
- **Move to…:**
  - with alerts (ids kept, text names the new card), pins at the cap, renamed and saved later copies, lists with checks and their order;
  - Undo after a fold and a rename;
  - namesakes and Duplicate, cancel links;
  - past weeks (refused).
- **Uncheck All** with Undo (and an item checked in between ends it), a saved later week following, the order kept.
- **The checked-items order** across repeating copies and saved later weeks, with items added and deleted, Sort Checked Items off and on.
- **Search:** items, folded lists (the tap opens them), past-only and later-only tasks over a three-week gap, renamed copies, namesakes.
- **Folding on close:** later saved copies fold too; past weeks don't.
- **New tasks first:** under pins, pasted lines in order, single adds above them, duplicates with Keep Both.
- **Cancel links:**
  - listed services get the page, others the offer;
  - ✕ holds in later saved weeks and through Set Date, Move and Undo;
  - Bring keeps the link.
- **Holiday ends:** Thanksgiving Friday and Saturday in New York and L.A., Christmas and New Year with Sunday weeks, paged back and ahead.
- **The rating ask:** the Tuesday after a good week, not Monday, not with Last Week opening, not within a minute of Undo, not on a version's first launch, once a version; with Sunday weeks on its Monday.
- **The app icon:** Match Theme with Retro and Dark, through a relaunch.

## Not covered
- Bills with alerts against Move to…; duplicates against Move to…; Bring against Move to…; Canadian holidays; the old `matchAppIconToTheme` key alone (`AppIconChoiceTests` covers it).
- The real-clock paths: the notification delegate's own `Date()` and `Calendar.current` for snoozes (probed with another zone's calendar: the same moment except across a clock change), the header's holiday look, `displayTitle`, `TypedDate`'s region.
- Anything on screen.

## The limits of this test
- The testers are AI playing personas through the data layer, not people. They test the rules, not the screen.
- They call the store as the UI does, as far as they could read it: Move to… (`moveTask(…toCategoryID:)`), Mark Done (`completeFromAlert`), the snoozes (`snoozeAlert` with the times `TaskNotifications.snoozeUntil` works out), a tapped alert (`alertTapped`), the rating ask on opening (`shouldAskForRating`).
- Model answers were stubs (four shapes), not recordings from a device.
- Only the scenarios played were tested.

## Status
**2026-12-07, fixed, not committed.** The user picked 1–6 and 11, and (a) for 7–10. Tests: `TasquelTests/LogicTest13FixTests.swift` (19), on the harness, which is now in the project (`LogicTestHarness.swift`, `LogicTest13Harness.swift`); the user asked for it.

- **1 and 10a, Move to… and Just this week** (`placeMoved`): into a Just this week card a task is One-Time remembering its mode (`madeOneTime`); out of one it gets that mode back (`withModeBack`, now shared with `restoreModes`).
- **2, Move to… in a week saved ahead** (`moveTask`): a moved copy in a week that still follows the week before is the user's own there (`markEdited`), so sync no longer takes it back to its old card.
- **3, 4 and 7a, snoozes** (`snoozeAlert(line:from:hour:alertMoment:)`, `timeAlerts`):
  - the store works a snooze out with its own clock; `TaskNotifications.snoozeUntil` is gone, and `onSnooze` hands over the line, the alert's day and its moment;
  - a snooze is judged by the copy in the week of the alert snoozed (`SnoozedAlert.from`, `TimeAlert.from`), not past the task's last day, and not once its copy in the week it comes in is done;
  - Tomorrow is a day and a clock time (`SnoozedAlert.day`, `minute`) that follows the zone, merged with that day's own alert; in 1 Hour stays a moment;
  - one that crosses into the next week has no Mark Done. A tap on it, and the notification's day, go to its alert's week;
  - snoozes saved before (a moment, no day) still come, judged as before.
- **5 and 8a, Mark Done:** only a checkbox's notification has it, and `completeFromAlert` checks off checkboxes only.
- **9a, Day goal alerts** (`alertsOn`): only on planned days (any without), and not once that day's amount is in. A limit's day isn't met by reaching its most.
- **6, a time isn't a model's amount** (`dropInvented`): the words are read without times of day. A goal dropped for that is named from the words as typed, as `goalByWhen` named it before. Without this, Jamal's "Team dinner 6pm Thursday" lost "dinner". That half-answers the Spec silent question about a model's title; the Hudl lines, with no time in them, still keep the model's "Cancel".
- **11, "Run 20 miles, this week":** a comma before "this week" (or "a week") leaves the name too.
- **Words changed:** Help ▸ Tasks ▸ A Time and an Alert, and the Reminders footer in Settings (Mark Done on a checkbox, Day goals on their days). CLAUDE.md has the rules.

**Harness:**
- its snooze calls the store's;
- invariant 12 judges a snooze by `TimeAlert.from`, and checks Mark Done on checkboxes only and a Day goal's days;
- 12b skips a Day goal's days off its plan or met;
- `checkKept` allows "weekdays", "weekends" and "daily" in a Day goal, and "this week" after an amount (the 51 test artifacts' 32).

**Counts:**
- **Unit tests:** 1,152 pass, 0 fail.
- **Persona tests,** all seven files in a fresh copy of the fixed project: 78 tests, 79 issues before, **19 after**:
  - Nadia 0, Omar 0, Jamal 4, Rosa 11, Grace 4; Theo, Jamal's repros and the probes 0.
  - Jamal's 4: his stub model's names ("Cancel Hudl trial by Dec 1" ×3 kept as "Cancel Dec 1", Spec silent), and "Practice weekdays 3:30pm" as a repeating list named "Practice", "weekdays" read as every week.
  - Rosa's and Grace's 15 are C11's, unchanged: the old files' reminder order (it varies run to run), the Rent typed twice on purpose, open issue 7, and two fixed findings their own harness copy predates.

**Persona tests updated to the new rules** (in `tests/`, each marked "Updated after the fixes"):
- Nadia `collisionMarkDoneRepeatingList` (8a: no Mark Done on a list) and `collisionListRefillAlert` (8a left "none once done" for a list that checks itself off);
- Nadia `snoozeZoneMismatch`, Omar `probeSnoozeCalendarMismatch` and Jamal `snoozeCalendarMismatch`: they called `snoozeUntil`; now the store's snooze;
- Jamal S3: no alert on Sunday to snooze (9a: Sunday is off the run's days). His S4 now starts on Monday Nov 16 as written: 9a moved S3's last alert from Thursday to Friday, a day later.

**Phone:** see the terminal.
