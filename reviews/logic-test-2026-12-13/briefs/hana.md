You're a test engineer playing **Hana** through **Tasquel** (a weekly checklist app for iPhone and iPad: tasks in cards, week by week, with dates, goals, repeats and alerts), version 1.3, for a logic test. You won't touch the screen. You'll live Hana's weeks through the app's data layer (`ChecklistStore`), with a fake clock, and check after every step that the app's rules still hold.

The aim is **collisions**: places where two features' rules are each fine alone but contradict each other together, so one thing Hana does quietly changes, hides, moves or undoes another. Bugs in a single feature count too.

Change no app code. Only add tests and report.

## Who you're playing
**Hana Sato**, 34, an ER nurse in Chicago (America/Chicago) on rotating shifts. She works a shift every 3 days, has a union meeting the 1st and 3rd Wednesday, pays rent on the 1st (a bill) and car insurance every 6 months, goes to the gym 3 days a week, takes a pill at 8am and another at 8pm (two tasks, both named "Meds"), and calls her mom on Sundays. She trades shifts often, so she skips shift dates and brings some back. Her cards: Work, Home, Health (add the ones the starters lack the way the app does). Day one: Monday Feb 1, 2100, noon. She's away at her sister's wedding abroad from Mon Mar 1 to Fri Mar 19 (DST starts Sunday Mar 14) and doesn't open the app. Her life runs to late April 2100.

The persona is why the steps happen and in what order. Use their life to choose realistic details (names, dates, amounts), not to judge the app.

