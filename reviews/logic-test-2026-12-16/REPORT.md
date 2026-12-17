# Logic test, 2026-12-16: the new task field's rules

Release 1.3, on release-1.3 after 34afcb9 (the new task field, uncommitted then). Testers: Marisol (a teacher's weeknights, dated tasks, Sunday weeks, spring break) and Kofi (money: bills, savings, deadlines, Thanksgiving). Harness: `LogicTestHarness` → … → `LogicTestDec14Harness`, invariants 1–36, plus `checkKept` (no typed word lost).

## Counts

- Baseline (every earlier persona test, 1,377 tests): the 8 known items only, plus 2 Jamal checks out of date under "goals take no time" (updated).
- Testers: 15 tests, 18 failed checks, 7 causes: 3 bugs, 3 decisions, and the harness's `checkKept` missing weeknight words (5 checks, fixed in the harness).

## What JB picked, and what was built

| # | Cause | Pick | Checks before → after |
|---|-------|------|------|
| 1 | Pay, send, buy an amount became a goal named without its amount ("Pay $40 to the cleaner" → "Pay to the cleaner") | fix | 3 → 0 |
| 2 | "Save $1,200 for rent by dec 1" was a monthly rent bill | fix | 2 → 0 |
| 3 | An Every Week task given a new day in next week left this week's copy, and its Date Reminder, on the old day | fix | 2 → 0 |
| 4 | A typed weekday gone by went to next week; picked, it stayed | (a) stay here, Carry Over until next week's date | 3 → 0 |
| 5 | A deadline goal for a later week ("Save $500 by dec 15") went into that week | (a) stay here, Carry Over until its date | 2 → 0 |
| 6 | A spent one-off Custom… alert on a days task silenced its daily alert | the daily alert comes back after it | 1 → 0 |

Where each lives: `ActionWords.doneInOneGo`; `TypedDate.isBill` (saving words); `setDayOnly` (earlier copies with the same date move); `placingParsedTask` (4a, 5a) and `SmartAddReading.read` (the card says Carry Over for 4a); `alertMoment`, `timeAlerts`, `ChecklistTask.alertsOn` (6).

## Tests updated to the new rules

- Nine older tests expected a typed day gone by to leave for next week; they now pick One-Time (`keepsMode`), the case where it still leaves with its countdown: `WeekStaysTests` (5), `LessClutterTests`, `TasquelTests.newTaskForPastDayGoesToNextWeek`, `ReviewCodeDateTests.sundaySwitchKeepsDayTaskDate`, `ReviewRegressionWeekShiftTests`.
- Persona tests: Priya S4, Theo's "Dentist on Monday", Marisol S3, Nora 1 (all 4a), Kofi's rent goal looked up as "Save for rent", Jamal's Morning run (goals take no time).
- Harness: `checkKept` reads weeknight words; invariant 12 allows a days task's alert after its Custom… one (6).

## Status

Every unit and persona test (1,392) passes but the 8 known items (Desmond 518/746/821, Jamal 748, Nadia 504/577, Rosa 741/1041). Desmond's scenario 3 "collect rent of Feb 1 placed once" failed in two of four runs of the same build: a flaky check, not new code (left for later).

Open questions, left as they are: brine turkey goal; the "Repeating:" prefix; Remind Me Tomorrow Friday → Saturday; a tick taken as 60 min; the reminders switch hidden on a goal; "pies thanksgiving" vs "thursday".

## Limits

AI testers through the data layer, not the screen. Model answers came from stubs. Only the scenarios played were tested.
