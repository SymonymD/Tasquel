## Everyday flows: review of Tasquel 1.2 (15)

**Setup:** iPhone 17 Pro sim `D62C9560-…`, iOS 26.3, light mode, default text size. Launch flags `-isolatedDataID`, `-smartAddRules`, `-fakeLinkNames`, `-demoToday` (Nov 26 → Nov 27 → Dec 1 with `-demoRollUp` → Dec 3 → Dec 16).

**Conditions:** the Mac was badly overloaded for most of the hour (load average 180–560). Steps hit the 60 s "animations complete notification not received" wait, so I got fewer runs than planned and left links out (see the end). Both findings below were reproduced twice, once at a lower load.

Shots folder (all paths below are relative to it): `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Everyday/shots/`. Each `.png` has a matching `.txt` UI tree; `m1.png`–`m6.png` are contact sheets of the journey.

### 1. Findings, most severe first

**F1. Help says a swipe on a task never changes the week, but it does. Minor (Help misleads).**
- **Steps:** open Errands and add "Alpha". Swipe right on Alpha's line with no trash showing. Then open Settings ▸ How to Use Tasquel ▸ Tasks ▸ "Rename, Reorder and Delete".
- **Expected:** Help describes what the app does. The spec and What's New item 7 say a swipe right on a line, or a swipe left with the trash showing, changes the week.
- **Actual:**
  - The swipe goes to the Week of Nov 16.
  - Help says: "A swipe on a task never changes the week: swipe the card's top or the space between cards for that."
  - Weeks ▸ Navigate Weeks also says only "a swipe left on a task shows its trash button instead, and a swipe right hides it". A reader isn't told a right swipe on a task goes to last week.
- **Evidence:** `H01-swipe-right-on-line.png`, `H02-help-rename-reorder-delete.png`. `testHelpMatchesSwipeOnALine` failed twice (run2.log, run4.log) at line 85: "Help says a swipe on a task never changes the week, but a swipe right on one does".
- **Cause:** `Tasquel/HelpSheet.swift:52` ("Rename, Reorder and Delete") and `:31` ("Navigate Weeks").
- **Fix:** reword both, for example "A swipe right on a task, or left once its trash shows, goes to the week before or after."

**F2. Last Week's summary calls a limit that went over a goal "partway", and counts its days as "days hit". Minor (misleading summary).**
- **Steps:**
  1. Nov 26: in Fitness, Smart Add "Screen time no more than 2 hours a day", then Save Goal.
  2. Tap + (Type an amount), enter 150, then Add amount. The card shows "Today: 2h 30m · 30m over".
  3. Relaunch with `-demoToday 2026-12-01 -demoRollUp`.
- **Expected:** the summary agrees with the Goals group, which says "Screen time · over · 0 of 4 days". A limit gone over isn't "partway", and its kept days aren't "days hit".
- **Actual:**
  - Summary: "1 goal partway · 0 of 4 days hit".
  - In the full journey (with a Water Day goal too): "2 goals partway · 0 of 8 days hit · 3 carried over · 1 left behind".
  - After a break: "0 of 14 days hit", where the limit's "nothing logged" days are added to Water's 7.
- **Evidence:** `G01-limit-summary.png` (test output "REVIEW: summary: 1 goal partway · 0 of 4 days hit"), `L10-rollup.png`, `L10-rollup-Goals.png`, `L17-break-rollup.png`. `testLastWeekSummaryDoesNotCallAnOverLimitPartway` fails at line 227.
- **Cause:**
  - `Tasquel/WeekOverview.swift:121-123`: `goalsPartway` takes any goal not `goalWasMet` with progress above 0, limits included.
  - `Tasquel/LastWeekSheet.swift:319-323`: `dayGoals` includes limits in the "days hit" sum.
- **Fix:** leave limits out of `goalsPartway` and out of the days-hit sum. Give limits their own part, such as "1 limit over" or "kept under on 2 of 5 days", matching `howFar`.

**Already known, but reproduced every time here.** Closing the only open card (Fitness, scrolled partway down) leaves the board scrolled past its end, with the top row out of view (`L02-closed-cards.png`). It happened on every run of `testJourney1DayOne`, so it may help pin down that known bug.

