## Everyday flows review: Tasquel 1.3 (17)

Device for everything: iPhone 17 Pro sim `00BFE388…`, iOS 26.3, default text size, light mode, `-smartAddRules`, `-demoToday 2026-12-16` (and later dates where noted), throwaway data. The Mac's load average reached about 440 partway through, so I ran fewer passes than planned. **Two findings, both Minor; nothing at Rejection risk or Major.** No crash or hang in any run.

### Findings

**1. Last Week puts tasks whose dates have already gone by under "Still to come" (Minor)**
- **Steps:**
  1. With `-isolatedDataID X -demoToday 2026-12-16`, add these in Fitness with Return: "call mom monday" (dated Mon Dec 21), "dentist dec 22 3pm" and "Haircut dec 25".
  2. Relaunch with `-isolatedDataID X -demoToday 2026-12-23 -demoRollUp`.
- **Expected:** opened on Wed Dec 23, the Dec 21 and Dec 22 tasks are already late. They should not sit under "Still to come", or the group should say they're late.
- **Actual:** all three are listed under "Still to come: carried along until their dates", next to Haircut (Dec 25). The rows show no date, so nothing tells the user two of them are already late. The card line behind the sheet marks them correctly.
- **Evidence:** `shots/tocome_dec23.png` (small copy `s_tocome.png`) and `later_02_dec23_rollup.png`. Test `ReviewEverydayFindings/testLastWeekStillToComeExcludesDatesGoneBy` fails as expected; reproduced 3 times.
- **Likely cause:** `Tasquel/LastWeekSheet.swift:193-195`. `toCome` keeps any task with `expiresOn >= thisWeek`, so a date earlier in this week counts as "to come" whenever Last Week opens after that day.
- **Suggested fix:** compare against today (`expiresOn >= store.currentDay`). Move dates that have gone by into the Unfinished group, or label them "late, due Mon, Dec 21".

**2. The last line of a paste stays in the field, and Return then reads it with Smart Add (Minor)**
- **Steps:**
  1. Copy "run 5 miles a week\nPacking list\ndentist dec 22 3pm" (no line break at the end, as text copied from Notes usually is).
  2. Paste it into Add Task.
- **Expected:** the spec says pasted lines always go in as typed, so all three are added as typed.
- **Actual:** the first two are added as typed. The last line stays in the field with the Smart Add card under it ("dentist · carry over · until Tue, Dec 22 · at 3:00 PM"). Return then adds it as "dentist" with a date and time, while the lines pasted with it went in raw.
- **Evidence:** `shots/paste_01.png` and `paste2_01.png` / `paste2_02.png`. Tests `ReviewEverydayField/testPasteSeveralLines` and `ReviewEverydayFindings/testPastedLastLineGoesInAsTyped`. Reproduced twice (runs 2 and 4). In run 6 the test's Paste menu didn't appear, a test-timing problem, so that test's paste step is flaky.
- **Likely cause:** `Tasquel/TaskRowCard.swift:3826-3835` (`TypedLines` keeps what follows the last line break as `rest`), together with `submitTyped` at line 5908. A later Return on a single line takes the Smart Add path at lines 5915-5920. A single pasted line ending in a line break also goes through Smart Add.
- **Suggested fix:** when a change adds more than one character containing a line break (a paste), add the leftover `rest` as typed too. Or remember that the field's text came from a paste, so Return adds it as typed.

### Checked and fine
- **Return on each brief phrase:**
  - plain words → Checkbox, Carry Over
  - "run 5 miles a week" → goal, Repeating
  - "Read 90 pages" → goal, Carry Over
  - "study every weeknight at 9pm" → days task, Mon–Fri, 9 PM
  - "Packing list" → list, and the item field takes the keyboard
  - "dentist dec 22 3pm" → dated, with time
  - "call mom monday" → stays this week, dated Dec 21
  - "pay electric bill dec 29" → every month, asks Hide Until
  - "Cancel Netflix by Friday" → dated
  - "pay $40 to Sam" → plain task
