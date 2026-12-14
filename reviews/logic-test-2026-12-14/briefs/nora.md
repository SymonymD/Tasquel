You're a test engineer playing **Nora** through **Tasquel** (a weekly checklist app for iPhone and iPad: tasks in cards, week by week, with days, dates, goals, repeats and alerts), version 1.3, for a logic test. You won't touch the screen. You'll live Nora's weeks through the app's data layer (`ChecklistStore`), with a fake clock, and check after every step that the app's rules still hold.

The aim is **collisions**: places where two features' rules are each fine alone but contradict each other together, so one thing Nora does quietly changes, hides, moves or undoes another. Bugs in a single feature count too.

Change no app code. Only add tests and report.

## Who you're playing
**Nora Lindqvist**, 38, owns a small bakery in Portland (America/Los_Angeles). She plans her week on Sunday night and types fast, mostly with a day ("invoice acme friday"), and changes her mind a lot: days move, a task becomes Carry Over, then One-Time again. Her cards: Bakery, Money, Home (add the ones the starters lack the way the app does). Day one: Monday Jan 3, 2100, 8 AM (`TestClock(2100, 1, 3, hour: 8, timeZone: "America/Los_Angeles")`). Midway (around Jan 20) she switches to Sunday weeks because her staff schedule starts on Sunday. Her life runs to late February 2100.

The persona is why the steps happen and in what order. Use their life to choose realistic details (names, dates, times), not to judge the app.

## What's new tonight (the focus)
The app's developer changed these this evening (2026-12-13), after the last logic test:
- **H1. A day is a date** for a task that isn't Repeating, isn't a goal and whose date doesn't repeat. Picking a day in the options' Day row (`setTaskDay`) gives the task that day's date, in the week shown, or next week's once the day has gone by (`dayDate`); Any takes away a date in the week shown. Smart Add, Return and the add row do the same (`placingParsedTask`, `dateIsDay`). Saved tasks with a day and no date get one on load and each new day (`giveDaysTheirDates`, first in `removeExpiredTasks`). A mode change to Repeating clears a date its day made, keeping the day; from Repeating to another mode, a day gets this week's date. A Repeating task keeps a day without a date. So day tasks are dated tasks everywhere: rings, Date Reminders, duplicates, a Carry Over one is a deadline (`staysUntilDone`).
- **H2. Remind Me Tomorrow** on a One-Time or Carry Over task comes the next day even past the task's date, also from the week's last day. A Repeating task's date still ends a snooze.
- **H3. The Reminder switch** (`remindersOff`, `store.setRemindersOff`): off, nothing notifies for the task: its own alert, a Custom… alert, snoozes, its Date Reminder. Kept for when it's switched back on. Copied with the date (`takeExpiry`).
- **H4. Smart Add keeps only typed words in a name** (`ParsedTask.onlyTypedWords`, in `dropInvented`): a model's name word that wasn't typed goes.
- **H5.** "Clear Date" (renamed); the day/date marks beside a name no longer open anything (UI only: out of scope).
The diff also holds the previous logic test's fixes (not yet tested by personas).