### 2. Checked and fine
- **Smart Add and Return:**
  - "Groceries: milk, eggs, bread" made a list.
  - Return on "Pay electric bill dec 1st" offered "Set date to Tuesday, December 1, every month"; Set Date set it with "monthly".
  - "Call mom next Thursday" got Dec 3 and carries over until then; "Taxes by Friday" got Fri.
  - "Water 8 glasses a day" opened the editor on Per Day, Every Day, 8.
  - "no more than 2 hours a day" gave Stay Under with a 30m step.
- **Logging a Day goal and limit:**
  - +1 three times gave "Today: 3 of 8 glasses".
  - A typed 150m gave "30m over" and an orange dot.
  - Closed cards showed "3/8 today" and an orange "30m over today".
- **Friday relaunch:** today's amount reset to 0, and Thursday's dot showed its partial ring.
- **Lists:**
  - A checked item moved to the end of the list.
  - Groceries switched to Repeating came back next week, and the week after a break, with milk still checked (by design).
- **Swipe to delete:** the trash showed, tapping it deleted, and Undo brought the task back.
- **Drop-down:** Dates, Goals ("3/8 today", "30m over today"), Carry Over (4, "until Tue, Dec 1 · every month") and Later (2, soonest first) were all correct. The Last Week line showed in the following week.
- **Last Week (Dec 1):** it opened by itself on Left Behind, with "Taxes · ran out Nov 27" and Bring. Carried Over had Go and Drop. Goals: "Water 0 of 4 days", "Screen time over · 0 of 4 days".
- **Unpaid bill:**
  - In its own week: "Tue · late"; the drop-down's Dates said "Tuesday · late".
  - Weeks later: "Dec 1 · late", still carried over.
  - January's bill was listed under Later (tree: "Errands, Fri, Jan …").
- **After a two-week break:** Last Week covered the last week used (Week of Nov 30), with "Call mom · ran out Dec 3" and Bring.
- **Half-typed task, then a week swipe from the card's header:** the task was saved to the week it was typed in.
- **Rename left open, then the app backgrounded, brought back and relaunched:** the new name was kept.

### 3. Test files
- `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Everyday/project/TasquelUITests/ReviewEverydayFindingsTests.swift`:
  - `testHelpMatchesSwipeOnALine`: F1.
  - `testLastWeekSummaryDoesNotCallAnOverLimitPartway`: F2.
  - `testHalfTypedTaskStaysInItsWeekOnWeekSwipe` and `testRenameSurvivesBackgroundAndRelaunch`: pass, covering the fine areas.
  - `testUnpaidBillStillComesNextMonth`: its "late" check looked for the word in a label, but the app puts it in the checkbox's value ("late, due Tuesday…"). That was a mistake in my test, now fixed but not re-run. The Later check passed.
  - `testTrashWhileAnotherRowIsRenamed`: the trash stays showing while another row is renamed (the spec allows that). Its "no Undo" failure came from the 5 s Undo running out during 60 s idle waits under load, so it is not a finding. It's on the phone list.
- `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Everyday/project/TasquelUITests/ReviewEverydayJourneyTests.swift`: `testExploreWeekJourney` plus three stages, `testJourney1DayOne`, `testJourney2NextWeek` and `testJourney3Later`. The stages share a data ID through `journey-id.txt` in the shots folder, so they must run together, in order. They mostly take screenshots, with few assertions. Logs: `run.log`, `run2.log`, `run3.log`, `run4.log`.

### 4. Not checked here
Not covered at all because of the load: links (Add Task and Add Item, rename, the hold menu), Every 2 Weeks and Every Year repeats, and checking off from the drop-down. The rest of this list only a phone can show:
- Delete one task by its trash while renaming another, then close the keyboard: does Undo appear in time and bring it back with the rename kept?
- Swipe right across a task while reading: does jumping to last week feel like a mistake?
- Smart Add with Apple Intelligence: "Water 8 glasses a day", "Screen time no more than 2 hours a day", "pay electric bill dec 1st". Same settings as the rules give?
- Tap a goal's +1 quickly several times: does each tap count, with a haptic, and no lag?
- The first real open in a new week: does Last Week open by itself, with the turkey's run, without the two clashing?
- Scroll a long open card by starting on a swipeable row: does it scroll on the first try?