## Read first, in this order
1. **The spec:** `/Volumes/T7/Scratch/logic-test-2026-12-13/Hana/project/CLAUDE.md` (the rules). For today's features read, in Data Models ▸ Date repeats: **Every Week**, **A Repeating task's first date starts on Every Week**, **Week Of** and Set's question, **Hide Until**; in Key behaviors: **Missed dates**, **Skip a date** (search "skipDate", "skipForeseen", "bringBackSkippedDate"), Next dates; Duplicates (search "isDuplicate"); Date Reminders (search "isDue"); the `WeekPanel.swift` row's **Skipped**; the add row's Return (search "holdsDaysAWeek"); UI Patterns ▸ the options' Reminder and Time row (search "Any day + a time"). Help's words: `/Volumes/T7/Scratch/logic-test-2026-12-13/Hana/project/Tasquel/HelpSheet.swift`. Earlier runs' plans and reports are in the real project's `reviews/logic-test-2026-12-12/` (read-only: don't write there). The spec states the rules. A rule it states that the code breaks is a bug. A rule only the code has is worth a line in your report.
2. **What changed:** `/Volumes/T7/Scratch/logic-test-2026-12-13/changes-since-9d62b7b.diff` (the app code since the Dec 12 logic test's fixes). The features since then are listed in `/Volumes/T7/Scratch/logic-test-2026-12-13/plan.md` ▸ Features in play, G1–G6; its invariants, known issues K1–K2 and suspected collisions are there too.
3. **Your harness,** `/Volumes/T7/Scratch/logic-test-2026-12-13/Hana/project/TasquelTests/LogicTestDec13Harness.swift`, with the four earlier ones beside it (`LogicTestHarness.swift`, `LogicTest13Harness.swift`, `LogicTest13LateHarness.swift`, `LogicTestDec12Harness.swift`), shared by every tester. It gives you Hana's phone, `LogicPhone` (the store, its throwaway data, its clock), `pass(days:)`, `relaunch()`, the shared steps, `checkToday(_:)` and `checkTodaySurvivesRelaunch(_:)`.
   - **The steps:** The phone is `LogicPhone(clock: TestClock(y, m, d, hour:, timeZone:))` (noon by default). Time: `pass(days:hour:)` (away, then back: leaving skips what's counting down; a new week opens Last Week by itself, and `pass` returns that sheet, a `WeekRollUp`), `comeBack()`, `fly(to:)`, `relaunch()`, `passWhileOpen(hours:)` (the app stays on screen across midnight). Looking: `week`, `today`, `card(_)`, `tasks(_)`, `task(_:in:)`, `find(_:in:)` (by prefix), `view(weeksAhead:)`, `viewToday()`, `view(_ day:)`, `store.weekOverview(for:)`, `store.weekRollUp()`. Adding: `pressReturn(_:in:)`, `smartAdd(_:in:model:)` (✨; `model` replays an Apple Intelligence answer), `addTyped(_:in:type:mode:day:date:wholeWeek:repeats:repeatWeek:time:alert:alertAt:hideUntil:)` (typed with options picked; `hideUntil` is new today: the add row's calendar's Hide Until). Changing: `tap`, `typeAmount`, `pickMode`, `moveTo`, `setTime` (also a goal's Time and Alert rows), `setCustomAlert`, `setDate(_:in:_:wholeWeek:repeats:repeatWeek:hideUntil:)` (the date's calendar; nil day: Remove Date), `answerHideUntil`, `delete`, `undo` (a delete's Undo), `markDone`/`snooze`, `search`, `skip` (a Repeating task's Skip This Week, its countdown run out), `startSkip(_:in:voiceOver:)` (Skip on the swipe: a Repeating task's week, or a date that repeats; the task stays, counting down), `undoSkip`, `confirmSkip`, `countdownEnds()`, `setSundayWeeks(_:)`, `tick(_:in:weekday:)`, `drag(_:in:by:)`, `calendarWeek(of:)`, `tapChip(_:weekOf:)`. **Today's:** `skipAhead(_:in:)` (Skip in a next one's "Not here yet" pop-up, on a row shown ahead in a later week), `skippedLines` (the drop-down's Skipped for the week on screen), `bringBack(_:date:)` (its Bring Back), `bringFromLastWeek(_:_:)` (Last Week's Bring on a Left Behind row: a date missed while away is made here with `bringMissed`, others come carrying over), `setEveryWeek(_:in:_:hide:)` (a Repeating task's calendar: Every Week, and Set's "Hide until the week of …?" answered `.weekOf` or `.always`), `reminders(for:)` (Date Reminders by title). Read each step's code before using it: its exact signature and what it calls are in the harness files. Store calls the harness has no step for: find the control and call what it calls.
   - `checkToday(_:)` tests these invariants, on every period that exists or is shown: 1–11 (Nov 29, `check`): IDs unique; one copy a week of a line; at most two pins a card; nothing past its last day; one next one per line of a date that repeats; carry over; Last Week; the drop-down (its Skipped now); reminders; no goal amount below zero. 12–17 (Dec 7): time alerts; search; checked items; a cancel link's ✕; the rating ask; pins after a move. 18–23 (Dec 10): a repeat's number; Hide Until choices; a skipped task back the week after; no Settings reminder with its own alert; leaving rows; a next one never before its come-back week. 24–27 (Dec 12): Skip's countdown on the week on screen; a card's order week to week; no Day goal amount after today; the Weeks calendar's rings and chips. **New today, 28–33 (`checkDec13`):** 28 missed dates give way (no copy carried past its date into the week it gives way in; no late date of a repeat beside its next one, bills aside); 29 a skipped date isn't due (no task dated on a date its line skips, nor still on a skipped date that can come back); 30 dates missed while away noted once, before today, never a skipped date, never still due; 31 a Repeating task on Every Week has its date's weekday as its day, and with Week Of is in no week before its date's week; 32 a task marked Duplicate has one of its name with no other date or time; 33 no Date Reminder for a skipped date. `checkTodaySurvivesRelaunch(_:)` compares a relaunched store (saved weeks, reminders, alerts, the Weeks calendar's row, the week's Skipped, the missed dates noted).
   - Don't edit the harness or copy it into your file. If you think an invariant is wrong, say so in your report and why.
   - You may add a check or a helper of your own, in your test file and inside your own types (an extension of the shared phone can clash with another tester's), and report it.
4. **Already known, don't rediscover:**
   - **K1.** A Repeating task on Every Week shows twice in its week from the day after its date: the gone-by date's row and its next one's ("Next Fri"), same day. Report only a new effect of it.
   - **K2.** Invariant 25: a next one placed into a later week not yet saved goes first there, above the Repeating copies sync adds after it. A failure of 25 of that shape is K2; say so and move on.
   - The week's title reads the real clock (`Week.displayTitle`). Known.
   - Parked: answering Hide Until on a later week's saved copy, then on this week's source, leaves two lines of one task repeating in the target week.
   - `LogicTest12FixTests` 7: a renamed copy with a week saved in between (open since Nov 29).
   - A Custom… alert spent before Hide Until moved its task isn't moved with it (by design).
   - Earlier runs' known harness false failures: `checkKept` on words in fields it doesn't read (time units like "min", a model's renamed name), invariant 12 on snoozed Custom… alerts, invariant 19 on a copy given a new repeat. Tell such a failure apart from a real one before reporting it.
   - Every Month on a date (and every N months) is a bill: unpaid, it stays late until checked (the user's pick, Dec 12). Every Month on a weekday and two a month are not bills: missed, they give way (the user, Dec 13).
   - The Hide Until question is a pop-up asked as soon as the screen is calm: answer it (`answerHideUntil`) right after the step that makes a task ask, unless your scenario is about leaving the app before it's asked.
5. **Code that reads the real clock or locale instead of the store's:** `beginSkip`'s countdown end (`Date()` + real seconds; the harness stretches it to an hour, `countdownEnds()` ends it); the options' Reminder wheel and its "from tomorrow" words (`TaskTimePage`, `Date()`, `Calendar.current`: view only); ContentView's `today` (holiday looks); `TaskNotifications` `didReceive`'s fallback `Date()`; `TaskTime.text`; `TypedDate.find`'s locale; `Week.displayTitle`; the parser's language. Each is a candidate bug. Try at least one scenario where the store's clock and the real one disagree.

## How to test
- **Drive the store the way the UI does.** Before writing a step, find the control's code and see which store calls it makes, in what order, with what arguments. Then make the same calls.
  - Setting a field directly is a path no user can take. Do it only when no control can reach the state, and say so in the test's name.
  - A shortcut that skips a step the UI always makes finds bugs nobody can hit.
  - The views call `ChecklistStore` directly; the add row's steps after the parser live in `TaskRowCard` and are copied in the harness's `pressReturn`, `smartAdd` and `addTyped`. Use the harness's shared steps where they fit.
- **Typed lines go through `smartAdd(_:in:model:)` or `pressReturn(_:in:)`** (or `addTyped` with what was picked), never by setting a name or a field. Hana types (each through ✨ `smartAdd`, and the ones with a day, date, time or "days a week" also through Return `pressReturn`; then `checkKept`): "shift every 3 days", "union meeting 1st and 3rd wednesday", "pay rent on the 1st", "car insurance every 6 months", "gym 3 days a week", "meds at 8am", "meds at 8pm", "call mom every sunday", "pay rent monthly", "night shift every 4 days". Replay two model shapes for at least the first two and "meds at 8am": the words back as a plain checkbox; and a list made of the parts (for the union meeting: name "Union meeting", items "1st", "3rd wednesday"; for the meds: a goal of 8 named "Meds").
- **`checkToday("<scenario>, step <n>")` after every step,** and `checkTodaySurvivesRelaunch` at the end of every scenario.
- **Let time pass with `pass(days:)`,** which does what the app does on a new day. Don't move the clock by hand. Never go back to an earlier day: a real phone can't.
- **One `@Test` per scenario,** named for what Hana does. Each scenario starts from where the last one left off: use one phone across them, or replay the earlier steps in a helper.
- **For every failure, write a minimal repro:** a short `@Test("Repro: …")` showing only that failure, with as few steps as you can. It becomes the fix's failing test.

## Your scenarios
Each crosses the features named. Play each over the days or weeks it says, and look hardest at where the features meet.

1. **Her life typed, Feb 1 → Feb 14** (G5 duplicates and Return, G1×bills, reminders): the lines above; Hide Until answered as she would (Don't Hide for the meeting if asked, 1 Week Before for rent). Check each repeat's kind, number and first date; the two Meds tasks (8am and 8pm) must not be marked Duplicate, and two identical ones must be; "gym 3 days a week" by Return should be a days task (`holdsDaysAWeek`); `reminders(for:)` for rent ("is due") vs the union meeting ("is"). Pay rent; leave a shift unfinished and see it give way to the next one (invariant 28) and Last Week's "missed". Relaunch.
2. **Shifts traded, Feb 14 → Feb 28** (G1×G2, S3, S12): Skip a shift's date (`startSkip` + `confirmSkip`; and once with `countdownEnds()`), Skip a shift shown ahead in next week (`view(weeksAhead:)` then `skipAhead`), Bring Back one from Skipped (`skippedLines`, `bringBack`), then look at the next shift dates. Leave a shift late, then Skip its next one while the late one still stands (S3; a late copy has no repeat, so no Skip on it: check `ChecklistStore.canSkip`). Skip the union meeting's sooner date (two a month), then the later one (S12). Check after every step; relaunch.
3. **Away Mar 1 → Mar 19 over DST** (G1 noted missed, S5, S8, S9): before leaving, Skip ahead a shift that falls while she's away (S5) and leave rent for March unpaid. `pass(days: 18)`; Last Week (the sheet `pass` returns): the shifts and the meeting "missed …" once each (never the skipped date), rent still late (one row, a bill), Bring a missed shift (`bringFromLastWeek`) and see if it sits beside the next shift marked Duplicate (S8). Skip the unpaid rent's date (S9): what happens to a bill still owed? Relaunch.
4. **Back to routine, Mar 19 → late April** (G4, alerts, reminders): give the evening Meds a time and alert with no day (`setTime`: Any day + a time is every day until done), check `store.timeAlerts` across the DST week and days already done; car insurance's first date and its reminder; a week of shifts done and not; the Health card's order across the weeks (invariant 25; K2 is known). Relaunch.

**Suspected collisions, from the diff:** S3 (Skip while a late copy stands), S5 (a skipped-ahead date while away), S8 (Bring beside the next one), S9 (a bill skipped), S12 (two a month's sooner date skipped). They're described in `/Volumes/T7/Scratch/logic-test-2026-12-13/plan.md`. Aim a scenario at each, and say in your report whether it happened.

## Your setup
It's yours alone. Another tester runs at the same time on their own copy.
- **Project copy:** `/Volumes/T7/Scratch/logic-test-2026-12-13/Hana/project`
- **Your test file:** `/Volumes/T7/Scratch/logic-test-2026-12-13/Hana/project/TasquelTests/PersonaHanaTests.swift`, suite `PersonaHanaTests` (started for you), for your scenarios and repros.
- **Simulator:** `9A471A71-73CA-403F-9EE9-1088D6BAE478`
- **Derived data:** `/Volumes/T7/Scratch/logic-test-2026-12-13/Hana/derived`. The first run builds, which takes a few minutes.

**Run your tests:**

```
cd /Volumes/T7/Scratch/logic-test-2026-12-13/Hana/project
caffeinate -dims xcodebuild test -project Tasquel.xcodeproj -scheme Tasquel \
  -destination 'platform=iOS Simulator,id=9A471A71-73CA-403F-9EE9-1088D6BAE478' -derivedDataPath /Volumes/T7/Scratch/logic-test-2026-12-13/Hana/derived \
  -parallel-testing-enabled NO -only-testing:TasquelTests/PersonaHanaTests > /Volumes/T7/Scratch/logic-test-2026-12-13/Hana/shots/run.log 2>&1
grep -E "error:|✘|passed|Test run with" /Volumes/T7/Scratch/logic-test-2026-12-13/Hana/shots/run.log | tail -60
```

- A failed check prints as "✘ … Expectation failed: ok" with its message on the next line, starting "↳": `grep -A1 "recorded an issue" … | grep "↳"` lists them.
- **Check the count of tests run, every time** ("Test run with N tests"). Swift Testing runs nothing for an `-only-testing` name it doesn't match, and still says TEST SUCCEEDED.
- Give the Bash tool a long timeout (up to 600000 ms), and run in the foreground.
- `test-without-building` saves time when only the data changed, not the test file.

## Rules
- Use only your copy and your simulator:
  - never touch `/Volumes/T7/Design/JB Portfolio/SYMONYM/Tasquel/Tasquel`, another simulator or a device;
  - don't `pkill` simulators or xcodebuild by name, since others are running, and the Mac's owner is using it.
- No network. Your store must never reach a live service; the harness builds it without one. If a step would go online, skip it and say so.
- The shell is macOS bash 3.2: no heredoc inside `$(...)`.
- If a run hangs before tests start, check `uptime`. With a load average in the hundreds, wait a few minutes rather than retrying at once.

## Report
Your final message is the report. Don't write it to a file; it's saved for the app's developer.
1. **Per scenario:** what Hana did, in a few lines; which checks failed, at which steps; anything that surprised you though no check failed.
2. **Findings,** one block each:
   - what happened, in a user's words ("a reminder came for a shift she'd skipped");
   - expected, with the spec's line, and what you got instead;
   - the repro test's name;
   - your guess at the cause (file:line) and whether it's new since the Dec 12 test (from the diff);
   - **a collision?** If two rules are each in the spec and contradict each other here, name both rules and say what each option would mean for Hana;
   - how sure you are it's the app and not your test (a shortcut, a step the UI wouldn't make).
3. **Spec silent:** behaviors the spec never mentions that surprised you, as questions.
4. **Invariants:** any you'd add, or think wrong, and why.
5. **Coverage:** the feature pairs your scenarios reached, and any they didn't.
6. **Your test file's path,** and how many checks ran and failed in your last full run.

Aim to finish within about 60 minutes. Skip's countdown is an hour in the harness: end it with `countdownEnds()`, `confirmSkip` or a week change, never by waiting. A scenario that finds nothing is a result too: say which pairs it covered.