- **Type and mode button and Smart Add card:** both match what was then added. The next add is back to Checkbox · Carry Over.
- **Options panel:** One-Time pick then the panel's Add Task adds One-Time, and the pick lasts one task. A goal shows no Time or Reminder, in the panel and in its own options.
- **A day that has gone by:** Carry Over with Monday picked stays here, dated Dec 21. One-Time with Monday shows "Added to next week", counts down, and is in next week.
- **Hide Until alert after a typed bill:** after Don't Hide, the keyboard and field come back and the next add works.
- **Double Return** adds only one task.
- **Done and tap-outside** both add half-typed words and close the keyboard and bar cleanly. Tapping outside on the title also opens the drop-down.
- **Background and foreground, then a cold relaunch** (`-isolatedDataID`): all tasks and the closed card's line are kept.
- **A week later** (Dec 23 with `-demoRollUp`): Last Week opens, carry-overs and dated tasks are counted, and the card line is right.
- **Swipe-right Move** to Study: the "Moved … to Study" note shows and the card counts update.
- **Delete then Undo:** the task comes back in its place.
- **Header search** finds a task in next week, and tapping it goes to Week of Dec 21 with the task shown.

### Test files
All in `/Volumes/T7/Scratch/applereview-2026-12-16/Everyday/project/TasquelUITests/`:
- `ReviewEverydayFindings.swift`:
  - `testLastWeekStillToComeExcludesDatesGoneBy` reproduces finding 1.
  - `testPastedLastLineGoesInAsTyped` reproduces finding 2.
  - `testOneTimeGoneByDayLeavesAfterCountdown` passes.
- `ReviewEverydayField.swift`:
  - `testPasteSeveralLines` also reproduces finding 2.
  - These pass: `testHideUntilAlertAfterTypedBillLeavesFieldClean`, `testOptionsPanelPickAndNextAddDefaults`, `testHalfTypedThenDoneAndTapOutside`, `testDoubleReturnAddsOnce`, `testRelaunchKeepsTypedTasks`.
- `ReviewEverydayDays.swift`:
  - These pass: `testPickedDayGoneBy`, `testGoalShowsNoTime`.
  - `testDaysLaterJourney` is exploratory and fails at its end because the Last Week sheet stays over the Fitness card. That's my test's mistake, not the app's.
- `ReviewEverydaySwipes.swift`: `testDeleteThenUndoKeepsPlace`, `testMoveToAnotherCard` and `testSearchGoesToALaterWeek` pass.
- `ReviewEverydayProbe.swift`: exploratory walk-throughs that print state. `testProbeTypes` stops at the list step: after a list is added the Add Task field is gone because the item field has the keyboard, which is by design.

Logs are `shots/run*.log`.

### Not covered (time and load)
Reminders and Custom… alerts, the Reminder switch, Settings ▸ Reminders, Uncheck All, Skip and Bring Back, and search from the drop-down. Existing suites already cover these: TimeAlertUITests, Release13UITests, SwitcherStudyDec12UITests.

### Phone checklist
- **Bar while the Hide Until alert is up:** add "pay electric bill dec 29" with Return. The keyboard drops while the alert is up but the dimmed bar stays at the bottom (`shots/hide_01_alert.png`). Does that keyboard drop and come back after the answer look jarring?
- **Swipe on the type and mode button:** in one run, a swipe aimed at a row hidden under the keyboard opened the options panel (`shots/del_01_swiped.png`). With the keyboard up, swipe across the bar's type and mode button: does it open the panel as if tapped?
- **Smart Add with Apple Intelligence:** type "Save $200 for rent" and "Save 200 for rent". Does the card say goal? In the simulator, "Save 200 for rent" was a plain checkbox with no card.
- **✨ growing:** does ✨ grow to its words smoothly as "run 5 miles a week" is typed, and shrink back after Return?
- **Paste from Notes:** paste a list copied there. Does the last line staying in the field feel like a bug?
- **One-Time countdown:** add a One-Time task for a day that has gone by. Is the "Moving to next week · 3, 2, 1" countdown readable before the row goes?
- **Notifications:** do a dated task's alert at 3 PM and a days task's 9 PM weeknight alert arrive, and do Mark Done and Remind Me in 1 Hour work?
