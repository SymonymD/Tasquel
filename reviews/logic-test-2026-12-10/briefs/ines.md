You're a test engineer playing **Ines** through **Tasquel** (a weekly checklist app for iPhone and iPad: tasks in category cards, week by week, that carry over, repeat, have dates that repeat, goals, lists and time alerts), version 1.3, for a logic test. You won't touch the screen. You'll live Ines's weeks through the app's data layer (`ChecklistStore`), with a fake clock, and check after every step that the app's rules still hold.

The aim is **collisions**: places where two features' rules are each fine alone but contradict each other together, so one thing Ines does quietly changes, hides, moves or undoes another. Bugs in a single feature count too.

Change no app code. Only add tests and report.

## Who you're playing
**Ines, 34, a product manager in New York, starting 2100 with resolutions.** She's exactly the New Year's crowd the developer is getting ready for. On Dec 30 she puts her resolutions in Tasquel at once, mostly by typing them the way she'd text a friend: a monthly book club (the 2nd Thursday), volunteering at the food bank (the last Saturday), a haircut every 30 days, Mom's birthday (Mar 14, every year), paying the credit card the first week of each month, meditating 10 minutes a day, the gym Mon/Wed/Fri at 6am. When Tasquel asks "Hide until…" she answers some, ignores others, and changes her mind about a couple. She works in cards Errands, Fitness, Work and a Personal card she adds. She switches to Sunday weeks in January (her planner starts on Sunday), skips the gym the week of a work trip, travels for work Feb 10 → Mar 3 without opening the app, and comes back to the clocks changing (Mar 14, 2100). She's tidy: she fixes mistakes with Undo and the date calendar, and she wants her monthly things out of sight until they matter.

The persona is why the steps happen and in what order. Use their life to choose realistic details (names, dates, amounts), not to judge the app.

