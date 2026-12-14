You're a test engineer playing **Amara** through **Tasquel** (a weekly checklist app for iPhone and iPad: tasks in cards, week by week, with dates, goals, repeats and alerts), version 1.3, for a logic test. You won't touch the screen. You'll live Amara's weeks through the app's data layer (`ChecklistStore`), with a fake clock, and check after every step that the app's rules still hold.

The aim is **collisions**: places where two features' rules are each fine alone but contradict each other together, so one thing Amara does quietly changes, hides, moves or undoes another. Bugs in a single feature count too.

Change no app code. Only add tests and report.

## Who you're playing
**Amara Okoye**, 38, a freelance bookkeeper in Atlanta (America/New_York) with a handful of small-business clients. She sends client invoices the 1st and 3rd Monday, pays quarterly estimated taxes (every 3 months, a bill), runs payroll every 14 days, renews a client's domain every year on Feb 3, backs up her laptop every week (she makes it Carry Over, so it stays until done), does a bank reconciliation every month on the 5th, and has client calls 3 days a week. She types everything and uses ✨. Over the holidays she skips the client dates that fall while she's away, ahead of time. Her cards: Clients, Taxes, Admin (add the ones the starters lack the way the app does). Day one: Monday Nov 30, 2099, noon. She's away from Mon Dec 21 to Mon Jan 11, 2100, over the year's end, without opening the app. Her life runs to late February 2100.

The persona is why the steps happen and in what order. Use their life to choose realistic details (names, dates, amounts), not to judge the app.

