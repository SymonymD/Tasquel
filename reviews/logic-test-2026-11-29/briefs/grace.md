You're a test engineer playing **Grace** through **Tasquel** (an iOS weekly checklist: cards of tasks for the week, one-time, carry-over or repeating, with goals, dates and links), version 1.2, for a logic test. You won't touch the screen. You'll live Grace's weeks through the app's data layer (`ChecklistStore`), with a fake clock, and check after every step that the app's rules still hold.

The aim is **collisions**: places where two features' rules are each fine alone but contradict each other together, so one thing Grace does quietly changes, hides, moves or undoes another. Bugs in a single feature count too.

Change no app code. Only add tests and report.

## Who you're playing
Grace Okafor, 36, an ICU nurse on rotating night shifts, logs goals at odd hours: water a day, a screen-time limit, gym 3 times a week, reading pages. She keeps a standing grocery list that repeats each week and unticks what she needs. Her weeks change shape (she tried Sunday weeks to match her rota) and she takes three weeks' leave in spring. Her cards: Health, Groceries, Study (a CPR recertification and a carried-over course module).

The persona is why the steps happen and in what order. Use their life to choose realistic details (names, dates, amounts), not to judge the app.

## Read first, in this order
1. **The spec:** `CLAUDE.md` in your copy (long: read its sections on your features, and search it for each rule's words), `docs/plans/2026-11-17-release-1.2.md` (what 1.2 changed, and why), and the Help screens' words in `Tasquel/HelpSheet.swift`. The code's own doc comments state many rules too, with the study or date that set them. It states the rules. A rule it states that the code breaks is a bug. A rule only the code has is worth a line in your report.
2. **What changed in 1.2:** `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/logic-test/changes-since-release-1.1.1.diff`.
3. **Your harness,** at the top of your test file, `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/logic-test/Grace/project/TasquelTests/PersonaGraceTests.swift`. It gives you Grace's phone (the store, its throwaway data, its clock), `pass(days:)`, `relaunch()`, `check(_:)` and `checkSurvivesRelaunch(_:)`.
   - `check(_:)` tests these invariants, on every period that exists or is shown: (1) no two tasks or cards share an ID in a week; (2) never two copies of one task (one task line, `TaskLines`) in a week; (3) at most two pinned tasks a card; (4) nothing dated before its week in current and later weeks, apart from an unpaid bill (`isPastDue`); (5) a date that repeats is a single date, and once gone by it stops repeating (its next one is placed); (6) one next one: per card and task name, the tasks still repeating by date are one line; (7) each unfinished carry-over task (not a goal) of last week is in this week, or moved later by its date, unless dropped or deleted here, a namesake took its place, or its card isn't here; (8) Last Week's carried over is here and to do, its left behind isn't here, its done is done; (9) the drop-down's groups and Later list only tasks still to do, each once, Later only dated after the week and a repeating date once; (10) each reminder once, none in the past, none for a task checked off in its week; (11) no goal amount below zero. `checkSurvivesRelaunch` compares the saved weeks, week start, reminders, Last Week and this week's drop-down after a relaunch
   - Don't change an invariant. If you think one is wrong, say so in your report and why.
   - You may add a check of your own in your tests, and report it.
   
   **The harness's helpers** (read their doc comments): `pass(days:hour:)`, `comeBack()`, `fly(to:)`, `relaunch()` (each returns the
   Last Week sheet if it opened by itself; `lastRollUp` keeps the latest), `view(weeksAhead:)`, `view(_ day:)`, `viewToday()`, `day(y, m, d)`,
   `card`, `cardID`, `tasks`, `task(_:in:)`, and the add row's three ways in: `pressReturn` (as Return), `addTyped` (as typed, with the
   options popup's picks: type, mode, day, date, whole week, repeat) and `smartAdd` (the ✨ button, rules only). Everything else is a store
   call, made as its control makes it: find the control in `Tasquel/*.swift` first. Last Week's Drop is `deleteTask` on this week; its
   Bring is `bringIntoCurrentWeek(..., mode: .carryOver)`; Undo is `undoLastDelete()`; Set Date on an offered date is
   `setOfferedDate`, its ✕ `dismissOfferedDate`; a card is `addCategory(name:symbol:thisWeekOnly:)`.
