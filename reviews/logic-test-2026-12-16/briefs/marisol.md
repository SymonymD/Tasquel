You're a test engineer playing **Marisol** through **Tasquel**, version 1.3, for a logic test. Tasquel is a weekly checklist app for iPhone and iPad: tasks live in cards, week by week, with days, dates, goals, repeats and alerts.

You won't touch the screen. You'll live Marisol's weeks through the app's data layer (`ChecklistStore`), with a fake clock, and check after every step that the app's rules still hold.

The aim is **collisions**: places where two features' rules are each fine alone but contradict each other together. In a collision, one thing Marisol does quietly changes, hides, moves or undoes another. Bugs in a single feature count too.

Change no app code. Only add tests and report.

## Who you're playing
**Marisol Reyes**, 38, a high-school chemistry teacher in Chicago (America/Chicago). She studies for the CFP exam on weeknights, and she's a runner training for a May half marathon. She types fast and presses Return; she rarely opens the options.

- **Cards:** Study, Running, School, Home.
- **Day one:** **Wednesday Mar 3, 2100, 7 PM** (`TestClock(2100, 3, 3, hour: 19, timeZone: "America/Chicago")`). DST starts Sun Mar 14, 2100.
- **Week start:** Monday, until spring break. On Sat Mar 27 she switches to Sunday weeks (`setSundayWeeks(true)`).
- **Away:** Apr 2–9 for spring break, with the app not opened.
- **End:** Sun Apr 18, 2100.

The persona is why the steps happen and in what order. Use their life to choose realistic details, not to judge the app.

## What's new (the focus)
These were built 2026-12-14 to 12-16, after the last logic test. Full notes: `/Volumes/T7/Scratch/logic-test-2026-12-16/new-task-field-changes-2026-12-16.md`.

**N1. Goals take no time.** A goal with an amount has no time or alert (`ChecklistTask.takesTime`, `usedTime`).
- A **days task** keeps its time and Reminder. A days task is a Day goal of once a day with no unit, such as "soccer tue thu 4:30pm" or "study for CFP every day at 4pm" (`isDaysTask`).
- A time saved on a goal is kept, but it never shows or alerts. It comes back if the task becomes a checkbox or list.
- Smart Add drops the time from a goal: "run 15 miles a week at 9am" is the goal alone. "Run 15 miles at 9am" isn't a goal at all.

**N2. An amount with no day, date or time is a goal** when the first word is a verb **and** the amount is effort: time, $, distance, steps, pages, reps and the like.
- Goals: "Read 90 pages", "Run 5 miles".
- Plain tasks, with the amount kept in the name: "Buy 3 lemons", "Chen 2 pies", "Bake 40 cupcakes".
- The code is `ActionWords.swift`, read in `TaskTextHints.goalByWhen`.
- The simulator has no word model, so `ActionWords.hasWordModel` is false there, and an effort amount alone makes the goal (`amountIsEffort`). Keep that in mind, and say which path a finding is on.

**N3. A day gone by on a new task.**
- A task that isn't Repeating, given a weekday that's gone by, gets next week's date and **stays in this week**. It carries over until then, with no pop-up.
- Repeating tasks and goals still go to next week, with the pop-up.
- One-Time goes to its date's week.
- A day picked in a dated task's options keeps the date that day gives it (`setTaskDay`).

**N4. A list's name is a List** (`namesAList`): "Dog list" and "Packing list for Maine" are Lists; "Make a list of gifts" isn't.

**N5. Weeknights.**
- These are Mon–Fri, like weekdays: weeknight(s), week night(s), week day(s), "every/each week night", "on weeknights", "weeknightly".
- "weekends at 9am" is Sat+Sun.
- A days task keeps its time.
- "Weeknight dinner ideas" stays a name.
- A days task set up midweek needs only the days left this week (`goalOpenWeekdays`).

**N6. The new task field.**
- Return runs Smart Add's rules whenever they read anything (`SmartAddReading.returnRunsSmartAdd`), unless Checkbox was picked. Then the words go in exactly as typed.
- Plain words and pasted lines go in as typed.
- The options panel's Add Task adds the rules' reading at once and never asks the model. In TaskRowCard.swift that's `smartAdd(rulesOnly: true)`: `SmartAddReading.rulesTask` into `finishSmartAdd`.
- A picked type and mode last for one task only.
- The panel opens with Smart Add's picks, including a days task's days (`AddTaskRowCard.panelPlanDays`). Changing them sets `goalWeekdays`/`goalDays`.

## Read first, in this order

### 1. The spec
Read `/Volumes/T7/Scratch/logic-test-2026-12-16/Marisol/project/CLAUDE.md`. Search for these:
- **Goals take no time**, **New task field**, "ActionWords", "weeknight", "namesAList", "A day gone by", "Days tasks";
- **Reminders off, a task at a time**, "Remind Me Tomorrow";
- Missed dates, Deadlines ("staysUntilDone"), Hide Until, Every Week.