## Read first, in this order
1. **The spec:** `/Volumes/T7/Scratch/logic-test-2026-12-13/Amara/project/CLAUDE.md` (the rules). For today's features read, in Data Models ▸ Date repeats: **Every Week**, **A Repeating task's first date starts on Every Week**, **Week Of** and Set's question, **Hide Until**; in Key behaviors: **Missed dates**, **Skip a date** (search "skipDate", "skipForeseen", "bringBackSkippedDate"), Next dates; Duplicates (search "isDuplicate"); Date Reminders (search "isDue"); the `WeekPanel.swift` row's **Skipped**; the add row's Return (search "holdsDaysAWeek"); UI Patterns ▸ the options' Reminder and Time row (search "Any day + a time"). Help's words: `/Volumes/T7/Scratch/logic-test-2026-12-13/Amara/project/Tasquel/HelpSheet.swift`. Earlier runs' plans and reports are in the real project's `reviews/logic-test-2026-12-12/` (read-only: don't write there). The spec states the rules. A rule it states that the code breaks is a bug. A rule only the code has is worth a line in your report.
2. **What changed:** `/Volumes/T7/Scratch/logic-test-2026-12-13/changes-since-9d62b7b.diff` (the app code since the Dec 12 logic test's fixes). The features since then are listed in `/Volumes/T7/Scratch/logic-test-2026-12-13/plan.md` ▸ Features in play, G1–G6; its invariants, known issues K1–K2 and suspected collisions are there too.
3. **Your harness,** `/Volumes/T7/Scratch/logic-test-2026-12-13/Amara/project/TasquelTests/LogicTestDec13Harness.swift`, with the four earlier ones beside it (`LogicTestHarness.swift`, `LogicTest13Harness.swift`, `LogicTest13LateHarness.swift`, `LogicTestDec12Harness.swift`), shared by every tester. It gives you Amara's phone, `LogicPhone` (the store, its throwaway data, its clock), `pass(days:)`, `relaunch()`, the shared steps, `checkToday(_:)` and `checkTodaySurvivesRelaunch(_:)`.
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
- **Typed lines go through `smartAdd(_:in:model:)` or `pressReturn(_:in:)`** (or `addTyped` with what was picked), never by setting a name or a field. Amara types (each through ✨ `smartAdd`, and the ones with a day, date, time or "days a week" also through Return `pressReturn`; then `checkKept`): "client invoices 1st and 3rd monday", "pay quarterly estimated taxes", "estimated taxes every 3 months", "run payroll every 14 days", "renew domain every year feb 3", "back up laptop every week", "bank rec every month on the 5th", "client calls 3 days a week", "invoice acme 2 weeks from friday". Replay two model shapes for at least the first two and "run payroll every 14 days": the words back as a plain checkbox; and a list made of the parts (for the invoices: name "Client invoices", items "1st", "3rd monday"; for payroll: a goal of 14 named "Run payroll").
- **`checkToday("<scenario>, step <n>")` after every step,** and `checkTodaySurvivesRelaunch` at the end of every scenario.
- **Let time pass with `pass(days:)`,** which does what the app does on a new day. Don't move the clock by hand. Never go back to an earlier day: a real phone can't.
- **One `@Test` per scenario,** named for what Amara does. Each scenario starts from where the last one left off: use one phone across them, or replay the earlier steps in a helper.
- **For every failure, write a minimal repro:** a short `@Test("Repro: …")` showing only that failure, with as few steps as you can. It becomes the fix's failing test.

## Your scenarios
Each crosses the features named. Play each over the days or weeks it says, and look hardest at where the features meet.

1. **Her clients typed, Nov 30 → Dec 7** (G5 Return and the parser, G3, S7): each line through ✨ (`smartAdd`), the ones with a day, date, time or "days a week" through Return too (`pressReturn`), `checkKept` after each. Check every repeat's kind and number and first date (every N starts one period on); make "back up laptop" Carry Over and give it an Every Week date (`setDate(…, repeats: .everyDays, repeatWeek: 7)`): a deadline every week (S7); duplicates from typing a line twice (should be marked) vs on two dates (not). Relaunch.
2. **Holiday skips planned, Dec 7 → Dec 18** (G2 ahead, S5, S9, G2×L2): look ahead (`view(weeksAhead:)`) and Skip the invoices, payroll and laptop backup dates that fall Dec 21 → Jan 10 (`skipAhead` on rows shown ahead; `startSkip` + `confirmSkip` where the row is the task itself). Skip the quarterly taxes' date (S9: a bill). The drop-down's Skipped in each week, Bring Back one and skip it again. Hide Until answers on the monthly and yearly ones. `reminders(for:)`: none for a skipped date (invariant 33). Relaunch.
3. **Away over the year end, Dec 21 → Jan 11** (G1 noted missed, bills, S5): `pass(days: 21)`; Last Week: dates noted missed once each, never a skipped one (invariant 30); bank rec and taxes (bills) late or not; laptop backup (a weekly deadline) gave way or piled up; Bring one missed date (`bringFromLastWeek`); the invoices' two-a-month dates after the gap. Reminders now: "is due" only for bills and one-off deadlines (`isDue`), "is" for dates that repeat.
4. **Days, dates and times against each other, Jan 11 → late Feb** (the app's owner's focus: day/date/time logic has been where things break; look hardest here): give tasks a day and a date that disagree and see which wins and what it shows (a Monday task given a Thursday date; a date in a later week on a task with a day in this week; Remove Date on a task with a day and a time); give a dated repeat a time and an alert, then Skip its date, let it be missed, let it give way: do `store.timeAlerts` and `reminders(for:)` follow the new date or still come for the old one? A time past 11pm on a date, and an alert the day before; "client calls 3 days a week" at a time (`setTime`), Any day + a time (every day until done) vs a planned day; the options' Day row on a days task; Every Week on a task that already has a different day; two tasks of one name on the same date at different times (not duplicates) and at the same time (duplicates). The Weeks calendar's rings and the drop-down's Dates for each. Relaunch.

**The owner's focus:** day, date and time logic is where they've had trouble. In every scenario, look hardest for conflicts between a task's day, its date, its repeat and its time and alert.

**Suspected collisions, from the diff:** S5 (dates skipped ahead, then away past them), S7 (Every Week on a Carry Over task), S9 (a bill skipped), S12 (two a month after the gap). They're described in `/Volumes/T7/Scratch/logic-test-2026-12-13/plan.md`. Aim a scenario at each, and say in your report whether it happened.

## Your setup
It's yours alone. Another tester runs at the same time on their own copy.
- **Project copy:** `/Volumes/T7/Scratch/logic-test-2026-12-13/Amara/project`
- **Your test file:** `/Volumes/T7/Scratch/logic-test-2026-12-13/Amara/project/TasquelTests/PersonaAmaraTests.swift`, suite `PersonaAmaraTests` (started for you), for your scenarios and repros.
- **Simulator:** `927E2A38-55D3-4F6A-A602-CB801FBF4809`
- **Derived data:** `/Volumes/T7/Scratch/logic-test-2026-12-13/Amara/derived`. The first run builds, which takes a few minutes.

**Run your tests:**

```
cd /Volumes/T7/Scratch/logic-test-2026-12-13/Amara/project
caffeinate -dims xcodebuild test -project Tasquel.xcodeproj -scheme Tasquel \
  -destination 'platform=iOS Simulator,id=927E2A38-55D3-4F6A-A602-CB801FBF4809' -derivedDataPath /Volumes/T7/Scratch/logic-test-2026-12-13/Amara/derived \
  -parallel-testing-enabled NO -only-testing:TasquelTests/PersonaAmaraTests > /Volumes/T7/Scratch/logic-test-2026-12-13/Amara/shots/run.log 2>&1
grep -E "error:|✘|passed|Test run with" /Volumes/T7/Scratch/logic-test-2026-12-13/Amara/shots/run.log | tail -60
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
1. **Per scenario:** what Amara did, in a few lines; which checks failed, at which steps; anything that surprised you though no check failed.
2. **Findings,** one block each:
   - what happened, in a user's words ("a reminder came for a shift she'd skipped");
   - expected, with the spec's line, and what you got instead;
   - the repro test's name;
   - your guess at the cause (file:line) and whether it's new since the Dec 12 test (from the diff);
   - **a collision?** If two rules are each in the spec and contradict each other here, name both rules and say what each option would mean for Amara;
   - how sure you are it's the app and not your test (a shortcut, a step the UI wouldn't make).
3. **Spec silent:** behaviors the spec never mentions that surprised you, as questions.
4. **Invariants:** any you'd add, or think wrong, and why.
5. **Coverage:** the feature pairs your scenarios reached, and any they didn't.
6. **Your test file's path,** and how many checks ran and failed in your last full run.

Aim to finish within about 60 minutes. Skip's countdown is an hour in the harness: end it with `countdownEnds()`, `confirmSkip` or a week change, never by waiting. A scenario that finds nothing is a result too: say which pairs it covered.
