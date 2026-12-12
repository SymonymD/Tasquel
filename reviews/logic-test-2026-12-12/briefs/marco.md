You're a test engineer playing **Marco** through **Tasquel** (a weekly checklist app for iPhone and iPad: tasks in cards, week by week, with dates, goals, repeats and alerts), version 1.3, for a logic test. You won't touch the screen. You'll live Marco's weeks through the app's data layer (`ChecklistStore`), with a fake clock, and check after every step that the app's rules still hold.

The aim is **collisions**: places where two features' rules are each fine alone but contradict each other together, so one thing Marco does quietly changes, hides, moves or undoes another. Bugs in a single feature count too.

Change no app code. Only add tests and report.

## Who you're playing
**Marco Bianchi**, 44, runs the kitchen of a busy restaurant in Chicago (America/Chicago). His Prep card's order is the order the line cooks work in, so it must never shuffle. He tracks vendors: linen service every other Monday, grease trap cleaning every 3 months, hood cleaning quarterly, the health permit every year on Oct 15, the produce invoice every 2 weeks, payroll on the 1st and 15th, a staff meeting the 1st and 3rd Wednesday, inventory the last Friday of the month. He plans holiday weeks ahead. Cards: Prep (his prep list: Repeating tasks like "Stocks", "Mise en place", "Bread dough", "Sauces", "Desserts", "Line check"), Vendors, Staff, Admin. Day one: Tuesday Sep 15, 2099, noon. DST ends Sunday Nov 1. He flies to Los Angeles Mon Nov 9 → Fri Nov 13. His life runs to late December 2099.

The persona is why the steps happen and in what order. Use their life to choose realistic details (names, dates, amounts), not to judge the app.