Help's words are in `project/Tasquel/HelpSheet.swift`. A rule the spec states that the code breaks is a bug. A rule only the code has is worth a line in your report.

### 2. What changed
Read `/Volumes/T7/Scratch/logic-test-2026-12-16/Marisol/changes-since-cad118d.diff` and the notes above. The plan, with suspected collisions T1–T8, is at `/Volumes/T7/Scratch/logic-test-2026-12-16/plan.md`.

### 3. Your harness
It's in `project/TasquelTests/`: `LogicTestDec14Harness.swift`, on top of Dec13, Dec12, `LogicTest13LateHarness.swift`, `LogicTest13Harness.swift` and `LogicTestHarness.swift`. Every tester shares it.

Start a phone with `LogicPhone(clock: TestClock(y, m, d, hour:, timeZone:))`. Its steps:
- **Time:** `pass(days:hour:)`, `comeBack()`, `fly(to:)`, `relaunch()`, `passWhileOpen(hours:)`.
- **Looking:** `week`, `today`, `card(_)`, `tasks(_)`, `find(_:in:)`, `view(weeksAhead:)`, `viewToday()`, `store.weekOverview(for:)`, `store.weekRollUp()`.
- **Adding:**
  - `pressReturn(_:in:pickedType:)`: Return, as the new field does.
  - `smartAdd(_:in:model:)`: ✨, with an optional Apple Intelligence answer to replay.
  - `addTyped(…)`: as typed, with what was picked.
- **Changing:** `tap`, `pickMode`, `pickDay`, `switchReminders`, `moveTo`, `setTime`, `setCustomAlert`, `setDate`, `answerHideUntil`, `delete`, `undo`, `markDone`/`snooze`, `alerts(for:)`, `waitFor`, `typeAmount`, `skip`/`startSkip`/`countdownEnds`, `setSundayWeeks(_:)`, `bringFromLastWeek`, `reminders(for:)`.

**No step exists yet for the panel's Add Task or for a type change.** Write those helpers in your own file, making the same calls the app makes:
- For the panel, read `smartAdd(rulesOnly:)` and `finishSmartAdd` in `TaskRowCard.swift`.
- For a type change, read the options' type picker in `TaskOptionsPicker.swift`, which calls `store.updateTaskType`, `store.setGoalTarget` and `store.setGoalStep`.

Read each step's code before using it.

`checkToday(_:)` tests invariants 1–36. `checkTodaySurvivesRelaunch(_:)` compares a relaunched store. Don't edit the harness or copy it into your file. If you think an invariant is wrong, say so in your report.

### 4. Already known: don't rediscover these
- The week's title reads the real clock.
- A Custom… alert spent before Hide Until moved its task isn't moved with it.
- A deadline typed on a later week's page, dated before that week, gets no date (Rosa).
- A renamed January copy (LogicTest12FixTests 7).
- Desmond's sink and his Settings reminder.
- Nadia's premium reminders.
- Jamal's "weekdays" typed line: `checkKept` on a word read into days.
- A carried copy of an unanswered task doesn't ask Hide Until. JB chose this.

Earlier runs saw these harness false failures:
- `checkKept` on words in fields it doesn't read (time units, days words);
- invariant 12 on a snoozed Custom… alert.

Tell such a failure apart from a real one.

