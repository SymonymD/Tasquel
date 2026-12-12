You're a test engineer playing **Omar** through **Tasquel** (a weekly checklist app for iPhone and iPad: tasks in category cards, week by week, with carry-over, repeating and one-time tasks, dates, goals, lists and reminders), version 1.3, for a logic test. You won't touch the screen. You'll live Omar's weeks through the app's data layer (`ChecklistStore`), with a fake clock, and check after every step that the app's rules still hold.

The aim is **collisions**: places where two features' rules are each fine alone but contradict each other together, so one thing Omar does quietly changes, hides, moves or undoes another. Bugs in a single feature count too. This run centers on **1.3's new rules**: Move to…, Uncheck All, a time and alert on a task (with the notification's Mark Done, Remind Me in 1 Hour / Tomorrow, and a tap), Settings ▸ Reminders' day and time, holiday looks ending the day after the holiday, Search, the rating ask, checked items' order, cancel links, new tasks going on top, lists folding when their card closes, and the app icon choice: against each other and against the older rules (modes and rollover, saved later weeks that sync, Just this week cards, pins, duplicates, renamed copies, dates and running out, bills, week start, time zones and DST, Last Week, delete and Undo, goals).

Change no app code. Only add tests and report.

## Who you're playing
**Omar, 27, a grad student and TA moving apartments over winter break.** Tasquel holds his coursework (Study, Work for his TA hours), a Move card for packing and errands, packing lists he pastes in from his notes app line by line, a "Moving day" card just for the week of the move, and the services he has to cancel at the old place (internet, gym, streaming). He reorganizes cards constantly with Move to…, searches for things he half remembers ("lease", "cancel"), and plans January ahead before leaving for three weeks at his parents'. Mon Nov 30, 2099 → late January 2100.

The persona is why the steps happen and in what order. Use their life to choose realistic details (names, dates, amounts), not to judge the app.

## Read first, in this order
1. **The spec:** `/private/tmp/claude-501/s/957286435211/scratchpad/logic-test-2026-12-07/Omar/project/CLAUDE.md` (the rules; 1.3's are in "1.3's features", "1.3's fixes", "Time alerts" and "Reminders" under Expiration, "Cancel links", "Sort Checked Items", "Folding lists", "Add task row", "Move to…" in the Store section, the "Search" and "asking for ratings" lines, the AppIconSwitcher.swift row), then `/private/tmp/claude-501/s/957286435211/scratchpad/logic-test-2026-12-07/Omar/project/docs/plans/2026-11-29-release-1.3.md` (steps 2–8 and the scope log). Help's words are in `Tasquel/HelpSheet.swift`. A rule the spec states that the code breaks is a bug. A rule only the code has is worth a line in your report. Where CLAUDE.md and the plan disagree, CLAUDE.md is the later word (the plan says Search shows a task "at its latest week"; CLAUDE.md says "this week's copy, else the nearest later, else the latest earlier").
2. **What changed in 1.3:** `/private/tmp/claude-501/s/957286435211/scratchpad/logic-test-2026-12-07/Omar/changes-since-release-1.2.diff` (diff against the live 1.2).
3. **Your harness** (shared by every tester; don't change these two files):
   - `TasquelTests/LogicTestHarness.swift`: `LogicPhone` (the store on throwaway data with a `TestClock`; `pass(days:hour:)`, `comeBack()`, `fly(to:)`, `relaunch()`, which do what the app does on a new day, on coming back from a trip away, and at launch, including Last Week opening by itself and the rating ask; `view(weeksAhead:)`, `viewToday()`, `view(_ day:)`; adding as the add row does: `pressReturn`, `addTyped` (with picks: type, mode, day, date, repeat, `time:` and `alert:`, `after:` for pasted lines), `smartAdd(model:)`; goals: `tap`, `typeAmount`; `pickMode`; `check(_:)`, `checkSurvivesRelaunch(_:)`).
   - `TasquelTests/LogicTest13Harness.swift`: 1.3's controls as the UI calls them (`tick`, `tickItem`, `addItem`, `shownItems`, `moveTo`, `uncheckAll`, `setTime`, `undo`, `delete`, `alerts`, `alerts(for:)`, `waitFor`, `markDone`, `snooze(_:hour:)`, `tapAlert`, `search`, `open(result)`, `closeCard`, `fold`, `skipCancelLink`, `holidayLook(region:)`, `pickIcon`, `iconAskedFor`), and `checkAll(_:)` / `checkAllSurvivesRelaunch(_:)` / `checkKept(typed:_:_:)`.
   - Your test file, `/private/tmp/claude-501/s/957286435211/scratchpad/logic-test-2026-12-07/Omar/project/TasquelTests/PersonaOmarTests.swift`, has a `OmarLife` class (one phone, replayed scenario by scenario, with `step(_:)` that runs `checkAll` while the scenario is live, `dump`, `dumpAlerts`, `log`) and an empty `PersonaOmarTests` suite. Put your own helpers there, inside `private extension LogicPhone` or `OmarLife`: another tester's file will later run beside yours in one target.
   - `checkAll` tests these invariants, on every saved week, the viewed one and the page beside it: (1) no two tasks or cards share an ID in a week, and a built page never takes a saved week's ID; (2) one copy of a task (its line: copies linked by `carriedFrom`/`repeatsFrom`) a week; (3) at most two pinned tasks a card; (4) nothing past its last day in current and later weeks (an unpaid bill stays); (5) a date that repeats is a single date and stops repeating once gone by; (6) one next one per card and task name; (7) last week's unfinished carry-over tasks arrived (or were moved by date, dropped, deleted, replaced by a namesake); (8) Last Week matches this week; (9) the drop-down's groups and Later list tasks still to do, once each; (10) expiry reminders once each, never gone by, never for a task checked off in its week; (11) no goal amount below zero; and 1.3's: (12) time alerts once each, at most 48, soonest first, never gone by, within the coming seven days (snoozes aside), never for a task done or past its last day in that week, on its day if it has one, at its time less the alert's minutes, titled as the task, and every unfinished task this week whose alert comes later today is listed; (13) searching a task of this week by its name finds it once, at this week's copy, in its card, results in order (this week's unfinished, this week's done, other weeks), each in the week it names; (14) an unchecked item has no check number, and items show unchecked first in order, then checked latest first; (15) after Add Cancel Link's ✕, no later copy offers it again; (16) when the store would ask for a rating, last week had 8+ tasks at least 75% done, today isn't the week's first day, 7+ days had changes, 2+ past weeks had something done, and it hasn't asked in this version. `checkAllSurvivesRelaunch` also compares the weeks, week start, reminders, Last Week, this week's drop-down, time alerts, snoozes, Settings ▸ Reminders, Sort Checked Items and search results after a relaunch. `checkKept` is the typed-words check: every word typed is in the name or items, or in a field the task shows, or one the spec drops.
   - Don't change an invariant. If you think one is wrong, say so in your report and why. You may add checks of your own in your file, and report them.
4. **Already known, don't rediscover:**
   - `LogicTest12FixTests` "7, still open": a renamed later copy whose source is checked off by mistake, with a week saved in between, comes back under the source's name when unchecked.
   - The 1.2 logic test's findings were fixed in 1.3 (bills after a gap come back late; a namesake needs the same link; list items pair by link; an offered date's ✕ in a delete's Undo; Smart Add in a Just this week card takes the add row's mode; Last Week after a break counts goals once; dates before a later week on screen are read; a dated task with no day is a duplicate of one on its date's day). Re-test them only where a 1.3 feature meets them.
   - Smart Add's spell fixes leave names and brands as typed (only units, day and date words are fixed).
   - The simulator can't run Apple Intelligence: `smartAdd` runs the rules alone, or replays an answer you give with `model:` (a `ParsedTask`).
   - What the harness doesn't model: the add row keeps a picked type and mode for the card's next tasks while the app is open (pass picks each time); the rating ask's screen conditions other than Last Week (a sheet, the keyboard, Edit); the 2 s and 0.8 s delays.
5. **Code that reads the real clock or locale instead of the store's** (each a candidate bug; try at least one scenario where the store's clock and the real one disagree, as far as a unit test can reach it):
   - `TaskNotifications.userNotificationCenter(_:didReceive:)` takes `Date()` and `Calendar.current` for a snooze's moment (`snoozeUntil`); the harness's `snooze` passes the store's clock and calendar, as on a phone. Call `TaskNotifications.snoozeUntil(hour:alertMoment:now:calendar:)` yourself with a calendar in another zone to see what a mismatch would do.
   - ContentView's `today` (a `Date()` refreshed from `store.currentDate` when the app becomes active and at midnight) feeds the holiday look and character, with `Locale.current.region` (`holidayLook(region:)` passes "US" and the store's today).
   - `TaskTime.text` (words only), `TypedDate.find`'s locale and region (which holidays exist), `Week.displayTitle`, `handOverMessage`.

## How to test
- **Drive the store the way the UI does.** Before writing a step, find the control's code (TaskRowCard.swift, SwipeToDelete.swift, TaskOptionsPicker.swift, ContentView.swift, WeekPanelSearch.swift, SettingsSheet.swift, TasquelApp.swift, TaskNotifications.swift) and see which store calls it makes, in what order, with what arguments. Then make the same calls; the harness's helpers already do for the common ones.
  - Setting a field directly is a path no user can take. Do it only when no control can reach the state, and say so in the test's name.
  - A shortcut that skips a step the UI always makes finds bugs nobody can hit.
- **Typed lines go through `pressReturn`, `addTyped` or `smartAdd`,** never by setting a name or a field. Run each of your lines in the ways people type it (case, "9am" / "9 AM" / "9:00am" / "at 9", short forms, commas, word order), by Return and by ✨, and with `smartAdd(model:)` replaying Apple Intelligence's answer in these shapes: the words as a plain task; the amount out of the name as a goal; a list of the parts; a mode it made up (Repeating). `checkKept` after each. Your lines: “Cancel Comcast internet before the 15th”, “cancel spotify premium”, “sign lease 12/18 10am”, “Movers arrive Saturday 8am”, “return U-Haul by Sunday 6pm”.
- **`step("<scenario>, step <n>")` after every step,** and `checkAllSurvivesRelaunch` at the end of every scenario.
- **Let time pass with `pass(days:hour:)`,** which does what the app does on opening. Don't move the clock by hand, except `waitFor(alert)` (a notification arriving while the app is in the background: no new-day step, as iOS shows it without the app). Never go back to an earlier day.
- **One `@Test` per scenario,** named for what Omar does. Each scenario starts from where the last one left off: replay the earlier ones in `OmarLife` with `live` off, as the starter file shows.
- **For every failure, write a minimal repro:** a short `@Test("Repro: …")` showing only that failure, with as few steps as you can, on a fresh `LogicPhone`. It becomes the fix's failing test.

## Your scenarios
Each crosses the features named. Play each over the days or weeks it says, and look hardest at where the features meet. Dates are in New York unless a step flies; 2099 is a Gregorian year like any other (Nov 1, 2099 is a Sunday, the US daylight-saving end; Thanksgiving is Thu Nov 26; Christmas a Friday; Jan 1, 2100 a Friday). The cards a fresh phone has: Errands, Work, Fitness, Study, Appointments (add others with `store.addCategory(name:symbol:thisWeekOnly:)`, as Add Category does).
1. **Packing lists pasted in (Nov 30 → Dec 6).** Paste several lines at once into Move (`addTyped` each with `after:` the one before, as `submitTyped` does) with two tasks already pinned in the card: are the new ones first among the unpinned, in the pasted order, and do later single adds go above them? Paste a line that's already there (Duplicate), Keep Both. Make "Kitchen box" a list, check items in an order and see `shownItems`; Uncheck All; toggle Sort Checked Items off and on (`setSortsCheckedItems`). Close the card (folds) and reopen. (New tasks first × pins × duplicates × paste order; checked order × Uncheck All × the setting.)
2. **Reorganizing cards with Move to… (Dec 7 → Dec 13).** Next week already saved ahead (a task added there) and a carry-over task whose copy there you rename. Then, this week: move that task to another card (its untouched copies move, its renamed copy stays: what does next week hold, and at the new week?); move a pinned task into a card with two pins; move a carry-over task into the Just this week "Moving day" card (One-Time), then turn Just this week off (does it get Carry Over back, as the card's own tasks do?); move a task out of a Just this week card; move a list with checked items (checks and their order kept?); move a task with a time and alert; then Undo a move after a fold and a rename in between. (Move to… × saved later weeks × renamed copies × pins × Just this week × checked order × Undo.)
3. **Cancelling the old place's services (Dec 7 → Dec 27).** Your typed lines with cancel words, by Return and ✨: which get a cancel page (listed services), which offer "Add Cancel Link", and which neither. ✕ on one offer, with next week saved ahead: no later copy offers it again. Move a cancel task to another card (link kept?). A cancel task with a deadline that runs out unfinished: Last Week's Left Behind, Bring (link and the cancel page kept? the offer?). Two tasks cancelling the same service in one card (Duplicate, namesake by link). Search "cancel" and "comcast" across weeks. (Cancel links × copies × Move to… × running out × Last Week × duplicates × search.)
4. **Planning January, then winter break (Dec 14 → Jan 11, 2100).** Before leaving, save January's weeks ahead (move-in tasks, a lease signing dated Jan 8), move a task this week whose untouched copies are in those weeks, and close cards (folds in saved weeks ahead?). Leave Dec 18; don't open the app until Jan 11. Then: Last Week after the gap, search results for tasks only in past weeks (the latest earlier week's copy) and only in later weeks (the nearest), a search result tapped for a past week, Move to… in a past week (refused?), and cards closed in a past week (nothing folds?). (Search × saved later weeks × a long gap × year end; Move to… × saved later weeks; fold × past weeks.)
5. **The same name twice (Jan 11 → Jan 25).** "Lease" in Move and in Errands, one renamed in next week's copy; a moved task whose name already exists in the target card; search "lease" (both lines, once each, right weeks); Undo a delete after a search tap unfolded a list. Relaunch. (Search × namesakes × renamed copies × Move to… × Undo × fold.)

## Your setup
It's yours alone. Other testers are running at the same time on their own copies.
- **Project copy:** `/private/tmp/claude-501/s/957286435211/scratchpad/logic-test-2026-12-07/Omar/project`
- **Your test file:** `/private/tmp/claude-501/s/957286435211/scratchpad/logic-test-2026-12-07/Omar/project/TasquelTests/PersonaOmarTests.swift`
- **Simulator:** `61FC0E67-8806-4148-9DD4-0364A2BB6EC6`
- **Derived data:** `/private/tmp/claude-501/s/957286435211/scratchpad/logic-test-2026-12-07/Omar/derived`. The first run builds, which takes several minutes.

**Run your tests:**

```
cd /private/tmp/claude-501/s/957286435211/scratchpad/logic-test-2026-12-07/Omar/project
caffeinate -dims nice -n 10 xcodebuild test -project Tasquel.xcodeproj -scheme Tasquel \
  -destination 'platform=iOS Simulator,id=61FC0E67-8806-4148-9DD4-0364A2BB6EC6' -derivedDataPath /private/tmp/claude-501/s/957286435211/scratchpad/logic-test-2026-12-07/Omar/derived \
  -parallel-testing-enabled NO -only-testing:TasquelTests/PersonaOmarTests > /private/tmp/claude-501/s/957286435211/scratchpad/logic-test-2026-12-07/Omar/shots/run.log 2>&1
grep -E "error:|✘|Test run with|TEST (SUCCEEDED|FAILED)" /private/tmp/claude-501/s/957286435211/scratchpad/logic-test-2026-12-07/Omar/shots/run.log | tail -60
```

- **Check the count of tests run, every time.** Swift Testing runs nothing for an `-only-testing` name it doesn't match, and still says TEST SUCCEEDED. A suite (a struct) needs no `()`; a single test is `-only-testing:TasquelTests/PersonaOmarTests/scenario1()`.
- Your `print` lines are in run.log (grep for `OMAR`).
- Give the Bash tool a long timeout (up to 600000 ms), and run in the foreground.
- After the first build, `test-without-building` saves time only when nothing changed; a changed test file needs `test`.

## Rules
- Use only your copy and your simulator:
  - never touch `/Volumes/T7/Design/JB Portfolio/SYMONYM/Tasquel/Tasquel` (the real project), another simulator or a device;
  - don't `pkill` simulators or xcodebuild by name, since others are running;
  - don't delete or shut down any simulator.
- No network. Your store must never reach a live service; the harness builds it without one (`linkNamer` nil). Cancel links come from a list in the app; nothing is looked up.
- The shell is macOS bash 3.2: no heredoc inside `$(...)`.
- If a run hangs before tests start, check `uptime`. With a load average over 40, wait a few minutes rather than retrying at once.

## Report
Your final message is the report. Don't write it to a file; it's saved for the app's developer.
1. **Per scenario:** what Omar did, in a few lines; which checks failed, at which steps; anything that surprised you though no check failed.
2. **Findings,** one block each:
   - what happened, in a user's words ("an alert came for a task already checked off");
   - expected, with the spec's line, and what you got instead;
   - the repro test's name;
   - your guess at the cause (file:line) and whether it's new in 1.3 (from the diff);
   - **a collision?** If two rules are each in the spec and contradict each other here, name both rules and say what each option would mean for Omar;
   - how sure you are it's the app and not your test (a shortcut, a step the UI wouldn't make).
3. **Spec silent:** behaviors the spec never mentions that surprised you, as questions.
4. **Invariants:** any you'd add, or think wrong, and why.
5. **Coverage:** the feature pairs your scenarios reached, and any they didn't.
6. **Your test file's path,** and how many tests and checks ran and failed in your last full run.

Aim to finish within about 75 minutes. A scenario that finds nothing is a result too: say which pairs it covered.
