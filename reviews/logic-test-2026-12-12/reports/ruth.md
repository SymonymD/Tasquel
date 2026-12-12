## Ruth's logic test report (Tasquel 1.3, 2026-12-12)

Test file: `/Volumes/T7/Scratch/logic-test-2026-12-12/Ruth/project/TasquelTests/PersonaRuthTests.swift`, suite `PersonaRuthTests`. Last full run: **15 tests ran, 44 issues.** `checkEvery` ran at 70 life steps (S1 23, S2 22, S3 16, S4 9) and 26 times in the typing lab. `checkEverySurvivesRelaunch` ran at the end of each scenario and never failed. No app code changed and the harness wasn't edited. Logs are in `/Volumes/T7/Scratch/logic-test-2026-12-12/Ruth/shots/run.log` (lines starting `RUTH`).

### 1. Per scenario

**S1: her monthly life typed, Jan 7 → Feb 4.** Ruth added Health, Church and Home, and deleted Work and Study. She typed the council, bridge, refill, hair, water bill, rent, water garden and grandson lines. She answered each Hide Until pop-up (1 Week Before, which moved refill and water to the week of Mar 29, hair to Feb 8 and rent to Jan 25). She checked Later and the calendar for 9 weeks, then went to fix the water bill's date. She ticked meetings and paid rent on Feb 1, then relaunched.
- **What held:**
  - Kinds, numbers and first dates were right: 24 from Jan 12, 13 from Jan 7 (today), every 90 days from Apr 7, every 42 days from Feb 18, every 3 months from Apr 7, monthly from Feb 1.
  - Hide Until offered 3 choices at 90 days and 2 at 42. Later was right.
  - The calendar ringed every council Tuesday and bridge Thursday for 9 weeks ahead (invariant 27 never failed).
- **What failed:** after she searched "water bill" and set Jan 20 in its calendar, the bill was **gone from every week** (finding A). She typed it again; the dated wording failed too (finding I). Two lines differ by input method: the rent typed with Return was a plain checkbox (finding H), and the walk's "every day" counts as lost in `checkKept` (a harness false failure).

**S2: VoiceOver skips, Feb 4 → Feb 25.**
- **Invariant 24** failed twice:
  - At S2.3: a Skip still waiting after Settings ▸ Week ▸ Sunday (S1). Confirm then skipped nothing.
  - At S2.7: a Skip still waiting after its card, Fitness, was deleted (S2).
- **Invariant 20** failed at S2.9 and S2.10 (a harness false failure, see section 4). It also failed at S2.14 and S2.15: the council, skipped in its 2nd Tuesday's week, was back in that same week (finding E).
- **Invariant 7** failed at S2.13 (a harness gap).
- **Midnight with the app open:** a waiting VoiceOver Skip and a counting one were both dropped (S3).
- **Undo and Confirm** (step d) worked.
- **S5's core held:** the Feb 23 council came in the week of Feb 15 and March's came too. But the skipped Feb 9 one came back and stayed late.

**S3: days tasks and a daily alarm, Feb 25 → Mar 7.**
- **Faint dots:** "walk every day at 9am" was set up Thursday and needs Thu–Sun. Ticking today plus Mon–Wed (faint dots) met the week's goal, and Fri–Sun's 9 AM alarms vanished (finding D). Last Week then said "Walk days 5/4".
- **Water garden's 7 AM alarms** came only on Mon and Thu. None came in its skipped week, and they were back the week after.
- **Invariant 12** failed at S3.2–S3.9 on Water garden in the saved week of Mar 1. This is the known false failure on raw saved weeks: the alarm comes from the week as it will be.

**S4: away Mar 8 → Mar 29 over DST, then to Apr 15.** No checks failed.
- Next dates were right: bridge Apr 1, council Apr 13, refill Apr 7, hair Apr 1, April's rent, water Apr 20.
- Walk alarms stayed at 9:00 local across Mar 14 and started again from the day after her return. Nothing alarmed while she was away, which the spec allows.
- Card order (invariant 25) held for Errands and Church.
- **Surprise:** by Apr 5 her Church card held 7 tasks, 5 of them past meetings shown late (Feb 9, Feb 18, Mar 4, Mar 9, Mar 18). See finding F.

### 2. Findings

**A. "I changed my rent's date and it disappeared."** (High, data loss)
- **What happened:** Hide Until moved the bill to a later week. Ruth opened it there and set a date before that week. The task was gone from every week right after Set, with no Undo.
- **Repro:** `reproRedatedAfterHideUntilVanishes`.
- **Cause:** `setTaskDate` (ChecklistStore.swift:1937) only moves One-Time tasks (`moveToItsDatesWeek`, :2541). The Carry Over task stays in the later week dated before it. `isExpired(before:today:)` (Models.swift:1312) then counts it as run out, because its date is before the week but not before today, and it's removed.
- **New in 1.3?** Yes in practice: every Hide Until answer now moves a task to a later week.
- **Collision:** Hide Until's move vs. "nothing past its last day". The fix would bring it back to its new date's week, or this week at the earliest, as `hideUntilWeek(of:)` does.
- **Confidence:** sure. This is the UI's path: search, tap the result, the task's calendar, Set.

**B. S1: Sunday weeks while a VoiceOver Skip waits, then Confirm skips nothing.**
- **Repro:** `reproSkipThroughWeekStartSwitch`.
- **Cause:** `setWeekStartsOnSunday` (:851) clears `leaving` but not `pendingSkips`. `confirmSkip` (:3884) then fails its `weekStart` guard and drops the Skip silently.
- **New in 1.3.** Confidence: sure.