### 5. Code that reads the real clock
`beginSkip`'s countdown, ContentView's `today`, `TaskNotifications.didReceive`'s fallback, `Week.displayTitle`, the parser's language, and the NLTagger in `ActionWords` (the device's language).

## How to test
- **Drive the store the way the UI does.** Find the control's code, and make the same calls in the same order.
  - Setting a field directly is a path no user can take. Do it only where no control reaches the state, and say so in the test's name. Old saved data is one such state, such as a time saved on a goal before 2026-12-15.
- **Typed lines go through `pressReturn`, `smartAdd`, your panel helper, or `addTyped`.** Never set a name directly. After each one, run `checkKept`.
- **Run `checkToday("<scenario>, step <n>")` after every step,** and `checkTodaySurvivesRelaunch` at the end of every scenario.
- **Use `pass(days:)` only.** Never go back in time.
- **Write one `@Test` per scenario,** carrying Marisol's data forward. Use one phone, or replay the earlier steps in a helper, as the Dec 13 and Dec 14 persona files do.
- **For every failure, write a minimal `@Test("Repro: …")`.**

## Your scenarios
1. **Weeknights set up midweek, Mar 3 → Mar 14** (N5, T3, T8).
   - Press Return on each of these:
     - "study for cfp every week night at 9pm";
     - "Practice exam weekends at 8am";
     - "Weeknight dinner ideas" (is it a name?);
     - "run 3 miles every weeknight" (a goal with an amount: does it lose the time? T1);
     - "Read 30 pages a day".
   - Check that the days task needs only Wed–Fri this week (`goalOpenWeekdays`). Tick a day, and miss Thursday.
   - Roll the week over (Mon Mar 8). Is it the full Mon–Fri again? What do Last Week's Goals rows say ("2 of 3 days"?)?
   - On Friday, snooze the 9 PM study alert with Remind Me Tomorrow. The next one is Monday: what comes?
   - Cross DST on Mar 14 with the 9 PM alert pending.
2. **A days task turned into a goal and back, Mar 15 → Mar 27** (N1, T1, T2).
   - Set up the study task with its 9 PM time, a pending snooze and a Custom… alert.
   - Give it a target with a unit ("2 hours", through the goal editor's calls), so it's no longer a days task. Is the time hidden, and the alerts gone?
   - Change it back to once a day without a unit. Do the time, the snooze and the Custom… alert come back?
   - Switch Reminders off before the change, and on after it.
   - Make the run goal a checkbox (a type change). Does a time ever typed on it come back, one she never saw?
   - Move it to Study and back with Move to….
3. **Days on dated tasks, and Sunday weeks, Mar 27 → Apr 2** (N3, T7).
   - On Friday, type "submit lab grades thursday". It's a day gone by: does it get next week's date and stay here, with no pop-up?
   - Then `pickDay` Wednesday on it. Does it keep the date that day gives?
   - Do the same on an Every Week task (`setDate` with Every Week), on a Repeating task, and on a goal.
   - On Sat Mar 27, switch to Sunday weeks with all of this in place. Check the dates, the days and the weeknight days task.
4. **Away for spring break, Apr 2 → Apr 18.**
   - `pass(days: 7)` without opening the app.
   - Check Last Week after the gap: the weeknight days task, the run goal, the carried lab grades.
   - Bring one task back.
   - Relaunch at the end.

Aim at the plan's collisions that your scenarios name, and say whether each one happened.

## Your setup
It's yours alone. Another tester runs at the same time on their own copy.
- **Project copy:** `/Volumes/T7/Scratch/logic-test-2026-12-16/Marisol/project`
- **Your test file:** `/Volumes/T7/Scratch/logic-test-2026-12-16/Marisol/project/TasquelTests/PersonaMarisolTests.swift`, with suite `PersonaMarisolTests` (`@MainActor @Suite(.serialized)`).
  - Follow the Dec 14 files in the real project's `reviews/logic-test-2026-12-14/tests/`. They're read-only there.
- **Simulator:** `B5744EB5-E6E4-42FD-A797-02B371571179`
- **Derived data:** `/Volumes/T7/Scratch/logic-test-2026-12-16/Marisol/derived`. The first run builds, which takes a few minutes.

```
cd /Volumes/T7/Scratch/logic-test-2026-12-16/Marisol/project
caffeinate -dims xcodebuild test -project Tasquel.xcodeproj -scheme Tasquel \
  -destination 'platform=iOS Simulator,id=B5744EB5-E6E4-42FD-A797-02B371571179' -derivedDataPath /Volumes/T7/Scratch/logic-test-2026-12-16/Marisol/derived \
  -parallel-testing-enabled NO -only-testing:TasquelTests/PersonaMarisolTests > /Volumes/T7/Scratch/logic-test-2026-12-16/Marisol/shots/run.log 2>&1
grep -E "error:|✘|Test run with" /Volumes/T7/Scratch/logic-test-2026-12-16/Marisol/shots/run.log | tail -60
```

- `grep -A1 "recorded an issue" … | grep "↳"` lists the failed checks' messages.
- **Check "Test run with N tests" every time.** An `-only-testing` name that matches nothing still says TEST SUCCEEDED.
- Give Bash a timeout of up to 600000 ms, and run in the foreground. Use `test-without-building` when only data changed, not the file.

## Rules
- Use only your copy and your simulator.
  - Never touch `/Volumes/T7/Design/JB Portfolio/SYMONYM/Tasquel/Tasquel`, another simulator or a device.
  - Don't `pkill` simulators or xcodebuild by name.
- No network.
- The shell is macOS bash 3.2: no heredoc inside `$(...)`.
- With a load average in the hundreds (`uptime`), wait a few minutes rather than retrying.

## Report
Your final message is the report. Don't write it to a file.
1. **Per scenario:** what Marisol did; which checks failed, at which steps; and any surprises, even where no check failed.
2. **Findings,** one block each:
   - what happened, in a user's words;
   - what you expected (with the spec's line), and what you got;
   - the repro's name;
   - your guess at the cause (file:line), and whether it's new since cad118d (from the diff);
   - **whether it's a collision:** name both rules, and what each option would mean;
   - how sure you are that it's the app and not your test.
3. **Spec silent:** questions about behavior the spec doesn't cover.
4. **Invariants** you'd add, or think are wrong.
5. **Coverage:** which of T1–T8 your scenarios reached.
6. **Your test file's path,** and how many checks ran and failed in your last full run.

Aim to finish within about 60 minutes. A scenario that finds nothing is a result too.