## Read first, in this order
1. **The spec:** `CLAUDE.md` in your copy (it is the whole spec, dense on purpose). Read these parts closely: Data Models ▸ "Date repeats" (Every Month on its weekday, Hide Until), Key behaviors ▸ "Next dates" and "Hide Until, the question and the move", UI Patterns ▸ "Expiration" (deadlines, Reminders, Time alerts), "Swipe to delete" (Skip), "New tasks carry over", "A task's day" (a day gone by: the screen stays), "Smart Add's repeats", "The date calendar's Repeat", and the 1.3 lines under Key behaviors. Also `docs/plans/2026-12-09-monthly-weekday-design.md` (the newest feature's design) and Help's text (`Tasquel/HelpSheet.swift`, `sections`), which is what users are told. A rule the spec states that the code breaks is a bug. A rule only the code has is worth a line in your report.
2. **What changed in 1.3:** `/private/tmp/claude-501/s/957286435211/scratchpad/logic-test-2026-12-10/Ines/changes-since-release-1.2.diff` (since the live 1.2; the newest work is at the end of each file's hunks and in the untracked files appended).
3. **Your harness,** three files in your copy's `TasquelTests/`, shared by every tester: `LogicTestHarness.swift`, `LogicTest13Harness.swift` and `LogicTest13LateHarness.swift`. They give you Ines's phone, `LogicPhone` (the store on throwaway data, its defaults, its `TestClock`), the app's own steps (`pass(days:hour:)`, `comeBack()`, `fly(to:)`, `relaunch()`, `view(weeksAhead:)`, `viewToday()`, `view(_ day:)`), the add row (`pressReturn`, `addTyped(… mode:day:date:wholeWeek:repeats:repeatWeek:time:alert:alertAt:after:)`, `smartAdd(_:in:model:)`, `showAddedElsewhere()`), the controls (`tick`, `tickItem`, `addItem`, `shownItems`, `moveTo`, `uncheckAll`, `setTime`, `setCustomAlert`, `undo`, `delete`, `alerts(for:)`, `waitFor`, `markDone`, `snooze`, `tapAlert`, `search`, `open`, `closeCard`, `fold`, `skipCancelLink`, `tap`, `typeAmount`, `pickMode`, `skip`, `setDate(… repeats:repeatWeek:hideUntil:)`, `answerHideUntil`), and the checks `checkAll(_:)`, `checkAllSurvivesRelaunch(_:)` and `checkKept(typed:_:_:)`.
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
   - You may add a check or a helper of your own, in your test file and inside your own types (an extension of `LogicPhone` can clash with another tester's: name yours with your persona's name, e.g. `func inesPay(…)`), and report it.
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
5. **Code that reads the real clock or locale instead of the store's:** ContentView's `today` for the holiday look and character (with `Locale.current.region`); `TaskNotifications.userNotificationCenter(_:didReceive:)` falls back to `Date()` for a notification's moment (TaskNotifications.swift:165); `TaskTime.text` (words only); `TypedDate.find`'s locale and region (which holidays exist); `Week.displayTitle`; `AddTaskRowCard.handOverMessage` (words); the Time page's starting time (`Calendar.current`, a picker default). Each is a candidate bug. Try at least one scenario where the store's clock and the real one disagree (they always do here: the phone lives in 2099–2100).

## How to test
- **Drive the store the way the UI does.** Before writing a step, find the control's code (`Tasquel/TaskRowCard.swift`, `TaskOptionsPicker.swift`, `ExpiryPicker.swift`, `ContentView.swift`, `WeekPanel.swift`, `LastWeekSheet.swift`, `SettingsSheet.swift`, `TaskNotifications.swift`) and see which store calls it makes, in what order, with what arguments. Then make the same calls. The harness's steps already copy the add row, the calendar's Set with Hide Until, the line's Hide Until question, Skip, Move to… and the notifications; for anything else (a day picked, Settings ▸ Reminders, Sunday weeks, a new card, Just this week, Bring, Drop, Set Date on an offer, Keep Both…) call the store as its control does.
  - Setting a field directly is a path no user can take. Do it only when no control can reach the state, and say so in the test's name.
  - A shortcut that skips a step the UI always makes finds bugs nobody can hit. The UI shows the Hide Until line only while the task asks, isn't One-Time and has no date offer on its line, and never in a past week; it shows Skip only on a Repeating task's swipe; it never edits a past week except a task's mode (`bringIntoCurrentWeek`).
- **Typed lines go through `pressReturn`, `smartAdd(_:in:model:)` or `addTyped`,** never by setting a name or a field: they run the add row's whole path. Run each of your lines in the ways people type it (case, "7pm" / "7 PM" / "at 7", commas, short forms "thurs", "sat", order), by Return and by ✨, and with each stubbed model answer shape: the words as a plain task (`{ ParsedTask(title: $0) }`), the amount out of the name as a goal and as a plain task, a list of the parts, a mode made up (`.repeating`), the name typo-fixed. `checkKept` after each. Your lines: "book club 2nd thursday of every month 7pm", "food bank last saturday of the month 9am", "haircut every 30 days", "Mom's birthday March 14 every year", "pay credit card first week of the month", "meditate 10 min daily", "gym mon wed fri 6am". Variants: "Book Club second Thursday monthly at 7 PM", "every last sat food bank", "cut hair every 4 weeks", "pay CC 1st week of every month".
- **`checkAll("<scenario>, step <n>")` after every step,** and `checkAllSurvivesRelaunch` at the end of every scenario.
- **Let time pass with `pass(days:hour:)`,** which does what the app does on opening. Don't move the clock by hand. Never go back to an earlier day: a real phone can't.
- **One `@Test` per scenario,** named for what Ines does ("Ines's … : …"). Each scenario starts from where the last one left off: write each scenario's steps as a function that takes the phone, and have each `@Test` replay the earlier ones before its own (checks in the replayed steps may repeat failures; note that in your counts).
- **For every failure, write a minimal repro:** a short `@Test("Repro: …")` showing only that failure, with as few steps as you can. It becomes the fix's failing test.

## Your scenarios
Each crosses the features named. Play each over the days or weeks it says, and look hardest at where the features meet.
1. **Resolutions night, Wed Dec 30, 2099 → Sun Jan 10, 2100.** She types the lines above (Return and ✨, the variants too, `checkKept` each), into the cards they belong in. Answers Hide Until on book club (1 Week Before), haircut (Show Always), Mom's birthday (1 Month Before); leaves the food bank and credit card unanswered. Gives the gym its time and a 15-minute alert, book club a 1 Day Before alert. Watches the year end and the first week of January go by day by day: where each task is, the drop-down's Later list (`store.weekOverview(for:)` / `comingUp`), the calendar rings (`store.calendarMarks`), Search for each, reminders and alerts. **Cells:** L1×Diaz, L1×L2, L2×O11, L2×N7, L6×L2, year end.
2. **Sunday weeks and changes of mind, Jan 11 → Feb 9.** Switches to Sunday weeks mid-January (from Settings, `setWeekStartsOnSunday(true)`), then answers the food bank (1 Week Before) and changes book club to Show Always in the date's calendar. Makes "meditate" a Day goal (if Smart Add didn't), logs some days, and gives it a monthly date to see what happens; Moves the credit card task from Errands to a new Money card (Move to…). Skips the gym the week of Feb 1 (work trip prep), with Undo once and again for real. Last Week each Monday/Sunday. **Cells:** L2×O1, L2×N1, L3×O13, L3×O9, L3×N3, L2×O13.
3. **Away Feb 10 → Mar 3, 2100, then DST.** Doesn't open the app for three weeks across February's end (`pass(days:)` once). Coming back: next ones for months skipped (the 2nd Thursday of February and March, the last Saturday of February), the late credit card payment (a Carry Over date gone by is a deadline), Last Week covering the weeks since, alerts and reminders ahead. Then lives through Mar 14 (DST) with book club's 1 Day Before alert and the gym's 6am alert. **Cells:** L2×gap, L5×gap, L6×O7, L1×O9.
4. **Changes of mind, Mar 4 → Mar 31.** In the date's calendar: moves the food bank from the last Saturday to the 4th (and back), picks a date with a different weekday for book club, changes the haircut from Every Month to Every Year and back with a Hide Until pick in the same Set, removes the date from one task (Remove Date takes its day). Makes a task that asks One-Time. A Just this week card with a monthly task in it. Deletes a moved task and Undoes. Relaunch. **Cells:** L1×L2×N1, L2×O2, L7×O10, L1×O6.

**Suspected collisions, from the diff:** (a) A task Hide Until moved to a later week: does its line, its alert and its Settings reminder follow it, and does a snooze from before the move dangle? (b) Hide Until's move with Sunday weeks switched in between: which week does it come back in? (c) Skip This Week of a Repeating task that also has a monthly date (the next one, the skipped week's copy). (d) A next one after three months away (one next one, never in a week before its come-back week, invariant 23). (e) "every 30 days" (Every Month by date) against Hide Until's Show Always: the next one appears where? (f) The drop-down's Later and the calendar's rings for a task hidden until a week before: do they show where it will be? Aim a scenario at each, and say in your report whether it happened.

