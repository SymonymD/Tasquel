## Regression review of the 1.2 fixes: report

Setup: iPhone 17 Pro (03D6D106…), iOS 26.3, `-isolatedDataID` with `-demoToday`. The Mac's load average was 300–480 for the whole run, so every UI step was slow. All shots below are in `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Regression/shots/`, with logs `ui1.log`, `ui2.log`, `ui3.log` and `unit1.log` in the same folder.

### 1. Findings

**F1. After a week-start change, a Day goal stays checked off (or unchecked) when its days have moved: Major (from fix 1)**
- **Steps:**
  1. Settings ▸ Week Starts On ▸ Sunday.
  2. On Sun Nov 22, add "Stretch 2 days a week" with Smart Add and tap +1.
  3. On Thu Nov 26, tap +1. It shows "2/2 days", done.
  4. Settings ▸ Monday.
- **Expected:** "1/2 days", not done. Sunday Nov 22 has left the week.
- **Actual:** the dots and "1/2 days" are right, but "Stretch" is still struck through. The closed card says "Completed: 1/1" with a green dot and a full ring, and VoiceOver hears "1 of 1 tasks complete; Stretch, 1 of 2 days". A relaunch keeps it that way.
- **Knock-on effects (unit tests):**
  - On a Sunday switch (Monday → Sunday weeks), the goal is left at 0/3 days but still checked. Next week's Last Week then says **"1 goal met · 0 of 3 days hit"**.
  - A carry-over Day goal that is no longer met **doesn't carry over** to next week (0 copies).
  - The other direction too: a goal that becomes 2/2 through the switch stays unchecked.
- **Evidence:** `regDone-2-after-switch-monday.png`, `regDone-3-open-after-switch.png`, `regDone-4-relaunched.png`.
  - UI test `testDayGoalDoneStateFollowsItsDaysAfterWeekStartSwitch` fails, twice: "XCTAssertEqual failed (1) is not equal to (0) … Open Errands, 1 of 1 tasks complete; Stretch, 1 of 2 days".
  - All 4 tests in `ReviewRegressionGoalDoneStateTests` fail.
- **Cause:** `ChecklistStore.swift:746–793` (`keepGoalDaysAfterWeekShift`) rewrites `goalDayProgress` and `goalProgress` on both the source and the receiving copy, but never sets `isCompleted = goalIsComplete` (as `goalProgressChanged` does at `:3222`). `isCompleted` drives:
  - the strikethrough (`TaskRowCard.swift:1000`);
  - the closed card's dot and count (`CategoryCard.swift:595–602`, `Models.swift:976`);
  - Last Week's Done (`WeekOverview.swift:292`);
  - carrying over (`comes`, `ChecklistStore.swift:2012`).
- **Fix:** after the moves, set `isCompleted = goalIsComplete` on every goal touched, on both sides.

**F2. A Day limit kept on some days (never over) drops out of Last Week's summary, which says "0 done": Minor (from fix 7)**
- **Steps:**
  1. On Mon Nov 23, add "Screen time no more than 2 hours a day" and log once (kept under).
  2. Open the app on Mon Nov 30 (with `-demoRollUp`).
- **Actual:** the summary is **"0 done"**. Done's empty text says "Nothing checked off last week", while Goals lists "kept under on 1 of 7 days". Before the fix this was "1 goal partway · 1 of 7 days hit". The spec says a week of effort on goals is never "0 done".
- **Evidence:** `regLimit-2-last-week.png`, `regLimit-4-last-week-done-group.png`. `testPartlyKeptDayLimitIsInLastWeekSummary` fails; so does unit test `partlyKeptDayLimitIsInTheSummary` (twice).
- **Cause:** a limit that is neither kept nor over is in none of the summary's counts:
  - not in `goalsPartway`, `limitsKept` or `limitsOver` (`WeekOverview.swift:131–137`);
  - not in the days hit, which now skips limits (`LastWeekSheet.swift:322`);
  - and Done's empty text only checks partway goals and limits over (`LastWeekSheet.swift:93`).
- **Fix:** count it, e.g. "1 limit kept on 1 of 7 days". Also use "Goals has how far each one got" whenever any goal or limit has something logged.

