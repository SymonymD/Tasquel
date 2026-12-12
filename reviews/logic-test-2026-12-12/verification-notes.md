# Verification notes: logic test 2026-12-12 (Tasquel 1.3, release-1.3 at 9b886ae)

**The combined run** (Verify copy: release-1.3 at 9b886ae, today's harness with the fixes below, all 13 persona files and `VerifyDec12Repros`): 126 tests, **146 failed checks**. Each tester's failures came back:
- **Marco:** 12, as reported.
- **Priya:** 11, against her 13. Her 2 `checkKept` false failures went with the harness fix.
- **Ruth:** 36, against her 44. Her false failures on invariants 7 and 20 went with the harness fixes, and so did the "every day" one.

The old files' "reminders differ after relaunch" checks move by one or two between runs (Grace 4–6, Rosa 10–12). That's Dec 7's known C11 artifact, which depends on order.

Tags: **new** = since the Dec 10 logic test's build (f52ac0e plus its uncommitted work); **1.3** = in 1.3 before Dec 10; **live** = in 1.2 (8fd396f) too.

## Harness changes during the run
- **`answerHideUntil`** (LogicTest13LateHarness.swift:69) looked up `RepeatShows.choices(for:)` without the repeat's count. So every N months offered nothing, and neither did every N days of 28 or more.
  - Marco and Priya both answered through `store.setHideUntil` instead, as the pop-up does.
  - Fixed: `choices(for: kind, week: t.dateRepeatWeek)`. Ruth's copy kept the old line.
- **`checkKept`** counted "day" in "foam roll every day" as lost, though the days task's mark says "Every day" (Priya). Fixed: "day" after "every" or "each" on a Day goal.
- **Invariant 7** didn't allow for a task skipped this week. Ruth's council was skipped, and "didn't come along". Fixed: the current week's `skippedTasks` count as dismissed.
- **Invariant 20** read a saved later week as stored. Ruth's skip return was there once the week was viewed. Fixed: it reads `weekAsItWillBe`, as the calendar does.

## Baseline copy (Nov 29, Dec 7, Dec 10 persona files)
- **Changes so it would compile** (all to log lines or checks, none to scenario steps):
  - `PersonaInesTests.rings` used `CalendarMark` and `calendarMarks`, replaced by `calendarDates`. It only logs: pointed at `calendarDates(...).days`.
  - The Nov 29 files (Grace, Probe, Rosa, Theo) each carry a copy of that run's checks: `isExpired(before:)` takes `today:`, and `ExpiryReminder.hour` is now `defaultTime`.
- **Result:** 89 tests, 88 failed checks; in the combined run, 89 to 87.
- **Nothing came back.** By cause:
  - **C17, real clock (17):** Desmond's property tax.
  - **Out of date, Skip's Undo is now the countdown's (15):**
    - Ines's gym (4) and Lena's soccer (11) skip, then use the delete's Undo, which Skip no longer sets (2026-12-12).
    - Their next `skip` then finds nothing, and later scenarios replay those steps.
    - Lena's soccer is still two Repeating checkboxes made with picks, so the days-task rule isn't involved.
  - **Out of date, a monthly weekday task's name says its weekday (1):** Ines's "book club 2nd thurs …" is now "book club Thursday". That's the user's rule of 2026-12-11 (`RelativeDate.named`). Her `alerts(for: "book club")` matches titles exactly.
  - **C18 (1):** Lena's two-a-month scouts after Sunday weeks.
  - **Decision 7 of Dec 10, unchanged (8):** rent A (2), food bank (2, plus 2 in its repro), piano (2).
  - **Known harness false failures (Dec 10 list):**
    - typed words in fields `checkKept` doesn't read (Ines's "min"/"minutes", Desmond's model-renamed "Dias", Jamal's stub names);
    - invariant 12 on snoozed Custom… alerts and raw saved weeks (Desmond 6);
    - invariant 19 on a copy given a new repeat (Ines 1).
  - **Old files, as on Dec 10:**
    - Grace: CPR under the deadline rule (1); Smart Add in a Just this week card stays One-Time, the 1.3 fix (3);
    - Nadia: an own alert means no Settings reminder (2);
    - Omar (2) and Theo (6): deadlines;
    - Rosa: reminder order after a relaunch, Rent typed twice (6), open issue 7 (1), Smart Add on a later page (1).
  - **Desmond's "Unit B's collect rent of Feb 1 placed once":** failed in the baseline, not in either combined run.
    - Unit B is Don't Hide: February's rent is in this week, carrying over, with its carried copy in the saved week after (invariants 2 and 6 held).
    - The check counts copies, not lines, and whether that week is saved by then varies. TEST ARTIFACT.