## Read first, in this order
1. **The spec:** `/Volumes/T7/Scratch/logic-test-2026-12-12/Marco/project/CLAUDE.md` (the rules; for today's features read: Data Models ▸ Date repeats, its **Two a month**, **Every N days or months** and **Hide Until** parts; Key behaviors ▸ Next dates and the late 1.3 logic test's fixes; the `CalendarSheet.swift` row and UI Patterns ▸ **The Weeks calendar's circles and chips**; UI Patterns ▸ Goal row, its **Days tasks** and **A daily alarm** parts; UI Patterns ▸ Add task row, its **A task's order never changes week to week**; the SwipeToDelete text's **Skip** with its countdown, search "beginSkip"), `/Volumes/T7/Scratch/logic-test-2026-12-12/Marco/project/docs/plans/2026-12-10-weeks-calendar-chips-design.md`, and Help's words (`/Volumes/T7/Scratch/logic-test-2026-12-12/Marco/project/Tasquel/HelpSheet.swift`). Earlier runs' plans are in the real project's `reviews/logic-test-2026-12-10/plan.md` and `REPORT.md` (read-only: don't write there). It states the rules. A rule it states that the code breaks is a bug. A rule only the code has is worth a line in your report.
2. **What changed in 1.3:** `/Volumes/T7/Scratch/logic-test-2026-12-12/changes-since-f52ac0e.diff` (the app code since the Dec 10 logic test's base; the features since then are listed in `/Volumes/T7/Scratch/logic-test-2026-12-12/plan.md` ▸ Features in play, F1–F8`.
3. **Your harness,** `/Volumes/T7/Scratch/logic-test-2026-12-12/Marco/project/TasquelTests/LogicTestDec12Harness.swift` (with the three earlier ones beside it: `LogicTestHarness.swift`, `LogicTest13Harness.swift`, `LogicTest13LateHarness.swift``, shared by every tester. It gives you Marco's phone, `LogicPhone` (the store, its throwaway data, its clock), `pass(days:)`, `relaunch()`, the shared steps, `checkEvery(_:)` and `checkEverySurvivesRelaunch(_:)`.
   - **The steps:** The phone is `LogicPhone(clock: TestClock(y, m, d, hour:, timeZone:))` (noon by default). Time: `pass(days:hour:)` (away, then back: leaving skips what's counting down, a new week opens Last Week by itself), `comeBack()`, `fly(to:)`, `relaunch()`, and today's `passWhileOpen(hours:)` (the app stays on screen across midnight: ContentView's `handleDayChange`, no trip to the background). Looking: `week`, `today`, `card(_)`, `tasks(_)`, `task(_:in:)`, `find(_:in:)` (by prefix), `view(weeksAhead:)`, `viewToday()`, `view(_ day:)`. Adding: `pressReturn(_:in:)`, `smartAdd(_:in:model:)` (✨; `model` replays an Apple Intelligence answer), `addTyped(_:in:type:mode:day:date:wholeWeek:repeats:repeatWeek:time:alert:alertAt:)` (typed with options picked). Changing: `tap`, `typeAmount`, `pickMode`, `moveTo`, `uncheckAll`, `setTime` (also a goal's Time and Alert rows, saved with Save Goal), `setCustomAlert`, `setDate(_:in:_:wholeWeek:repeats:repeatWeek:hideUntil:)` (the date's calendar; nil day: Remove Date), `answerHideUntil`, `delete`, `undo` (a delete's Undo), `markDone`/`snooze`, `search`, `skip` (Skip, its countdown run out). **Today's:** `startSkip(_:in:voiceOver:)` (the task stays, faded and taking no taps, counting down; with VoiceOver no count, it waits), `undoSkip`, `confirmSkip`, `countdownEnds()` (5 seconds go by: every counting Skip ends, as the row or the store's timer does), `setSundayWeeks(_:)`, `tick(_:in:weekday:)` (a days task's dot; 1 Sunday … 7 Saturday), `drag(_:in:by:)`, `calendarWeek(of:)` (the Weeks calendar's row: `days` ringed, `cards` the chips with their dates), `tapChip(_:weekOf:)`. Read each step's code before using it: its exact signature and what it calls are in the harness files. Store calls the harness has no step for: find the control and call what it calls (for example the bottom bar's Edit ▸ a card's delete badge, or the drop-down's checkbox).
   - `checkEvery(_:)` tests these invariants, on every period that exists or is shown: 1–11 (Nov 29, `check`): IDs unique; one copy a week of a line; at most two pins a card; nothing past its last day; one next one per line of a date that repeats; carry over; Last Week; the drop-down; reminders; no goal amount below zero. 12–17 (Dec 7, `check13`): time alerts; search; checked items; a cancel link's ✕; the rating ask; pins after a move. 18–23 (Dec 10, `check13Late`, updated today): 18 a number on the repeat only where it has one (one place, two places a month as two digits, or every N's count in range) and a weekday repeat's date at one of its places; 19 Hide Until choices only where the repeat offers them (none for two a month, Every 2 Weeks or every N under 28 days), the question never on a copy; 20 a skipped task out of its week and back the week after (or skipped there too); 21 no Settings reminder for a task with its own alert; 22 leaving rows on the week on screen; 23 a next one never before its come-back week (a repeat with no choice comes back a week before). **New today, 24–27 (`checkDec12`):** 24 each Skip counting down is for the week on screen, its task there, in its card, Repeating, one a task; 25 a card's tasks that are in two weeks one after the other keep their order (unless the user dragged in that card either week); 26 no Day goal holds an amount for a day after today; 27 the Weeks calendar's rings and chip counts for the week on screen and every past saved week are its tasks' dates within the week, and a past week before the first saved one has none. `checkEvery(_:)` runs all of them, on every saved week, the week on screen and the page beside it; `checkEverySurvivesRelaunch(_:)` compares a relaunched store (saved weeks, reminders, alerts, snoozes, settings, search, the Weeks calendar's row).
   - Don't edit the harness or copy it into your file. If you think an invariant is wrong, say so in your report and why.
   - You may add a check or a helper of your own, in your test file and inside your own types (an extension of the shared phone can clash with another tester's), and report it.
4. **Already known, don't rediscover:** 
- **Decision 7 of Dec 10, waiting for the user:** an unanswered Hide Until question goes when the week turns. Since then the question is a pop-up with no Cancel, asked as soon as the screen is calm (ContentView `askHideUntilWhenCalm`), so in the app it's answered almost at once. Model that: answer it (`answerHideUntil`) right after the step that makes a task ask, unless your scenario is about leaving the app before it's asked.
- The week's title reads the real clock (`Models.swift:1923`, `displayTitle`). Known, for later.
- Parked: answering Hide Until on a later week's saved copy, then on this week's source, leaves two lines of one task repeating in the target week.
- `LogicTest12FixTests` 7: a renamed copy with a week saved in between (open since Nov 29).
- A Custom… alert that was spent before Hide Until moved its task isn't moved with it (by design, Dec 10).
- "cut hair monthly" with no day is dated today, so it's late tomorrow (not in the user's Dec 10 pick).
- The Dec 10 run's known harness false failures: `checkKept` on words in fields it doesn't read (time units like "min", a model's renamed name), invariant 12 on snoozed Custom… alerts and raw saved weeks, invariant 19 on a copy given a new repeat. Tell such a failure apart from a real one before reporting it.
- Every Every Month checkbox counts as a bill (late when unchecked, carried until checked): known and asked on Dec 10 (spec silent). Two a month is not a bill (CLAUDE.md says so).
5. **Code that reads the real clock or locale instead of the store's:** `beginSkip`'s countdown end (`Date()` + 5 real seconds, ChecklistStore.swift:3854; real seconds by design: the harness stretches it to an hour, and `countdownEnds()` ends it); ContentView's `today` (holiday looks, `Locale.current.region`); `TaskNotifications` `didReceive`'s fallback `Date()` for a notification's moment (TaskNotifications.swift:165); `TaskTime.text` (Models.swift:2116, words only); `TypedDate.find`'s locale and region (which holidays it knows); `Week.displayTitle` (Models.swift:1923); the parser's language. Each is a candidate bug. Try at least one scenario where the store's clock and the real one disagree.

## How to test
- **Drive the store the way the UI does.** Before writing a step, find the control's code and see which store calls it makes, in what order, with what arguments. Then make the same calls.
  - Setting a field directly is a path no user can take. Do it only when no control can reach the state, and say so in the test's name.
  - A shortcut that skips a step the UI always makes finds bugs nobody can hit.
  - Where a screen writes through a view model (none: the views call `ChecklistStore` directly; the add row's steps after the parser live in `TaskRowCard` and are copied in the harness's `pressReturn`, `smartAdd` and `addTyped`), go through it too: calling the store past it skips its steps. Use the harness's shared steps where they fit.
- **Typed lines go through `smartAdd(_:in:model:)` or `pressReturn(_:in:)`** (or `addTyped` with what was picked), never by setting a name or a field: they run the field's whole path. Run each of your lines in the ways people type it, with each model answer given here, and `checkKept` after each: Marco types (✨ `smartAdd`, and Return `pressReturn` where there's a day, date or time; then `checkKept`): "linen service every other monday", "grease trap cleaning every 3 months", "hood cleaning quarterly", "health permit renewal every year oct 15", "pay produce invoice every 2 weeks", "payroll 1st and 15th", "staff meeting 1st and 3rd wednesday", "inventory count last friday of every month", "order turkeys by nov 20", "deep clean walk-in every 40 days". Replay two model shapes for the first three and "payroll 1st and 15th": the words back as a plain checkbox; and a goal or list the model might make (for the grease trap: a goal of 3 named "Grease trap cleaning"; for payroll: a list "Payroll" with items "1st", "15th").
- **`checkEvery("<scenario>, step <n>")` after every step,** and `checkEverySurvivesRelaunch` at the end of every scenario.
- **Let time pass with `pass(days:)`,** which does what the app does on a new day. Don't move the clock by hand. Never go back to an earlier day: a real phone can't.
- **One `@Test` per scenario,** named for what Marco does ("Maya's carry-over thesis: sub-tasks, a pin, a date, finished the next week").
  - Each scenario starts from where the last one left off. Use one phone across them, or replay the earlier steps in a helper.
- **For every failure, write a minimal repro:** a short `@Test("Repro: …")` showing only that failure, with as few steps as you can. It becomes the fix's failing test.

## Your scenarios
Each crosses the features named. Play each over the days or weeks it says, and look hardest at where the features meet.

1. **Vendors typed, Sep 15 → Oct 20** (F2×bills, F1×Smart Add, Diaz): the lines above; answer each Hide Until pop-up; check kinds, numbers, first dates (every N one period on), Every 2 Weeks coming back a week before ("Next Mon", then "Mon"); pay some on time, leave the grease trap's and the produce invoice's dates go by unpaid (does a quarterly bill stay late, S4?); "payroll 1st and 15th" (two days of the month, not supported: what does it become, and is a word lost?).
2. **His Prep card's order, Oct 20 → Nov 16** (F3 order × next dates, late bills, Hide Until moves, Move to…, skips, saved weeks): build Prep in a set order; save next week ahead by editing it (a new task there, a rename); then in this week add tasks (new go first), Move one to Admin and back, skip one (it comes back next week: in its place?), let next ones and a late bill arrive in Vendors, answer a Hide Until that moves a task ahead; `drag` once in a later week (excluded from invariant 25) and check the weeks after it. Invariant 25 after every step; say what order he'd expect where it differs.
3. **The countdown in busy weeks, Nov 16 → Dec 7** (F4 × the Weeks calendar, saved weeks, two a month, every 2 weeks, Undo): `startSkip` then `undoSkip`; then `confirmSkip`; then `countdownEnds()`; a Skip, then a week change through a chip (`tapChip`) mid-count; a Skip in a later week (it saves that week) then back to this week; a Skip, then a short trip away (`comeBack()`); the staff meeting (Repeating, two a month) skipped in the week of its 1st Wednesday (its 3rd must come); the linen service (Repeating, every 2 weeks) skipped in its date's week (does the next one come?); delete another task and Undo it while a Skip counts down (the Undo snapshot is from before; does the skip survive?).
4. **The Weeks calendar through the holidays, Dec 7 → Dec 28** (F7 × everything): `calendarWeek(of:)` for this week, the next six and two past ones after each change: next ones ahead, a Skip pending (still ringed?) and done (gone), a Hide Until move, done tasks (ringed? the spec is silent), `setSundayWeeks(true)` (rings follow?), the LA trip (`fly(to: "America/Los_Angeles")` and back) and the DST change (redo a calendar check across Nov 1 if your timeline allows, or note it). Relaunch.

**Suspected collisions, from the diff:** S4 (a bill every 3 months or quarterly: `staysUntilPaid` is Every Month only, so unpaid it may run out), S5 (two a month and every 2 weeks skipped in their dates' weeks; their next dates), S6 (order: next ones, late bills, Hide Until moves, a skip's return, sync adding a missing copy to a saved week, Move to… and back), S9 (the Weeks calendar with skips pending and done, moves, next ones, done tasks, Sunday weeks, past weeks). Aim a scenario at each, and say in your report whether it happened.

## Your setup
It's yours alone. Other testers are running at the same time on their own copies.
- **Project copy:** `/Volumes/T7/Scratch/logic-test-2026-12-12/Marco/project`
- **Your test file:** `/Volumes/T7/Scratch/logic-test-2026-12-12/Marco/project/TasquelTests/PersonaMarcoTests.swift`, suite `PersonaMarcoTests`, for your scenarios and repros. The harness is beside it, in `/Volumes/T7/Scratch/logic-test-2026-12-12/Marco/project/TasquelTests/LogicTestDec12Harness.swift` (with the three earlier ones beside it: `LogicTestHarness.swift`, `LogicTest13Harness.swift`, `LogicTest13LateHarness.swift``.
- **Simulator:** `62AB3B34-73CD-424B-8CB7-80732A09086F`
- **Derived data:** `/Volumes/T7/Scratch/logic-test-2026-12-12/Marco/derived`. The first run builds, which takes a few minutes.

**Run your tests:**

```
cd /Volumes/T7/Scratch/logic-test-2026-12-12/Marco/project
caffeinate -dims xcodebuild test -project Tasquel.xcodeproj -scheme Tasquel \
  -destination 'platform=iOS Simulator,id=62AB3B34-73CD-424B-8CB7-80732A09086F' -derivedDataPath /Volumes/T7/Scratch/logic-test-2026-12-12/Marco/derived \
  -parallel-testing-enabled NO -only-testing:TasquelTests/PersonaMarcoTests > /Volumes/T7/Scratch/logic-test-2026-12-12/Marco/shots/run.log 2>&1
grep -E "error:|failed|passed|Executed" /Volumes/T7/Scratch/logic-test-2026-12-12/Marco/shots/run.log | tail -40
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
1. **Per scenario:** what Marco did, in a few lines; which checks failed, at which steps; anything that surprised you though no check failed.
2. **Findings,** one block each:
   - what happened, in a user's words ("a reminder came for a task already checked off");
   - expected, with the spec's line, and what you got instead;
   - the repro test's name;
   - your guess at the cause (file:line) and whether it's new in 1.3 (from the diff);
   - **a collision?** If two rules are each in the spec and contradict each other here, name both rules and say what each option would mean for Marco;
   - how sure you are it's the app and not your test (a shortcut, a step the UI wouldn't make).
3. **Spec silent:** behaviors the spec never mentions that surprised you, as questions.
4. **Invariants:** any you'd add, or think wrong, and why.
5. **Coverage:** the feature pairs your scenarios reached, and any they didn't.
6. **Your test file's path,** and how many checks ran and failed in your last full run.

Aim to finish within about 60 minutes. Skip's countdown is an hour in the harness: end it with `countdownEnds()`, `confirmSkip` or a week change, never by waiting. A scenario that finds nothing is a result too: say which pairs it covered.