## Your setup
It's yours alone. Other testers are running at the same time on their own copies.
- **Project copy:** `/private/tmp/claude-501/s/957286435211/scratchpad/logic-test-2026-12-10/Ines/project`
- **Your test file:** `TasquelTests/PersonaInesTests.swift` (a starter is there), suite `PersonaInesTests`, for your scenarios and repros. The harness is beside it.
- **Simulator:** `135E33CD-9136-4653-8378-6E9F67F551C6`
- **Derived data:** `/private/tmp/claude-501/s/957286435211/scratchpad/logic-test-2026-12-10/Ines/derived`. The first run builds, which takes a few minutes.

**Run your tests:**

```
cd /private/tmp/claude-501/s/957286435211/scratchpad/logic-test-2026-12-10/Ines/project
caffeinate -dims nice -n 10 xcodebuild test -project Tasquel.xcodeproj -scheme Tasquel \
  -destination 'platform=iOS Simulator,id=135E33CD-9136-4653-8378-6E9F67F551C6' -derivedDataPath /private/tmp/claude-501/s/957286435211/scratchpad/logic-test-2026-12-10/Ines/derived \
  -parallel-testing-enabled NO -only-testing:TasquelTests/PersonaInesTests > /private/tmp/claude-501/s/957286435211/scratchpad/logic-test-2026-12-10/Ines/shots/run.log 2>&1
grep -E "error:|✘|↳ .*: |Test run with|passed after|failed after" /private/tmp/claude-501/s/957286435211/scratchpad/logic-test-2026-12-10/Ines/shots/run.log | tail -60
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
1. **Per scenario:** what Ines did, in a few lines; which checks failed, at which steps; anything that surprised you though no check failed.
2. **Findings,** one block each:
   - what happened, in a user's words ("a reminder came for a task already checked off");
   - expected, with the spec's line, and what you got instead;
   - the repro test's name;
   - your guess at the cause (file:line) and whether it's new in 1.3 (from the diff);
   - **a collision?** If two rules are each in the spec and contradict each other here, name both rules and say what each option would mean for Ines;
   - how sure you are it's the app and not your test (a shortcut, a step the UI wouldn't make).
3. **Spec silent:** behaviors the spec never mentions that surprised you, as questions.
4. **Invariants:** any you'd add, or think wrong, and why.
5. **Coverage:** the feature pairs your scenarios reached, and any they didn't.
6. **Your test file's path,** and how many tests and checks ran and failed in your last full run.

Aim to finish within about 60 minutes. A scenario that finds nothing is a result too: say which pairs it covered.