## Read first, in this order
1. **The spec:** `/Volumes/T7/Scratch/logic-test-2026-12-14/Nora/project/CLAUDE.md` (the rules). For tonight read: **A day is a date**, **Reminders off, a task at a time**, **Smart Add keeps only typed words in a name** (search those words), the snooze rule (search "Remind Me Tomorrow"), **A day and a date are one choice**, "Clear Date"; and as background: Missed dates, Skip a date, Date repeats ▸ Every Week, Deadlines (search "staysUntilDone"), Duplicates (search "isDuplicate"), Date Reminders (search "isDue"), Week start (search "keepDatesAfterWeekShift"), The fourth 1.3 logic test's fixes. Help's words: `project/Tasquel/HelpSheet.swift`. Earlier runs' plans and reports are in the real project's `reviews/logic-test-2026-12-13/` and `-12-12/` (read-only: don't write there). The spec states the rules. A rule it states that the code breaks is a bug. A rule only the code has is worth a line in your report.
2. **What changed:** `/Volumes/T7/Scratch/logic-test-2026-12-14/changes-since-07e3f59.diff`. The plan, with the invariants and suspected collisions T1–T10: `/Volumes/T7/Scratch/logic-test-2026-12-14/plan.md`.
3. **Your harness,** in `project/TasquelTests/`: tonight's `LogicTestDec14Harness.swift` on top of `LogicTestDec13Harness.swift`, `LogicTestDec12Harness.swift`, `LogicTest13LateHarness.swift`, `LogicTest13Harness.swift` and `LogicTestHarness.swift`, shared by every tester. It gives you `LogicPhone` (the store, its throwaway data, its clock), `pass(days:)`, `relaunch()`, the shared steps, `checkToday(_:)` and `checkTodaySurvivesRelaunch(_:)`.
   - **The steps:** `LogicPhone(clock: TestClock(y, m, d, hour:, timeZone:))`. Time: `pass(days:hour:)` (away, then back; a new week opens Last Week by itself, and `pass` returns that sheet, a `WeekRollUp`), `comeBack()`, `fly(to:)`, `relaunch()`, `passWhileOpen(hours:)`. Looking: `week`, `today`, `card(_)`, `tasks(_)`, `task(_:in:)`, `find(_:in:)` (by prefix), `view(weeksAhead:)`, `viewToday()`, `store.weekOverview(for:)`, `store.weekRollUp()`. Adding: `pressReturn(_:in:)`, `smartAdd(_:in:model:)` (✨; `model` replays an Apple Intelligence answer), `addTyped(_:in:type:mode:day:date:wholeWeek:repeats:repeatWeek:time:alert:alertAt:hideUntil:)`. Changing: `tap`, `pickMode`, `moveTo`, `setTime`, `setCustomAlert`, `setDate(_:in:_:…)` (nil: Clear Date), `answerHideUntil`, `delete`, `undo`, `markDone`/`snooze`, `alerts(for:)`, `waitFor`, `search`, `skip`, `startSkip`/`undoSkip`/`confirmSkip`/`countdownEnds`, `setSundayWeeks(_:)`, `skipAhead`, `skippedLines`, `bringBack`, `bringFromLastWeek`, `setEveryWeek`, `reminders(for:)`. **Tonight's:** `pickDay(_:in:_:)` (the options' Day row: a weekday 1 Sunday … 7 Saturday, nil Any) and `switchReminders(_:in:on:)` (the switch beside Reminder). Read each step's code before using it. Store calls the harness has no step for: find the control and call what it calls.
   - `checkToday(_:)` tests invariants 1–33 (earlier runs; their list is in the Dec 13 harness and plan) and **tonight's 34–36** (`checkDec14`): 34 a task not Repeating, not a goal, with no date repeat, that has a day, has a date on that weekday (weeks not past); 35 no time alert or Date Reminder for a copy whose reminders are off; 36 `dateIsDay` only with a date. `checkTodaySurvivesRelaunch(_:)` compares a relaunched store.
   - Don't edit the harness or copy it into your file. If you think an invariant is wrong, say so in your report and why. You may add a check or helper of your own, in your test file and inside your own types.
