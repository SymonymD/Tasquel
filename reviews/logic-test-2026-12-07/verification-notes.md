# Verification notes: Tasquel 1.3 logic test, 2026-12-07

**The combined run:** every persona file, the three new ones (Nadia, Omar, Jamal) and the four from 2026-11-29 (Rosa, Theo, Grace, the probes), ran together in one fresh copy of `release-1.3` with the working tree's uncommitted changes (the `Verify` copy), on the same harness.
- 78 tests, 79 issues: Nadia 11, Omar 8, Jamal 44, Rosa 11, Grace 5, Theo 0, probes 0.
- The three new testers' counts are exactly what each reported, so every finding came back.
- The old files needed one change to compile: `ExpiryReminder.hour` is gone (1.3 made the reminder's time a setting), so `ExpiryReminder.defaultTime / 60`.
- About 240 scenario steps ran `checkAll`. On top of those, about 340 typed lines went through `checkKept` and `checkAll`, and every scenario ended with a relaunch check.
- **No shared invariant failed in any scenario.** The one invariant failure is invariant 12, in two snooze repros (C4).

**New or live:** the repros can't run on `release-1.2`, since `moveTask(…toCategoryID:)`, `placeMoved`, `snoozeAlert`, `completeFromAlert`, `alertsOn` and `goalByWhen` don't exist there (`git grep` on `release-1.2`: none). C10's line is from 40bf47b (2026-11-23), before 1.2 was cut.

## C1: a task moved into a Just this week card forgets its mode
- **Checks:** 8 failed.
  - Omar: S2 step 10 and `reproMovedIntoJustThisWeek`; also `reproMovedOutOfJustThisWeek`.
  - Jamal: S4 ×2 and two repros (2 + 1).
- **What happens:**
  - A carry-over task moved into "Moving day" stays One-Time after Just this week is turned off, so it's in Left Behind next Monday.
  - A repeating list moved into the Invitational card and back out stays One-Time, and is gone next week.
  - A task moved out of a Just this week card keeps the remembered mode of the card it left: its new card's Just this week on and off then changes it.
- **Cause:** `ChecklistStore.swift:3169`, `placeMoved`, sets `task.mode = .oneTime` itself. It doesn't call `madeOneTime`, which remembers the mode (`modeBeforeThisWeekOnly`), as turning the switch on and sync's arrivals (`arriving`) do. Nothing gives the mode back when the task moves out.
- **Grade:** BUG for the switch: "Off: the tasks get their modes back exactly as before", and copies arriving there remember theirs. Moving back out is SPEC SILENT; giving the mode back is the natural reading of "Move keeps its mode".
- **New in 1.3:** yes (Move to…, step 3).
- **Also affects:** the moved task's untouched copies in later weeks (they go through `placeMoved` too); its time alerts stop with the mode.

## C2: Move to… in a saved later week doesn't stick
- **Checks:** 2 failed: Omar S4 step 5b and `reproMoveInSavedLaterWeek`.
- **What happens:** in the saved week of Jan 4, "Book freight elevator" is moved from Move to Errands. On the next visit that week holds it in no card. On the visit after that, it's back in Move.
- **Cause:** `moveTask` (`ChecklistStore.swift:3138`) leaves the moved copy untouched and linked. Then `syncTasks` (2441–2503) looks for a copy's source only among the source week's tasks in the card of the same name. It doesn't find it in Errands, takes the source as finished, and removes the copy (2499). The next sync adds a fresh copy in Move.
- **Grade:** BUG. The user moved it and it went somewhere else.
- **New in 1.3:** yes.
- **Also affects:** while the task is missing, that week's time alerts, reminders and search results for it go too.

## C3: Remind Me Tomorrow is judged by the week it lands in, not the week of the alert
- **Checks:** 5 failed.
  - Nadia: S5 step 2, `reproSnoozeAcrossWeekEnd` and `reproSnoozeRepeatingAcrossWeekEnd`.
  - Omar: S3 step 14c and `reproSnoozeAcrossWeekEnd`.
- **What happens:**
  - On the week's last day, a one-time task still to do is snoozed Tomorrow. The snooze is saved but never listed, so it never comes: next week has no copy of a one-time task.
  - A repeating task is snoozed Tomorrow on the week's last day, then checked off. The snooze still comes Monday, since next week's copy is unchecked.
- **Cause:** `ChecklistStore.swift:2229–2233`, in `timeAlerts`, looks the task up in `weekAsItWillBe(startingOn: weekStartDay(containing: snooze.until))`. `SnoozedAlert` keeps only the line and the moment.
- **Grade:** BUG. "Remind Me Tomorrow … it comes once more then … only while that week's copy still has its alert and isn't done": "that week" is the alert's week, and the snooze is a promise to remind.
- **New in 1.3:** yes (step 5's snooze).
- **Also affects:** "Remind Me in 1 Hour" after 11 PM on the week's last day.

## C4: a snooze comes after the task's last day
- **Checks:** 3 failed, all on invariant 12: Nadia `reproSnoozePastLastDay`, and Jamal's repro (2).
- **What happens:** a dated task snoozed Tomorrow on its date alerts the next day, after it ran out.
- **Cause:** the same loop (2229–2236) checks done and the alert's time, but not `expiresOn`. A task that ran out stays in its week until the week ends, so it's found.
- **Grade:** BUG. "None once done or past its last day" (time alerts); invariant 12 from that line.
- **New in 1.3:** yes.
- **Also affects:** nothing else.

## C5: Remind Me Tomorrow, then a flight: two alerts the next morning
- **Checks:** 2 failed: Nadia S2 step 14 (her check N2) and `reproSnoozeThenFlight`.
- **What happens:** an 8 AM alert is snoozed Tomorrow in New York, then Nadia flies to L.A. Next day the snooze comes at 5 AM L.A. time, and the task's own alert at 8.
- **Cause:** `SnoozedAlert` saves a fixed moment (`snoozeAlert`, 1031; `TaskNotifications.snoozeUntil`). The task's own alerts are worked out again in the phone's zone (`alertMoment`). The merge (2236) only matches moments within 60 s.
- **Grade:** COLLISION. Rules: "alerts follow the phone's clock" (a time floats with the zone), and "Remind Me Tomorrow … not where it alerts at that moment anyway".
- **New in 1.3:** yes.
- **Also affects:** flying east gives the mirror case, the snooze after the task's own alert.

## C6: Mark Done on a goal's notification checks the goal off with nothing logged
- **Checks:** 1 failed: Nadia `reproMarkDoneGoal`.
- **How it's reached:** a goal's notification offers no Mark Done. But one delivered while the task was a checkbox keeps its action after the task is made a goal.
- **Cause:** `ChecklistStore.swift:2319`, `completeFromAlert`, checks only `!isCompleted`, then toggles the task.
- **Grade:** BUG, minor. A goal is met by its amount.
- **New in 1.3:** yes.

## C7: a list with a time: Mark Done and the list's own checks
- **Checks:** 3 failed: Nadia `collisionListRefillAlert` (1) and `collisionMarkDoneRepeatingList` (2).
- **What happens:**
  - Nadia's repeating "Pill organizer" alerts Sundays at 6 PM to refill it. Once the last slot is checked that morning, the list checks itself off and the 6 PM alert is gone.
  - Mark Done on the alert checks every slot. The list comes back with its checks, so next week's organizer starts all checked and done, and no refill alert comes on any later Sunday until Uncheck All.
- **Rules:** "a list checks itself off"; "a repeating list comes back with its checks"; "time alerts: none once done"; Mark Done is the checkbox.
- **Grade:** COLLISION.
- **New in 1.3:** yes (time alerts and Mark Done).

## C8: a Day goal alerts every day, on days off its plan and on days already met
- **Checks:** 2 failed: Nadia `collisionDayGoalAlerts` and Jamal's F3 repro.
- **What happens:** "Morning run", 3 mi on Mon/Wed/Fri at 6 AM, nudges at 5:50 on Tue, Thu, Sat and Sun, and on Monday after the run is logged. "Practice 3:30pm weekdays" (a Day goal of 1 a weekday) alerts on Saturday and Sunday. A goal's notification has no Mark Done.
- **Cause:** `Models.swift:989–996`, `alertsOn`: with neither a day nor a date, every day until the whole goal is met. It doesn't read `goalWeekdays` or today's amount.
- **Grade:** COLLISION. Rules: "with neither, every day until it's done", against a Day goal's planned days ("Today isn't one of its days") and a day being met.
- **New in 1.3:** yes.

## C9: with Apple Intelligence, a deadline's time can become a goal ("return U-Haul by Sunday 6pm" a goal of 6)
- **Checks:** 1 failed: Omar `reproDeadlineKeepsTimeAsGoal`.
- **What happens:** given a model answer of a goal of 6 (from "6pm"), the task is a One-Time goal of 6 with an 18:00 time. The same answer for "Movers arrive Saturday 8am", with no deadline, becomes a checkbox.
- **Cause:**
  - `TaskTextHints.goalByWhen` (ParsedTask.swift:892) keeps a model's goal when the words say a deadline.
  - `dropInvented` accepts 6 because "6pm" holds a 6.
- **Grade:** BUG. "A time of day is never an amount" (`withoutTimesOfDay`). Medium confidence: it needs the model to answer so, which is plausible (it made "310 copeland" a goal of 310).
- **New in 1.3:** the path is (`goalByWhen`, 08c7357, 2026-12-02).

## C10: "Run 20 miles, this week" is named "Run , this week"
- **Checks:** 1 failed: Jamal's F4 repro.
- **Cause:** `ParsedTask.swift:347`: the `week` pattern allows only spaces between the amount and "this week".
- **Grade:** BUG, minor.
- **New in 1.3:** no. Live since 40bf47b (2026-11-23).

## C11: test artifacts (51 issues)
- **Jamal's typed lines (35):** `checkKept` (my harness) didn't allow:
  - "weekdays", "weekends" and "daily" where they became a Day goal's planned days;
  - "this week" after an amount (Week goal or One-Time).

  The spec says both leave the name. That's 32 of the 35, S3's 2 included. The other 3 are Jamal's own model answer, which kept only the first word as the title (see Spec silent).
- **The old tests' relaunch checks (5, varying 4–6 by run):** `expiryReminders` comes back in another order after a relaunch, with the same reminders. The old harness compares arrays, and the order of the reminders ahead follows a dictionary's. `TaskNotifications` matches notifications by id, so nobody sees it. The new harness compares sets.
- **Rosa S6 and her duplicate repro (4):** invariants 6 and 9 on a Rent typed twice on purpose: the 2026-11-29 C10 test artifact. The Duplicate mark that test was about now passes.
- **Rosa S3 (1):** "unchecked again in December, January's copy is back with the name she gave it". Known open issue 7 (`LogicTest12FixTests`, still open).
- **Grace's Smart Add "daily" in a Just this week card (4) and Rosa's "Order gifts by Dec 15" on January's page (1):** both fixed in 1.3 (`LogicTest12FixTests` #5 and #8, passing). The old files carry their own copy of the harness, whose Smart Add and Return predate those fixes.

## The baseline
- The 31 tests of 2026-11-29, re-run against 1.3: nothing came back.
- Every failure left is in C11: the reminder order, the old C10 artifact, open issue 7, or a copy of the harness older than the fix.
- Theo's and the probes' tests all pass.
- Seven of the 2026-11-29 repros that failed when written now pass:
  - the bill paid, then weeks away;
  - the next date's reminder;
  - Last Week after leave;
  - January's renamed copy;
  - the two Google Docs;
  - the two Instagram items;
  - the ✕ during Undo.
- Two more are fixed, though their old copies of the harness still fail them (C11): the Just this week Smart Add, and the deadline typed on January's page.