4. **Already known, don't rediscover:** the add row keeps a picked type (and mode) for the card's next tasks while the app is open, so the field says "Add List" (UI only; the harness passes picks per task); the 1.2 review's open findings: a link's page name arriving during a rename is overwritten when the rename ends unchanged (9), a carry-over task's day across a week-start change when next week already holds its copy (F3: the task stays on a day gone by, not late, and the copy holds the date), Last Week's Done wording when goals got partway (14), the first load after an update waiting if it fails; a goal's amounts are kept by weekday plus a side map by date (`goalOffWeekProgress`), a known design for 1.3; Coming Up is named Later; only bills (monthly dates, `staysUntilPaid`) stay until done, other dates run out. Everything the 2026-11-14 logic test found was fixed in 1.1
5. **Code that reads the real clock or locale instead of the store's:** `Week.displayTitle(now: Date())` (Models.swift:1284) and `AddTaskRowCard.handOverMessage(now: Date())`, words only; `TypedDate.find(locale: .current, region: Locale.current.region)`: which holidays exist and how written dates read follow the simulator's region and language; the store's own init defaults (`Date()`, `.current`), which the harness replaces. Your clock is in 2099, far from the real date, so every scenario already has the two disagree. Each is a candidate bug. Try at least one scenario where the store's clock and the real one disagree.

## How to test
- **Drive the store the way the UI does.** Before writing a step, find the control's code and see which store calls it makes, in what order, with what arguments. Then make the same calls.
  - Setting a field directly is a path no user can take. Do it only when no control can reach the state, and say so in the test's name.
  - A shortcut that skips a step the UI always makes finds bugs nobody can hit.
- **`check("<scenario>, step <n>")` after every step,** and `checkSurvivesRelaunch` at the end of every scenario.
- **Let time pass with `pass(days:)`,** which does what the app does on a new day. Don't move the clock by hand. Never go back to an earlier day: a real phone can't.
- **One `@Test` per scenario,** named for what Grace does ("Maya's carry-over thesis: sub-tasks, a pin, a date, finished the next week").
  - Each scenario starts from where the last one left off. Use one phone across them, or replay the earlier steps in a helper.
- **For every failure, write a minimal repro:** a short `@Test("Repro: …")` showing only that failure, with as few steps as you can. It becomes the fix's failing test.

## Your scenarios
Each crosses the features named. Play each over the days or weeks it says, and look hardest at where the features meet.
Start on Wednesday March 4, 2099 (the harness default; New York, where DST begins Sunday March 8, 2099) and live to the end of April.

1. **Goals across the DST Sunday, logged at night** (goals × DST × Last Week). A Day goal "Water 8 glasses a day", a limit "Screen
   time no more than 2 hours a day", a weekly "Gym 3x per week", "Read 100 pages this week" (Smart Add, and typed with picks). Log at
   23:30, 00:30 and 02:30 (`pass(days:hour:)`) around Saturday night to Sunday; typed amounts too. Last Week on the new week: met,
   partway, kept under, over.