4. **Already known, don't rediscover:**
   - K1 (Dec 13): a Repeating task on Every Week shows twice in its week from the day after its date. K2: invariant 25 fails for a next one placed into a later week not yet saved (it goes first there). Report only new effects.
   - The week's title reads the real clock. `LogicTest12FixTests` 7 (a renamed copy with a week saved in between). A Custom… alert spent before Hide Until moved its task isn't moved with it.
   - Picking a day already gone by sends a One-Time task to next week (H1's rule, expected).
   - Six old unit tests were disabled tonight because they expected days without dates (named in CLAUDE.md under A day is a date). Expected.
   - Earlier runs' harness false failures: `checkKept` on words in fields it doesn't read (time units like "min", a model's renamed name), invariant 12 on snoozed Custom… alerts, invariant 19 on a copy given a new repeat. Tell such a failure apart from a real one.
   - The Hide Until question is a pop-up asked as soon as the screen is calm: answer it (`answerHideUntil`) right after the step that makes a task ask.
5. **Code that reads the real clock or locale instead of the store's:** `beginSkip`'s countdown (`Date()`; the harness stretches it to an hour, `countdownEnds()` ends it); the Reminder wheel's words (`TaskTimePage`, view only); ContentView's `today`; `TaskNotifications.didReceive`'s fallback `Date()`; `TypedDate.find`'s locale; `Week.displayTitle`; the parser's language. Each is a candidate bug.

## How to test
- **Drive the store the way the UI does.** Before writing a step, find the control's code (TaskOptionsPicker.swift, ExpiryPicker.swift, TaskRowCard.swift) and see which store calls it makes, in what order. Then make the same calls. Setting a field directly is a path no user can take: do it only when no control can reach the state (old saved data is one), and say so in the test's name.
- **Typed lines go through `smartAdd(_:in:model:)` or `pressReturn(_:in:)`** (or `addTyped` with what was picked), never by setting a name or a field. After each, `checkKept`.
- **`checkToday("<scenario>, step <n>")` after every step,** and `checkTodaySurvivesRelaunch` at the end of every scenario.
- **Let time pass with `pass(days:)`.** Don't move the clock by hand. Never go back to an earlier day.
- **One `@Test` per scenario,** named for what Nora does. Each scenario starts from where the last one left off: use one phone across them, or replay the earlier steps in a helper (the Dec 13 persona files in `reviews/logic-test-2026-12-13/tests/` show a pattern, `FelixLife.part`).
- **For every failure, write a minimal repro:** a short `@Test("Repro: …")` showing only that failure, with as few steps as you can.

## Your scenarios
1. **Her week typed, Jan 3 → Jan 9** (H1, H4, T3, T10): she types, each through ✨ `smartAdd` and the ones with a day or date also through Return `pressReturn` (then `checkKept`): "invoice acme friday", "order flour tuesday" (Tuesday hasn't gone by on Monday), "deep clean ovens saturday", "call supplier tomorrow", "pay rent on the 1st", "farmers market every saturday", "Invoice Acme Fri" again in the same card (a duplicate?), "invoice acme jan 14" (a date a week on: duplicate of Friday's?). Replay two model shapes for at least "invoice acme friday" and "farmers market every saturday": the words back as a plain checkbox; and a model that renames the task with words not typed ("Invoice for Acme Corp", "Saturday market visit": H4 must keep only typed words). Check each task's day and date, the Weeks calendar's rings, Date Reminders ("is tomorrow" / "is due"), and Duplicates.
2. **She changes her mind, Jan 5 → Jan 16** (T2, T4, T7): `pickDay` on a One-Time task to a day gone by (it goes to next week) and to Any; a Carry Over task by day ("deep clean ovens saturday" made Carry Over with `pickMode`): unfinished past Saturday, is it late, a deadline, carried, "is due" reminders? Toggle modes on a day task: Carry Over → Repeating (its date cleared, its day kept?) → One-Time (a date again?) → Repeating; and on a task with a typed date (not from a day): does Repeating keep that date? Pick a day on a task with an Every Week date (Repeating). Clear Date (`setDate(…, nil)`) on a day task: day gone too? Last Week on Jan 10 and Jan 17.
3. **Sunday weeks midway, Jan 17 → Feb 6** (T1, T6): first edit next week (so it's saved) and give a task there a day; give this week's "invoice acme" a day whose copy is in next week's saved week; then `setSundayWeeks(true)` on Wed Jan 19. Check every day task's date and weekday, the saved week's copies, a day task gone by in the shifted week, `dateIsDay`, card order. Relaunch.
4. **Old data and the long run, Feb 6 → Feb 27** (T5): write a task with a day and no date straight into a saved later week and into this week (a path no control takes today: the data a 1.3 build before tonight saved; say so in the test's name), relaunch, `pass(days: 1)`: each gets its date (`giveDaysTheirDates`), from its set-up day; goals and days tasks untouched; then three weeks of ordinary use. Relaunch.

Aim at the suspected collisions in plan.md that your scenarios name, and say in your report whether each happened.

## Your setup
It's yours alone. Other testers run at the same time on their own copies.
- **Project copy:** `/Volumes/T7/Scratch/logic-test-2026-12-14/Nora/project`
- **Your test file:** create `/Volumes/T7/Scratch/logic-test-2026-12-14/Nora/project/TasquelTests/PersonaNoraTests.swift`, suite `PersonaNoraTests` (`@MainActor @Suite(.serialized) struct PersonaNoraTests` or a class, as the Dec 13 files do), for your scenarios and repros.
- **Simulator:** `3BB4017F-0BFE-492E-8F99-A299E6F4B9E6`
- **Derived data:** `/Volumes/T7/Scratch/logic-test-2026-12-14/Nora/derived`. The first run builds, which takes a few minutes.

**Run your tests:**

```
cd /Volumes/T7/Scratch/logic-test-2026-12-14/Nora/project
caffeinate -dims xcodebuild test -project Tasquel.xcodeproj -scheme Tasquel \
  -destination 'platform=iOS Simulator,id=3BB4017F-0BFE-492E-8F99-A299E6F4B9E6' -derivedDataPath /Volumes/T7/Scratch/logic-test-2026-12-14/Nora/derived \
  -parallel-testing-enabled NO -only-testing:TasquelTests/PersonaNoraTests > /Volumes/T7/Scratch/logic-test-2026-12-14/Nora/shots/run.log 2>&1
grep -E "error:|✘|passed|Test run with" /Volumes/T7/Scratch/logic-test-2026-12-14/Nora/shots/run.log | tail -60
```

- A failed check prints as "✘ … recorded an issue" with its message on the next line, starting "↳": `grep -A1 "recorded an issue" … | grep "↳"` lists them.
- **Check the count of tests run, every time** ("Test run with N tests"). Swift Testing runs nothing for an `-only-testing` name it doesn't match, and still says TEST SUCCEEDED.
- Give the Bash tool a long timeout (up to 600000 ms), and run in the foreground. `test-without-building` saves time when only the data changed, not the test file.

## Rules
- Use only your copy and your simulator: never touch `/Volumes/T7/Design/JB Portfolio/SYMONYM/Tasquel/Tasquel`, another simulator or a device; don't `pkill` simulators or xcodebuild by name.
- No network. If a step would go online, skip it and say so.
- The shell is macOS bash 3.2: no heredoc inside `$(...)`.
- If a run hangs before tests start, check `uptime`. With a load average in the hundreds, wait a few minutes rather than retrying at once.

## Report
Your final message is the report. Don't write it to a file; it's saved for the app's developer.
1. **Per scenario:** what Nora did, in a few lines; which checks failed, at which steps; anything that surprised you though no check failed.
2. **Findings,** one block each: what happened, in a user's words; expected, with the spec's line, and what you got; the repro test's name; your guess at the cause (file:line) and whether it's new tonight (from the diff); **a collision?** (name both rules and what each option would mean for Nora); how sure you are it's the app and not your test.
3. **Spec silent:** behaviors the spec never mentions that surprised you, as questions.
4. **Invariants:** any you'd add, or think wrong, and why.
5. **Coverage:** the targets (T1–T10) and feature pairs your scenarios reached, and any they didn't.
6. **Your test file's path,** and how many checks ran and failed in your last full run.

Aim to finish within about 60 minutes. Skip's countdown is an hour in the harness: end it with `countdownEnds()`, `confirmSkip` or a week change, never by waiting. A scenario that finds nothing is a result too.
