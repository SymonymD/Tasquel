# Verification notes: logic test 2026-12-13

Re-run: a fresh copy of 07e3f59 holding the three persona files, `LogicTestDec13Harness.swift`, the earlier harnesses and `LogicTestHarness.swift` with `addTyped(…hideUntil:)`. Result: 38 tests, 124 failed checks (Hana 50, Felix 38, Amara 36), the same as the testers reported. Old-code check: `OldRefDec13Repros` on 9d62b7b and 07e3f59, both ways the same. Failed checks per cause were counted with a classifier over the re-run's log; every one was placed.

## C1 (report 1): Bring Back after Sunday weeks
- Checks: 25 (repro 2, Felix S2 1, Felix S4 22 knock-on: a bill copy "still repeats monthly from 12-05, gone by", "2 separate tasks repeat by date", Last Week listing tasks still here).
- Repro: `PersonaFelixTests/reproBringBackAfterSundayWeeks`. It can't run on 9d62b7b, which has no Skip on dates.
- Cause: `keepSkipsAfterWeekShift` (`ChecklistStore.swift:1212`) moves `skippedTasks` only; `SkippedDate.movedFrom` keeps the old Monday; `bringBackSkippedDate` (`:4378`) uses `target = max(movedFrom, this week)` → `relocate` → `addTask(toWeekStarting:)` makes a preview at a start no week has, saved beside Sun Nov 29.
- Grade: BUG. New this round: yes.
- Knock-on: Felix's `Repro check: a bill's date skipped ahead…` (same steps, no switch) passes, so S4's 22 most likely come from the doubled week. Likely, not proven: re-run S4 after the fix.

## C2 (report 2): a skipped Every Week date still alerts
- Checks: 1 (repro; seen in Felix S3 without a failing check: invariant 12 reads the day).
- Repro: `PersonaFelixTests/reproSkippedDateStillAlerts`.
- Cause: `ChecklistTask.timeDay` (`Models.swift:1516`) returns `day(inWeekStarting:)` before looking at `expiresOn`; a Repeating task Skip moved on to next week stays in this week (Don't Hide) with its weekday.
- Grade: BUG (spec: Skip "moves its date on"). New: yes (Skip on dates and Every Week are this round's).
- Also affects: the row's orange time mark; `bringBackSkippedDate` keeps a Repeating task's day.

## C3 (report 3): Bring Back after a skipped-ahead date's week came
- Checks: 1. Repro: `PersonaFelixTests/reproBringBackSkippedAheadAfterItsWeekCame`.
- Cause: `bringBackSkippedDate`'s `movedFrom == nil` branch (`ChecklistStore.swift:4404`) only `setSkip(…skipped: false)`; `placeNextDates` had already stepped the line over the date. `canBringBack` (`:4355`) still offers it.
- Grade: BUG. New: yes.

## C4 (report 4): Set from a later week; a copy loses N
- Checks: 10 (repro 3: shown date, invariant 27 rings and chips; Felix S1 steps 13–14: 7, "repeats every N with no N", alerts past the last day and off its day, alert minutes).
- Repro: `PersonaFelixTests/reproSetInLaterWeekShowsNextDate`. `reproEveryWeekCopyLosesItsNumber` passes (not minimal yet).
- Cause: Set relocates the task to this week (Don't Hide) and the viewed week isn't rebuilt, so `withNextDates` shows the next after Oct 7. `setDateRepeat` (`ChecklistStore.swift:2148`) gives other-date copies `repeats?.week(nil, for:)`, which is nil for `.everyDays`.
- Grade: BUG. New: yes (Every Week exposes the old `week(nil,…)` line).

## C5 (report 5): a carried-in dated copy has no day
- Checks: 1. Repro: `PersonaHanaTests/reproNextOneWithoutItsDay`; `OldRefDec13Repros/h1DayOfDatedCopy` fails on 9d62b7b and 07e3f59 ("dated 2100-02-22 … day none, not 2").
- Cause: `carriedCopy` (`ChecklistStore.swift:3463`) and the carry-in don't set `dateWeekday`; placement sets it only when the date is in the week it's placed into.
- Grade: BUG (spec: "a day and a date are one choice"). New: no.
- Also affects: `isDuplicate`, `timeDay` (alerts), the drop-down's Dates.

## C6 (report 6): order changes week to week (K2)
- Checks: 56 (Hana 42: "union meeting above night shift / Order scrubs"; Amara 14: "client invoices above Client calls / renew domain").
- Repro: `OldRefDec13Repros/k2Order`: 14 failures on 07e3f59, 16 on 9d62b7b.
- Cause: `addTask(…toWeekStarting:…placedLike:)` (`ChecklistStore.swift:3993`) saves a preview with `didFinalSync = false` and inserts the next one; the final sync adds the other copies after it. Amara's case shows it in an already-saved week too, so K2's note ("not yet saved") was too narrow.
- Grade: BUG (invariant 25, a card's order week to week). New: no.

## C7 (report 7): Last Week rows per late copy
- Checks: 1. Repro: `PersonaHanaTests/reproLeftBehindRowsPerCopy`.
- Cause: `WeekRollUp.missed` is keyed per late copy. Grade: BUG (spec: "Last Week lists them once, on the task's row"). New: yes.

## C8 (report 8): "2 weeks from friday"
- Checks: 2. Repro: `PersonaAmaraTests` (“invoice acme 2 weeks from friday”); `OldRefDec13Repros/a4TwoWeeksFromFriday` fails on both (name "Invoice acme 2 weeks from", no date).
- Grade: BUG (parser gap). New: no.

## C9 (report 9): empty list from the model
- Checks: 1. Repro: `PersonaAmaraTests` (the model's list of the parts). Cause: `dropInvented` drops both items, keeps `.list`. Grade: BUG, low. New: no (not in this round's diff).

## C10 (report 10): words in the real time zone
- Checks: 3 (Hana's alert body repro, Amara's reminder repro, Amara S4.22).
- Cause: `TaskTime.text` / alert body and `expiryReminders`' `lastDate.formatted(…)` use the real zone; the store's calendar is the seam. On a device both are `.current` unless the zone changes while the app runs.
- Grade: BUG, low (seam). New: not checked on 9d62b7b; not in this round's changes.

## C11 (report 11): Day row on Every Week
- Checks: 5 (repro 3, Amara S4.10 2). Repro: `PersonaAmaraTests` (the options' Day row…).
- Cause: `setTaskDay` (`ChecklistStore.swift:1752`) sets `dayOfWeek` only.
- Grade: COLLISION ("the date's weekday becomes its day" / "the Day row sets any day"). New: yes.

## C12 (report 12): Bring on a given-way date
- Checks: 2 (repro, Amara S3.8). Repro: `PersonaAmaraTests` (Last Week's Bring on a date that gave way…).
- Cause: `bringIntoCurrentWeek` (`ChecklistStore.swift:4657`) refuses: the one rule for copies counts the line's next one as here; `LastWeekSheet.bring` (`LastWeekSheet.swift:444`) sets `addedElsewhere = nil`, so nothing is said.
- Grade: COLLISION. New: yes.

## C13 (report 13): Every Week Repeating noted missed
- Checks: 1 (repro; Felix saw Piano and Soccer noted, no failing check).
- Cause: `placeNextDates`' missed-dates block (`ChecklistStore.swift:~2377`) notes any repeat with a date; Every Week gave weekly Repeating tasks one.
- Grade: COLLISION with the spec line "Not for weekly Repeating tasks, which have no date". New: yes.

## C14 (report 14): a brought missed date keeps its time
- Checks: 1. Repro: `PersonaHanaTests/reproBroughtShiftAlertsDaily`.
- Cause: `bringMissed` (`ChecklistStore.swift:2449`) clears date and day, keeps `timeOfDay` and the alert.
- Grade: COLLISION ("Bring makes the task here with no date" / "any day + a time is every day until done"). New: yes.

## C15 (report 15): Remove Date after a later date
- Checks: 1. Repro: `PersonaFelixTests/reproRemoveDateLeavesEveryDayAlerts`; `OldRefDec13Repros/f5RemoveDate` fails on both (day none, alerts Oct 1–7).
- Grade: COLLISION. New: no.

## C16 (report 16): gone-by rows pile up (K1)
- Checks: 1 (Hana's repro; K1 from the harness proof; Felix saw two Piano rows on Oct 18).
- Cause: `givesWayIn` is the copy's own week for a repeat shorter than a week, and Don't Hide places an Every Week's next one in this week at once.
- Grade: COLLISION / spec silent within a week. New: in effect (Every Week, missed dates).

## Known and not the app's
- Same repeat typed twice (4 checks): Rosa S6, Dec 12; still open.
- `checkKept` (8 checks): TEST ARTIFACT: `repeatWords` lacks "week" and the check doesn't read `goalDays`.
- Baseline (13 earlier persona files + Dec 12 repros): 67 failed checks on 07e3f59 and 66 on a5aa8ea. The one more: `PersonaRosaTests` S1's relaunch check, `expiryReminders` equal as arrays; the same 15 reminders and days, one (Payday Jan 1) in another place. TEST ARTIFACT (order).

## After the fixes (2026-12-13)
Re-run in a fresh copy (`/Volumes/T7/Scratch/fix-dec13/after/project`, every Persona file from the Dec 12 and Dec 13 runs on the project's harnesses): 210 tests, 58 failed checks (Amara 5, earlier testers 53). Per cause, see REPORT.md's Status.