## C01: Skipped tasks come back out of order
- **Checks:** 6.
  - Marco S3: invariant 25 at S3.9, S3.11 and S3.12; his own order check on Nov 23.
  - Marco's two repros.
- **Repro:** `PersonaMarcoTests/reproTwoSkipsComeBackOutOfOrder`, `reproSkipThenNewTaskOnTop`.
- **Cause:**
  - `skipThisWeek` (ChecklistStore.swift:3918) notes `index: ti`, the task's place at that moment.
  - `Week.withSkippedTasks` (Models.swift:1886) puts the skipped tasks back in the order they were skipped, at those indexes.
  - Worked by hand: [Stocks, Mise, Bread, Sauces]; skip Mise (index 1), then Stocks (index 0). Put back: Mise at 1 gives [Bread, Mise, Sauces]; Stocks at 0 gives [Stocks, Bread, Mise, Sauces].
  - A task added on top after a skip shifts it the same way.
- **Grade:** BUG. The spec: the week after is built "from `withSkippedTasks`, the week with them back in place"; and "A task's order never changes week to week".
- **New:** 1.3 (Skip, Dec 8). The order rule of Dec 11 makes it a broken rule.
- **Also affects:** `placeNextDates` and `nextDateHeads` (heads read through `withSkippedTasks`), sync of saved later weeks.

