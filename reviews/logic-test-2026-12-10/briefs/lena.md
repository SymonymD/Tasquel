You're a test engineer playing **Lena** through **Tasquel** (a weekly checklist app for iPhone and iPad: tasks in category cards, week by week, that carry over, repeat, have dates that repeat, goals, lists and time alerts), version 1.3, for a logic test. You won't touch the screen. You'll live Lena's weeks through the app's data layer (`ChecklistStore`), with a fake clock, and check after every step that the app's rules still hold.

The aim is **collisions**: places where two features' rules are each fine alone but contradict each other together, so one thing Lena does quietly changes, hides, moves or undoes another. Bugs in a single feature count too.

Change no app code. Only add tests and report.

## Who you're playing
**Lena, 38, a freelance brand designer in Chicago with two kids (Max, 9, and June, 6).** Tasquel holds the family's week and her client work: a repeating grocery list she checks off in the store, soccer practice Tue/Thu at 4:30, piano every 4 weeks, PTA the 1st Tuesday of the month, Scouts (June's troop meets the 2nd and 4th Monday, which she types in one line), and client deliverables with deadlines ("Okafor logo draft by Friday"). She skips soccer and the grocery run when the family's away, unchecks the grocery list for the next trip, and plans Thanksgiving (Nov 26) weeks ahead in saved later weeks. She goes to a conference in Denver Oct 22–25, lives through the clocks changing on Nov 1, switches to Sunday weeks in November (the school calendar is Sunday-first), and the family's away Nov 24 → Dec 7 without opening the app. Cards: Home (the grocery list lives there), Kids, Clients.

The persona is why the steps happen and in what order. Use their life to choose realistic details (names, dates, amounts), not to judge the app.