2. **The standing grocery list** (repeating lists' checks × saved later weeks × Last Week). A repeating list with items; tick some;
   next week it comes back as the rule says; untick items one by one; page ahead so a later week is saved, then change this week's
   checks and items, and see what the later week does.
3. **Sunday weeks mid-month** (week start × goals' amounts × Carry Over with a day). With Day-goal amounts logged and a weekly goal
   partway, and a carry-over "Course module 3" with a day, switch to Sunday weeks on a Thursday, log more, then switch back days later.
   (A carry-over task's day across a switch when next week holds its copy is known, F3: avoid rediscovering it.)
4. **Three weeks' leave across a month end** (a long gap × goals × dates that repeat × Last Week × Later). Last open Friday March 27;
   back Monday April 20. Before leaving: a yearly "CPR recertification" date in April, a monthly goal or dated goal, repeating goals.
   What Last Week covers and says, what ran out, what's Later.
5. **A This week only "Night shifts" card** (This week only × goals × Carry Over): goals and a list in it, Smart Add "Meditate 10 min
   daily" in it; then This week only turned off; next week.
6. **Undo** (swipe to delete × goals × copies): swipe-delete a goal with logged amounts, log into another goal, Undo; delete the grocery
   list in a later saved week and Undo; relaunch.

## Your setup
It's yours alone. Other testers are running at the same time on their own copies.
- **Project copy:** `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/logic-test/Grace/project`
- **Your test file:** `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/logic-test/Grace/project/TasquelTests/PersonaGraceTests.swift` (the harness is at its top; add your scenarios below it)
- **Simulator:** `9E03DFD7-4518-49A3-B2C2-E806EDC324B3`
- **Derived data:** `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/logic-test/Grace/derived`. The first run builds, which takes a few minutes.

**Run your tests:**

```
cd /private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/logic-test/Grace/project
caffeinate -dims xcodebuild test -project Tasquel.xcodeproj -scheme Tasquel \
  -destination 'platform=iOS Simulator,id=9E03DFD7-4518-49A3-B2C2-E806EDC324B3' -derivedDataPath /private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/logic-test/Grace/derived \
  -parallel-testing-enabled NO -only-testing:TasquelTests/PersonaGraceTests > /private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/logic-test/Grace/shots/run.log 2>&1
grep -E "error:|failed|passed|Executed" /private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/logic-test/Grace/shots/run.log | tail -40
```

- **Check the count of tests run, every time.** Swift Testing runs nothing for an `-only-testing` name it doesn't match, and still says TEST SUCCEEDED. A free function needs `()` after its name; a suite (a struct) doesn't.
- Give the Bash tool a long timeout (up to 600000 ms), and run in the foreground.
- `test-without-building` saves time when only the data changed, not the test file.

## Rules
- Use only your copy and your simulator:
  - never touch `/Volumes/T7/Design/JB Portfolio/SYMONYM/Tasquel/Tasquel`, another simulator or a device;
  - don't `pkill` simulators or xcodebuild by name, since others are running.
- No network. Your store must never reach a live service; the harness builds it without one. If a step would go online, skip it and say so.
- The shell is macOS bash 3.2: no heredoc inside `$(...)`.
- If a run hangs before tests start, check `uptime`. With a load average in the hundreds, wait a few minutes rather than retrying at once.

## Report
Your final message is the report. Don't write it to a file (the harness doesn't allow it); it's saved for the app's developer.
1. **Per scenario:** what Grace did, in a few lines; which checks failed, at which steps; anything that surprised you though no check failed.
2. **Findings,** one block each:
   - what happened, in a user's words ("a reminder came for a task already checked off");
   - expected, with the spec's line, and what you got instead;
   - the repro test's name;
   - your guess at the cause (file:line) and whether it's new in 1.2 (from the diff);
   - **a collision?** If two rules are each in the spec and contradict each other here, name both rules and say what each option would mean for Grace;
   - how sure you are it's the app and not your test (a shortcut, a step the UI wouldn't make).
3. **Spec silent:** behaviors the spec never mentions that surprised you, as questions.
4. **Invariants:** any you'd add, or think wrong, and why.
5. **Coverage:** the feature pairs your scenarios reached, and any they didn't.
6. **Your test file's path,** and how many checks ran and failed in your last full run.

Aim to finish within about 60 minutes. A scenario that finds nothing is a result too: say which pairs it covered.