**F3. A carry-over task stays on last Sunday when next week is already saved: Minor (fix 22's exception)**
- **Steps (unit test):**
  1. Weeks start Monday. On Thursday, add carry-over "Call mom" for Sunday (Nov 29).
  2. A task for a weekday gone by puts "Gym class" in next week, which saves next week along with Call mom's untouched copy.
  3. Switch to Sunday weeks.
- **Actual:** "Call mom" stays in Nov 22–28, now on Sunday **Nov 22** (gone by). Its copy is in next week on Nov 29. It isn't marked late, because of `daySetOn`.
- **Why it matters:** next week is often saved, because any task for a day gone by goes there. So the fix is skipped in the common case.
- **Evidence:** `carryOverDaysRoundTrip` prints "weeks from Sunday: Call mom: 11/22=1 … 11/29=1".
- **Cause:** `ChecklistStore.swift:833`. The untouched copy of the task's own line blocks the move.
- **Fix:** when the target week holds only an untouched copy of this task (`copiedFrom == task.id`, not edited), move the task and drop that copy.

**F4. Polish**
- **(a)** In a later week, a limit's dots say "nothing logged" to VoiceOver, not "not yet". `isLater` is only true in the current week (`TaskRowCard.swift:1677`). Found in code, not run.
- **(b)** In Retro, the drop-down's "ONE-TIME" shrinks smaller than the other words. Retro has no short name, while other themes show "Once". See `regPickers-retro-week.png`.

### 2. Checked and fine
- A Day limit's dot values, read through the accessibility tree:
  - Monday "nothing logged"; Tuesday "3,750, over by 1,450"; Wednesday "kept under, 1,800 of 2,300 max";
  - Thursday (today) "today, 750 of 2,300 max, 1,550 left"; Friday and Sunday "not yet";
  - the dots look as before (`regDots-1-limit.png`).
- Week drop-down picker:
  - At the default size, XXXL and AX5 it shows "Dates · Goals · Once · Carry · Later" and stays on screen.
  - Every group is found by its full name, and Carry Over stays picked while paging weeks. Retro also passes.
- Last Week picker: "Done · Goals · Carried · Left" (full names found) at the default size and AX5.
- Last Week's summary with mixed results: "1 goal met · 1 goal partway · 1 limit kept · 1 limit over · 1 done".
- Fix 1's amounts themselves move correctly (the Sunday dot leaves, "1 of 2 days"), and survive a relaunch.
- Carry-over tasks with days across a Monday → Sunday → Monday switch midweek:
  - each task is in exactly one week each time, and the counts match the starting ones;
  - an unmoved pinned task stays pinned;
  - the task for Wednesday Dec 2 follows its week.
- Help's swipe wording (Navigate Weeks; Rename, Reorder and Delete) matches `SwipeToDelete`'s behavior (read, not run).
- The Reminders footer wording (read).

### 3. Test files
- `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Regression/project/TasquelUITests/ReviewRegressionUITests.swift`
  - F1: `testDayGoalDoneStateFollowsItsDaysAfterWeekStartSwitch`
  - F2: `testPartlyKeptDayLimitIsInLastWeekSummary`
  - Fine: `testDayLimitDotValues`, `testGroupPickersDefault`, `testGroupPickersXXXL`, `testGroupPickersLargeXXXL`, `testGroupPickersRetro`, `testLastWeekPickerNames`
  - `testTypedAmountCountGoalAtLargestText` didn't finish (see the note below).
- `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Regression/project/TasquelTests/ReviewRegressionLogicTests.swift`
  - F1: `ReviewRegressionGoalDoneStateTests` (4 tests)
  - F2: `partlyKeptDayLimitIsInTheSummary`
  - Fine: `mixedSummary`
  - F3 and the carry-over counts: `carryOverDaysRoundTrip`, which passes and prints the counts. Its "not late" assertion holds.

**Not finished:** a count goal ("Read 300 pages this week") typed at AX5. Save Goal reported "not hittable" both times, even after scrolling toward it. The tree puts the editor 365pt wide starting at x=59.7, so it runs past the 402pt screen (Save Goal, Delete task and Cancel all end at 424.6). This may be the known finding 16, or the doubled field widths may have made it worse; I couldn't tell which.

### 4. Couldn't check in a simulator (phone checklist)
- With VoiceOver on, swipe across a Day limit's dots: do the values read naturally ("over by 1,450", "1,550 left")?
- Turn on Bold Text and open the drop-down and Last Week: do the full names or the short ones show, and are any cut?
- On a Pro Max, do the full group names fit?
- Set a monthly bill due tomorrow: does the 9 AM notification say "Rent is due tomorrow"?
- With real data, switch the week start on a Sunday: does Last Week stay closed until next week, and do the dots look right?
- Type an amount at the largest text size: do ✕ and ✓ under the fields feel reachable under a finger?