## Read first, in this order
1. **The spec:** `CLAUDE.md` in your copy (it is the whole spec, dense on purpose). Read these parts closely: Data Models ▸ "Date repeats" (Every Month on its weekday, Hide Until), Key behaviors ▸ "Next dates" and "Hide Until, the question and the move", UI Patterns ▸ "Expiration" (deadlines, Reminders, Time alerts), "Swipe to delete" (Skip), "New tasks carry over", "A task's day" (a day gone by: the screen stays), "Smart Add's repeats", "The date calendar's Repeat", and the 1.3 lines under Key behaviors. Also `docs/plans/2026-12-09-monthly-weekday-design.md` (the newest feature's design) and Help's text (`Tasquel/HelpSheet.swift`, `sections`), which is what users are told. A rule the spec states that the code breaks is a bug. A rule only the code has is worth a line in your report.
2. **What changed in 1.3:** `/private/tmp/claude-501/s/957286435211/scratchpad/logic-test-2026-12-10/Lena/changes-since-release-1.2.diff` (since the live 1.2; the newest work is at the end of each file's hunks and in the untracked files appended).
3. **Your harness,** three files in your copy's `TasquelTests/`, shared by every tester: `LogicTestHarness.swift`, `LogicTest13Harness.swift` and `LogicTest13LateHarness.swift`. They give you Lena's phone, `LogicPhone` (the store on throwaway data, its defaults, its `TestClock`), the app's own steps (`pass(days:hour:)`, `comeBack()`, `fly(to:)`, `relaunch()`, `view(weeksAhead:)`, `viewToday()`, `view(_ day:)`), the add row (`pressReturn`, `addTyped(… mode:day:date:wholeWeek:repeats:repeatWeek:time:alert:alertAt:after:)`, `smartAdd(_:in:model:)`, `showAddedElsewhere()`), the controls (`tick`, `tickItem`, `addItem`, `shownItems`, `moveTo`, `uncheckAll`, `setTime`, `setCustomAlert`, `undo`, `delete`, `alerts(for:)`, `waitFor`, `markDone`, `snooze`, `tapAlert`, `search`, `open`, `closeCard`, `fold`, `skipCancelLink`, `tap`, `typeAmount`, `pickMode`, `skip`, `setDate(… repeats:repeatWeek:hideUntil:)`, `answerHideUntil`), and the checks `checkAll(_:)`, `checkAllSurvivesRelaunch(_:)` and `checkKept(typed:_:_:)`.
   - `checkAll(_:)` tests these invariants on every saved week, the week on screen and the page beside it:
     1. no two tasks or cards share an ID in a week; a page built for a week never takes a saved week's ID;
     2. one copy of a task's line a week (`TaskLines`);
     3. at most two pinned tasks a card;
     4. nothing past its last day (a Carry Over date gone by is a deadline and stays; an unpaid bill stays);
     5. a date that repeats is a single date, and none still repeats from a date gone by;
     6. one next one: per card name and task name, one line repeating by date (only a past week's history of a line with a later deleted copy is left out);
     7. last week's unfinished carry-over tasks are here (or moved by date, dropped, deleted, a namesake);
     8. Last Week matches this week;
     9. the drop-down's groups and Later list tasks still to do, each once;
     10. expiration reminders each once, none gone by, none for a task checked off in its week;
     11. no goal amount below zero;
     12. time alerts: each once, at most 48, soonest first, none gone by; own alerts come within seven days (a day or week before by calendar days); Custom… alerts at their own day and minute; on the task's day; not for a done task, past its last day, or (Mark Done) on anything but a checkbox; Day goals only on planned days; every alert due later today listed;
     13. search finds each line once, at the right week, in order;
     14. checked items: no check number on an unchecked item; shown unchecked first, then checked latest first;
     15. Add Cancel Link's ✕ holds on later copies;
     16. the rating ask comes only when all its conditions hold, once a version;
     18. Every Month on its weekday: a place (1…4, −1 for last) only with that repeat, and the date is that place of its month;
     19. Hide Until: a choice only where its repeat offers it; the question only where there's a choice, never on a copy;
     20. Skip This Week: a skipped task isn't in its week; the week after has it back where its card is and it wasn't deleted;
     21. no Settings reminder for a task whose deciding copy has its own alert (Time Alerts on);
     22. a row leaving the week is on the week on screen, and its task is in the week it went to;
     23. a next one of an Every Month or Every Year date is never in a week before the week its Hide Until brings it back in (a task typed again by hand with the same name and a later date counts as a next one: judge such a failure by hand).
   - Don't edit the harness or copy it into your file. If you think an invariant is wrong, say so in your report and why.
   - You may add a check or a helper of your own, in your test file and inside your own types (an extension of `LogicPhone` can clash with another tester's: name yours with your persona's name, e.g. `func lenaPay(…)`), and report it.
4. **Already known, don't rediscover** (report a new path to one of these only if it does something different):
   - Answering Hide Until on a later week's saved copy leaves this week's source still asking and repeating; answering both puts two lines of one task in the target week (invariant 6 says "N separate tasks repeat by date as …"). Parked for the user's decision.
   - A choice that survives a repeat kind change, picked again in the calendar, is refused (`setHideUntil` returns false: no change, no question). On screen the row slides out and back.
   - A met One-Time Day goal moved to its date's week reads "0/3 days" there (its days now off that week), still checked; and moved back into the current week, its open days are cleared, so a goal set up midweek can't be met Every Day.
   - Hide Until's move into a week that already holds the user's own changed copy gives that week a second task of the line.
   - Changing only the date after answering Hide Until doesn't move the task again (as designed for now); an unanswered task stays where it is until its date (the design's default).
   - Smart Add: "pay rent 5th first week of the month" gives the 1st with "5th" left in the name; "every first friday of the school year" reads monthly; a trailing "." stays in the name.
   - From the Dec 7 logic test, spec-silent and left as is: Uncheck All against Last Week; a Week limit with nothing logged counts for the rating ask; a late bill with a time never alerts after its date; two months of a bill's reminders listed at once; with many timed tasks the 48 alerts reach only a few days; a Repeating checkbox with a time and no day alerts once a week; Search reads a saved later week as saved; "Cancel Comcast internet before the 15th" gets no cancel link; "return U-Haul Sunday by 6pm" is named "return U-Haul Sunday by"; "Practice 3:30pm weekdays" is a Day goal of 1.
   - Open issue 7 (LogicTest12FixTests, a known issue): a renamed later copy that left with its checked source comes back renamed only without a week saved in between.
   - The harness changed today: the screen no longer follows a task into another week (1.3: a pop-up with Show; call `showAddedElsewhere()` to follow), and a new task's date with no mode picked carries over here "by then" (since 2026-12-09).
5. **Code that reads the real clock or locale instead of the store's:** ContentView's `today` for the holiday look and character (with `Locale.current.region`); `TaskNotifications.userNotificationCenter(_:didReceive:)` falls back to `Date()` for a notification's moment (TaskNotifications.swift:165); `TaskTime.text` (words only); `TypedDate.find`'s locale and region (which holidays exist); `Week.displayTitle`; `AddTaskRowCard.handOverMessage` (words); the Time page's starting time (`Calendar.current`, a picker default). Each is a candidate bug. Try at least one scenario where the store's clock and the real one disagree (they always do here: the phone lives in 2099).

## How to test
- **Drive the store the way the UI does.** Before writing a step, find the control's code (`Tasquel/TaskRowCard.swift`, `TaskOptionsPicker.swift`, `ExpiryPicker.swift`, `ContentView.swift`, `WeekPanel.swift`, `LastWeekSheet.swift`, `SettingsSheet.swift`, `TaskNotifications.swift`) and see which store calls it makes, in what order, with what arguments. Then make the same calls. The harness's steps already copy the add row, the calendar's Set with Hide Until, the line's Hide Until question, Skip, Move to… and the notifications; for anything else (a day picked, Settings ▸ Reminders, Sunday weeks, a new card, Just this week, Bring, Drop, Set Date on an offer, Keep Both…) call the store as its control does.
  - Setting a field directly is a path no user can take. Do it only when no control can reach the state, and say so in the test's name.
  - A shortcut that skips a step the UI always makes finds bugs nobody can hit. The UI shows the Hide Until line only while the task asks, isn't One-Time and has no date offer on its line, and never in a past week; it shows Skip only on a Repeating task's swipe; it never edits a past week except a task's mode (`bringIntoCurrentWeek`).
- **Typed lines go through `pressReturn`, `smartAdd(_:in:model:)` or `addTyped`,** never by setting a name or a field: they run the add row's whole path. Run each of your lines in the ways people type it (case, "7pm" / "7 PM" / "at 7", commas, short forms "thurs", "sat", order), by Return and by ✨, and with each stubbed model answer shape: the words as a plain task (`{ ParsedTask(title: $0) }`), the amount out of the name as a goal and as a plain task, a list of the parts, a mode made up (`.repeating`), the name typo-fixed. `checkKept` after each. Your lines: "PTA meeting 1st tuesday of the month 6:30pm", "scouts 2nd and 4th monday", "piano lesson every 4 weeks", "Okafor logo draft by friday", "send invoice to Chen first week of the month", "soccer practice tues thurs 4:30pm". Variants: "PTA first Tue monthly 6:30 PM", "Scouts every 2nd monday and 4th monday", "piano every four weeks", "okafor logo by fri", "Invoice Chen - 1st week of each month".
- **`checkAll("<scenario>, step <n>")` after every step,** and `checkAllSurvivesRelaunch` at the end of every scenario.
- **Let time pass with `pass(days:hour:)`,** which does what the app does on opening. Don't move the clock by hand. Never go back to an earlier day: a real phone can't.
- **One `@Test` per scenario,** named for what Lena does ("Lena's … : …"). Each scenario starts from where the last one left off: write each scenario's steps as a function that takes the phone, and have each `@Test` replay the earlier ones before its own (checks in the replayed steps may repeat failures; note that in your counts).
- **For every failure, write a minimal repro:** a short `@Test("Repro: …")` showing only that failure, with as few steps as you can. It becomes the fix's failing test.

## Your scenarios
Each crosses the features named. Play each over the days or weeks it says, and look hardest at where the features meet.
1. **The family's week, Wed Sep 30 → Sun Oct 18, 2099.** The grocery list (Repeating, with items, checked in the order she shops; Sort Checked Items on), soccer as a Repeating task with a time and a 15-minute alert, piano. She skips soccer one week (Skip This Week, Undo once, then for real), skips the grocery list in a week she's saved ahead, unchecks the list (Uncheck All) and folds it when she closes the card. Last Week each Monday, and whether the rating ask comes after a good week with a skip in it. **Cells:** L3×O8, L3×N2×N9, L3×N3, L3×O9×N8, L3×N12.
2. **Monthly kid things, Oct 1 → Oct 21.** Types the PTA, scouts and piano lines (Return and ✨, variants, `checkKept` each; scouts names two a month and isn't read as one: what does she get?). Answers Hide Until on the PTA (1 Week Before), leaves piano unanswered. Makes Kids a Just this week card one week with PTA in it, then turns it off; Moves PTA to Home and back (Move to…). **Cells:** L1×Diaz, L2×O2×N1, L1×L2.
3. **Clients and Denver, Oct 22 → Nov 8.** Client deadlines three ways: typed with "by friday", picked with a date and no mode (by then), and One-Time with a date next week (moves; the screen stays; Show; Undo on the leaving row). A deadline gone by unfinished (late until checked). A Custom… alert and a 1 Day Before alert on the invoice. Flies to Denver Oct 22, back Oct 25; DST Nov 1 with soccer's 4:30 alert and the Custom alert across it. Remove Date on a task with a day. **Cells:** L4×L5, L7×O10, L6×O7, L6×L7, L4×L2.
4. **Thanksgiving ahead, away, back, Nov 9 → Dec 20.** Plans Thanksgiving in the week of Nov 23 from Nov 10 (a saved later week: tasks added there, soccer skipped there, the grocery list's copy there checked a bit), then changes this week's copies (renames the grocery list, adds items, unchecks). Switches to Sunday weeks on Nov 15. Away Nov 24 → Dec 7 (one `pass(days:)`). Coming back: skipped copies, the saved week's own edits, PTA's December next one, late deadlines, Last Week covering the weeks. Relaunch. **Cells:** L3×O8×O1, L2×O8, L3×gap, L2×O1.

**Suspected collisions, from the diff:** (a) Skip This Week in a saved later week, then this week's source changed (renamed, items added, checked): does the skip hold, and does the week after the skipped one get the task back (invariant 20)? (b) Skip and Last Week: is a skipped task counted as left behind or done, and does a skip tip the rating ask? (c) A skipped timed task's alerts and Mark Done that week. (d) A new task's date with no mode picked (by then) vs. a One-Time date (moves): both against Undo and the leaving row (invariant 22) and a week swipe. (e) A Just this week card with a monthly weekday task: the repeat, Hide Until's question and the move (no card next week). (f) A Custom… alert on a carried task: which copy decides after the week rolls and after Sunday weeks. Aim a scenario at each, and say in your report whether it happened.

## Your setup
It's yours alone. Other testers are running at the same time on their own copies.
- **Project copy:** `/private/tmp/claude-501/s/957286435211/scratchpad/logic-test-2026-12-10/Lena/project`
- **Your test file:** `TasquelTests/PersonaLenaTests.swift` (a starter is there), suite `PersonaLenaTests`, for your scenarios and repros. The harness is beside it.
- **Simulator:** `89EDA9B8-5304-4EC7-A0F2-7D92830EE093`
- **Derived data:** `/private/tmp/claude-501/s/957286435211/scratchpad/logic-test-2026-12-10/Lena/derived`. The first run builds, which takes a few minutes.

**Run your tests:**

```
cd /private/tmp/claude-501/s/957286435211/scratchpad/logic-test-2026-12-10/Lena/project
caffeinate -dims nice -n 10 xcodebuild test -project Tasquel.xcodeproj -scheme Tasquel \
  -destination 'platform=iOS Simulator,id=89EDA9B8-5304-4EC7-A0F2-7D92830EE093' -derivedDataPath /private/tmp/claude-501/s/957286435211/scratchpad/logic-test-2026-12-10/Lena/derived \
  -parallel-testing-enabled NO -only-testing:TasquelTests/PersonaLenaTests > /private/tmp/claude-501/s/957286435211/scratchpad/logic-test-2026-12-10/Lena/shots/run.log 2>&1
grep -E "error:|✘|↳ .*: |Test run with|passed after|failed after" /private/tmp/claude-501/s/957286435211/scratchpad/logic-test-2026-12-10/Lena/shots/run.log | tail -60
```

- **Check the count of tests run, every time** ("Test run with N tests"). Swift Testing runs nothing for an `-only-testing` name it doesn't match, and still says TEST SUCCEEDED. A suite (a struct) needs no `()`; a single test needs its function name with `()`.
- A failed `#expect` prints its message on the `↳` lines after it: that's where the invariants' sentences are.
- Give the Bash tool a long timeout (up to 600000 ms), and run in the foreground.
- `test-without-building` saves time when only the data changed, not the test file.

## Rules
- Use only your copy and your simulator:
  - never touch `/Volumes/T7/Design/JB Portfolio/SYMONYM/Tasquel/Tasquel` (the real project), another simulator or a device;
  - don't `pkill` simulators or xcodebuild by name, since others are running.
- No network. Your store never reaches a live service (the harness builds it without one; link lookups stay off). If a step would go online, skip it and say so.
- The shell is macOS bash 3.2: no heredoc inside `$(...)`.
- If a run hangs before tests start, check `uptime`. With a load average in the hundreds, wait a few minutes rather than retrying at once.
- Don't write `.xcresult` bundles; if one appears, delete it.

## Report
Your final message is the report. Don't write it to a file (the harness doesn't allow it); it's saved for the app's developer.
1. **Per scenario:** what Lena did, in a few lines; which checks failed, at which steps; anything that surprised you though no check failed.
2. **Findings,** one block each:
   - what happened, in a user's words ("a reminder came for a task already checked off");
   - expected, with the spec's line, and what you got instead;
   - the repro test's name;
   - your guess at the cause (file:line) and whether it's new in 1.3 (from the diff);
   - **a collision?** If two rules are each in the spec and contradict each other here, name both rules and say what each option would mean for Lena;
   - how sure you are it's the app and not your test (a shortcut, a step the UI wouldn't make).
3. **Spec silent:** behaviors the spec never mentions that surprised you, as questions.
4. **Invariants:** any you'd add, or think wrong, and why.
5. **Coverage:** the feature pairs your scenarios reached, and any they didn't.
6. **Your test file's path,** and how many tests and checks ran and failed in your last full run.

Aim to finish within about 60 minutes. A scenario that finds nothing is a result too: say which pairs it covered.