## C02: A Skip's end takes another delete's Undo
- **Checks:** 2 (Marco's repro). In scenario 3, Pickle onions never came back.
- **Repro:** `PersonaMarcoTests/reproSkipCountdownEndsDeleteUndo`.
- **Cause:** `confirmSkip` → `skipThisWeek` → `save()`, which ends the delete's Undo (ChecklistStore.swift:655).
- **Grade:** COLLISION.
  - "Any other change ends the chance to undo" (except a rename, a fold or a pin, which `changeInUndo` makes in the snapshot too)
  - meets "the countdown ends by itself 5 s after Skip".
- **New:** yes (the countdown, 2026-12-12).

## C03: Sunday weeks while a Skip waits, then Confirm skips nothing
- **Checks:** 3 (Ruth S2.3 invariant 24; her expectation at S1; repro).
- **Repro:** `PersonaRuthTests/reproSkipThroughWeekStartSwitch`.
- **Cause:** `setWeekStartsOnSunday` clears `leaving` but not `pendingSkips`. `confirmSkip`'s `weekStart` guard then drops the Skip silently.
- **Grade:** BUG. The spec: "a week change (`navigateToDate`) or the app going to the background skips what's counting down first". Settings' switch moves the week on screen and doesn't.
- **New:** yes.

## C04: A Skip waiting for a task whose card was deleted
- **Checks:** 3 (Ruth S2.7 invariant 24; her S2 expectation; repro).
- **Repro:** `PersonaRuthTests/reproSkipOfDeletedCard`. The delete's Undo, then Confirm, works (`reproSkipAfterCardUndo` passes).
- **Cause:** deleting a card leaves its tasks' `pendingSkips` until the next week change, which drops them.
- **Grade:** BUG, minor (no data changes; a stale entry).
- **New:** yes.

## C05: A Skip waiting or counting at midnight, with the app open, is dropped
- **Checks:** 3 (Ruth S3 ×2; repro). Priya saw it too (S2, 11 PM Saturday).
- **Repro:** `PersonaRuthTests/reproSkipAcrossMidnightOpen`.
- **Cause:**
  - `handleDayChange` calls `navigateToDate(today)`, which calls `confirmPendingSkips` (ChecklistStore.swift:1563) once the week on screen has gone by.
  - `skipThisWeek` refuses a past week (`editableSelectedWeekIndex`).
  - The 5 real seconds also outlive the week at 23:59:57.
- **Grade:** BUG. The skip was asked for in its week. Last week's record and Last Week show the task not done.
- **New:** yes.
- **Fix idea:** confirm pending skips before the day changes (in `handleDayChange`, before `today` moves), or let `confirmSkip` write to the week it was started in even once it's past.

## C06: A skipped carried copy comes back in the same week
- **Checks:** 3 (Ruth S2.14, S2.15 invariant 20; repro).
- **Repro:** `PersonaRuthTests/reproSkippedCopyCarriedBack`.
- **Cause:**
  - `skipThisWeek` (ChecklistStore.swift:3903) dismisses the source only in a future week.
  - In the current week, last week's unfinished Carry Over source is carried back in by sync, since the skipped copy is no longer among the week's tasks.
- **Grade:** BUG. Skip takes a task "out of this week".
- **New:** 1.3 (Skip, Dec 8).

## C07: A tick on a faint dot, before set-up, finishes a days task's week
- **Checks:** 10.
  - Ruth S3: the goal met; Fri–Sun alarms gone (3).
  - Priya S2: the week finished; Thursday's alert gone.
  - Repros (Ruth 2, Priya 2).
- **Repro:** `PersonaPriyaTests/reproTickBeforeSetUp`, `PersonaRuthTests/reproFaintDotsMeetTheGoal`.
- **Cause:**
  - `toggleGoalDay` (ChecklistStore.swift:4587) and the row's `canTap` (TaskRowCard.swift:2141) accept any day up to today.
  - `goalDaysMet` (Models.swift:988) counts every met day, ignoring `goalOpenWeekdays`.
  - Once the goal is complete, `alertsOn` gives no more alarms.
  - A ticked faint dot also stops looking faint (`isBefore` needs zero progress).
- **Grade:** COLLISION.
  - "Set up partway through a week, only its days from then on count that week"
  - meets "a tap on a day up to today in the current week checks it off".
- **New:** yes (days tasks, 2026-12-10/11). A Day goal's picked day plus + could already do it.

## C08: A two-a-month meeting stays, late, after its day
- **Checks:** 3 (Priya S4; repros Priya 1, Ruth 1). Ruth's Church card held 5 past meetings by April. Lena's Oct 12, Oct 26 and Nov 9 scouts piled up too (seen in the C18 repro).
- **Repro:** `PersonaPriyaTests/reproTwoAMonthStaysLate`, `PersonaRuthTests/reproTwoAMonthStaysLate`.
- **Cause:** Smart Add makes it Carry Over (a date with no mode picked is "by then"). `staysUntilDone` (Models.swift:816, any Carry Over task with a date) keeps it until checked.
- **Grade:** COLLISION.
  - "Two a month … not a bill (a meeting: it runs out on its day)"
  - meets "A deadline: a Carry Over task with a date … stays, late, until it's done … A date that repeats too".
- **New:** yes (two a month, 2026-12-11).

## C09: "every 14 days", "every 2 weeks", "biweekly" with no day are due the day they're typed
- **Checks:** 1 (Priya's repro). Her School card held 2–3 timesheets and advisor check-ins most weeks; Marco's produce invoice had 4 rows by Oct 20.
- **Repro:** `PersonaPriyaTests/reproEvery14DaysStartsToday`.
- **Cause:** TypedDate.swift:566–571 starts one period on only for `.monthly`. `.everyTwoWeeks` with no weekday is `today`.
- **Grade:** BUG.
  - The comment above the rule: "With no day named, the first is one period on … a late one beside each next one".
  - The user's pick 9a (every 30 days starts 30 days on).
  - "every 21 days" already does it (`everyN`).
- **New:** live (1.2 dated it today). The pile-up comes from 1.3's deadline rule.

## C10: Move to… another card and back puts the task first
- **Checks:** 3 (Priya S2 step 13 invariant 25; her repro ×2). Marco saw the same with Sauces.
- **Repro:** `PersonaPriyaTests/reproMoveAndBackOrder`.
- **Cause:** `moveTask` places with `insertNew` (a task the user brings to a card goes first) in both directions.
- **Grade:** COLLISION.
  - "A task the user adds or brings to a card goes first among its unpinned tasks (Move to…)"
  - meets "A task's order never changes week to week".
- **New:** yes (the order rule, 2026-12-11).

## C11: A One-Time quarterly bill runs out unpaid; a monthly one stays late
- **Checks:** 1 (Marco's repro).
- **Repro:** `PersonaMarcoTests/reproQuarterlyOneTimeBillRunsOut`.
- **Cause:** `staysUntilPaid` (Models.swift:803) and `markUnpaidBills` cover Every Month only. As Carry Over, the deadline rule hides the gap (Ruth's and Marco's quarterly bills stayed late).
- **Grade:** COLLISION / SPEC SILENT on every N months as a bill.
- **New:** yes (every N, 2026-12-10).

## C12: A Carry Over task in a later week, given an earlier date, vanishes from every week
- **Checks:** 2 (Ruth S1; repro).
- **Repro:** `PersonaRuthTests/reproRedatedAfterHideUntilVanishes`.
- **Cause:**
  - `moveToItsDatesWeek` (guard `task.mode == .oneTime`) moves only One-Time tasks.
  - The Carry Over task stays in the later week, dated before it, where `isExpired(before:today:)` is true (its date is on or after today, so it isn't a deadline gone by), and it's removed.
  - It isn't in this week either. No Undo.
- **Grade:** BUG (data loss). The rule "nothing past its last day" removes it, where the user only moved its date.
- **New:** the path is likely live for any carry-over task on a later week's page. Hide Until's move (1.3, Dec 10) now puts every answered Every Month or Every Year task in a later week, so it's common.
- **Fix idea:** a task dated before its week goes to its date's week, or this week at the earliest, whatever its mode (`hideUntilWeek(of:)` already reads that rule).

## C13: The model's list "tue", "thu 6am" stays a list
- **Checks:** 1 (Priya's repro).
- **Repro:** `PersonaPriyaTests/reproModelDaysListWithTime`.
- **Cause:** `dropInvented` (ParsedTask.swift:775–787) takes an item as days only if it's a day alone or a time alone; "thu 6am" is both.
- **Grade:** BUG (the Dec 10 fix: "a model's list of the days and the time too").
- **New:** live (that fix missed this shape).

## C14: The model's list for "payroll 1st and 15th" loses "and"
- **Checks:** 3 (Marco's lines 1; repro 2).
- **Repro:** `PersonaMarcoTests/reproPayrollListZooRule`.
- **Cause:** the zoo rule (ParsedTask.swift:792–812) names the list by its first clause, "payroll 1st". The item "1st" is dropped as being in the name, and "and" is in neither.
- **Grade:** BUG, minor (the Diaz check). Replayed shape, not a recorded answer.
- **New:** live.

## C15: Return doesn't read "pay rent first of every month"; ✨ does
- **Checks:** 2 (Ruth's lines; repro).
- **Repro:** `PersonaRuthTests/reproReturnFirstOfEveryMonth`.
- **Cause:** `holdsDayOrDate` (ParsedTask.swift:462) doesn't see "first of every month", which Smart Add's bill rule reads.
- **Grade:** BUG. "Return when one line holds a day or a date … runs Smart Add".
- **New:** live (likely).

## C16: "pay water bill jan 20 every 3 months" ignores the written date
- **Checks:** 2 (Ruth's lines, ✨ and Return).
- **Repro:** Ruth's `linesTypedEveryWay` (no separate repro).
- **Cause:** `RelativeDate.find` reads `everyN` first and returns one period on (Apr 7) with "jan 20" left in the name.
- **Grade:** BUG (a written date is the task's date; every N says how it repeats).
- **New:** yes (every N, 2026-12-10).

## C17: Real clock: "due <date>" isn't read once that date has gone by in real time
- **Checks:** 17.
  - Desmond: "property tax due dec 10 every year" on every path, and the scenarios after it (next year's tax, its reminder).
  - `VerifyDec12Repros/dueDateReadByTheRealClock`.
- **Cause:**
  - `TypedDate.find` uses `NSDataDetector`, which reads "due dec 10" as a span from the real now to Dec 10.
  - Once Dec 10 has gone by in real time, it finds nothing: "due dec 13" and "due jan 5" are read; scratch test, 2026-12-12.
  - Desmond's test passed on Dec 10.
- **Grade:** REAL-CLOCK LEAK.
  - On a phone the clocks agree, so only a date already gone by this year, written after "due" (or "until"), is missed. It stays in the name.
  - In tests, results depend on the real date.
- **New:** live (the detector), newly exposed by the calendar.

## C18: Sunday weeks on a Sunday leave a carried copy in a saved week after its date
- **Checks:** 2 (Lena's Dec 10 file in the baseline; `VerifyDec12Repros/sundaySwitchLeavesACopyPastItsDate`).
- **Cause:**
  - On a Sunday the switch moves every saved week six days on (by design: "one day, or six on a Sunday").
  - The saved week of Mon Nov 23 becomes Sun Nov 29, and its untouched carried copy of a task dated Nov 23 stays there, past its date.
  - `keepDatesAfterWeekShift` moves the user's own tasks, not untouched copies.
  - Not specific to two a month: an Every Month bill dated Monday Nov 23 does the same (scratch test).
- **Grade:** BUG (invariant 4, "nothing past its last day").
- **New:** most likely live (the 1.2 week shift and carried copies). The repro uses 1.3's harness, which doesn't compile on 1.2, so this wasn't run there.

## Decision 7 of Dec 10 (8 checks): unchanged
An unanswered Hide Until question goes when the week turns. Since then the question is a pop-up with no Cancel, asked as soon as the screen is calm, so in the app it's rarely left unanswered.

## Spec silent (from the reports)
- **Repeats left unchecked pile up as late copies.** Every 2 Weeks, every N days and Carry Over Every Month tasks each sit beside their next one: 4 produce invoices, 5 physio rows, 3 timesheets. CLAUDE.md's Unpaid bills paragraph still says "Yearly and Every 2 Weeks still run out", but under the deadline rule they don't.
- **"payroll 1st and 15th"** (two days of the month) is a plain carry-over checkbox. Checked Oct 1, it never comes back for the 15th.
- **Done dated tasks keep their ring** and their chip count in the Weeks calendar.
- **A yearly next one with 1 Month Before saves a week 11 months ahead,** which fills with carried copies.
- **"physio every 3 weeks on thursday"** is this Thursday (3 days away), not 3 weeks on.
- **After a Sunday switch on a Sunday,** last week's ticks live as off-week amounts of the new week, so its dots read empty.
- **With Don't Hide on a quarterly bill,** the next one sits beside the late one under the same name for months.
- **Should Settings changes or card deletes end, or confirm, a VoiceOver Skip?** (C03, C04)

## Invariants proposed for the next run
- **Invariant 25:** the week after a week with `skippedTasks` keeps the order the card had before the skips (Marco). Recorded by the check itself, since `withSkippedTasks` is the code at fault.
- **Invariant 27** for weeks ahead: rings for next ones of a date that repeats (Priya).
- **Days tasks:** a Day goal is met only by its open days (Ruth, Priya).
- **No task disappears from every week without a delete or a run-out date** (Ruth; it would have caught C12).