**C. S3: a Skip waiting at midnight, app on screen, is lost.**
- **What happened:** the week of Feb 8 kept "Call grandson" as not done. A sighted user is hit the same way by a Skip started at 23:59:57: the countdown's 5 real seconds outlive the store's week. This was my run where the store's clock and the real one disagree.
- **Repro:** `reproSkipAcrossMidnightOpen`.
- **Cause:** `navigateToDate` (:1558) confirms after the week has gone past. `skipThisWeek` then gets nil from `editableSelectedWeekIndex` (:826) for a past week.
- **New in 1.3.** Small effect: last week's record and Last Week show it not done.

**S2 (card deleted while a Skip waits):** happened, but low impact. The `PendingSkip` stays until the next week change, and only invariant 24 notices. Repro: `reproSkipOfDeletedCard`. The delete's Undo followed by Confirm works (`reproSkipAfterCardUndo` passes).

**D. "My walk was marked done Thursday and the alarms stopped."**
- **What happened:** ticking faint days (before set-up) counts toward the week, and that turns off the remaining days' alarms.
- **Expected:** "Set up partway through a week, only its days from then on count that week".
- **Repro:** `reproFaintDotsMeetTheGoal`.
- **Cause:** `toggleGoalDay` (:4587) accepts any day up to today. `goalDaysMet` (Models.swift:988) counts every met day and ignores `goalCounts`. Once the goal is complete, `alertsOn` (:1413) gives no more alarms. Days off-plan, like a Tuesday for "water garden mon thu", likely count the same way. I didn't test that.
- **New in 1.3.**
- **Collision:** "a tap on a day up to today checks it off" vs. `goalOpenWeekdays`. Either faint dots take no tap, or a faint tick is shown but not counted.
- **Confidence:** sure.

**E. A skipped task comes back in the same week.**
- **What happened:** a carried copy made Repeating, then skipped, was back after a swipe to next week and back. In Ruth's life the council skipped on Feb 8 was back, then carried late.
- **Repro:** `reproSkippedCopyCarriedBack`.
- **Cause:** `skipThisWeek` (:3903) dismisses the source only in a future week. The current week's sync carries the still-unfinished Carry Over source back in.
- **New in 1.3** (Skip). **Collision:** Skip's "out of this week only" vs. carry over's "unfinished carry-over comes along".

**F. A missed meeting never goes away.**
- **What happened:** a two-a-month meeting typed with ✨ is Carry Over, so it's a deadline and stays late. The same goes for hair every 6 weeks.
- **Repro:** `reproTwoAMonthStaysLate`.
- **Cause:** `staysUntilDone` (Models.swift:816) ignores `isTwoAMonth`.
- **New in 1.3.**
- **Collision:** Two a month is "not a bill (a meeting: it runs out on its day)", but a deadline is "a Carry Over task with a date … stays, late … a date that repeats too".
  - If meetings run out on their day: missed ones just go.
  - If the deadline rule stands: Ruth must tick off every past meeting. This is why her Church card held 5 stale meetings by April.

**S4 (bills every N months):** did not happen as suspected. The water bill every 3 months is Carry Over, so it stays late as a deadline, and its reminder says "due". The `staysUntilPaid` gap would only show for a Repeating or One-Time quarterly bill, or a paid bill whose next date passes while the app isn't opened. I didn't test either.

**H. Return doesn't read "pay rent first of every month"; ✨ does.** With Return it's a plain checkbox with no date and no bill. Repro: `reproReturnFirstOfEveryMonth`. Cause: `holdsDayOrDate`, through `readsOnReturn` (ParsedTask.swift:478). Probably older than 1.3.

**I. "pay water bill jan 20 every 3 months" is named "pay water bill jan 20" and dated Apr 7.** The written date is ignored. Shown in the lab test `linesTypedEveryWay` (✨ and Return); there's no separate repro. New with every N.

### 3. Spec silent (questions)
- With Don't Hide on a quarterly bill, the next one comes at once. It sits beside the late one under the same name ("pay water bill" @4/20 and @1/20) for months. Is that intended?
- Should faint dots be tappable at all?
- A VoiceOver Skip waits forever. Should Settings changes or card deletes end it, or confirm it?

### 4. Invariants
- **7** should accept a line skipped this week (`skippedTasks`): false failure at S2.13.
- **20** reads raw saved later weeks. It should read the week as it will be. `checkSkipWithSavedLaterWeek` shows the task is there once the week is viewed (false failures at S2.9 and S2.10).
- **12** on raw saved weeks: the known false failure.
- **`checkKept`** should allow "day" after "every" for a days task with no named days.
- **Add:** a Day goal is met only by its counting days.
- **Add:** no task disappears from every week without a delete (it would have caught A).

### 5. Coverage
**Reached:**
- F1×F7, F2×Hide Until, F2×bills, F1/F2×gap, F3×next ones and late bills (invariant 25 held)
- F4×week start, F4×card delete and Undo, F4×midnight, F4×two a month, F4×days tasks
- F5×Last Week, F6×alerts, F6×DST
- Model shapes (words back, list of parts, goal of 9): all came out right.

**Not reached:** F2×F4 (an every-N task skipped), `tapChip`, `drag`, Move to…, time zones, and the paid-then-away recovery for a quarterly bill.

### 6. Last full run
15 tests ran, 44 issues. 2 tests pass: scenario 4 and one Undo repro. Plus 1 check test. Every other repro fails as intended.
