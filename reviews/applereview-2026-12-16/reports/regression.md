**Regression review (Everyday), Tasquel 1.3 (17) with tonight's fixes. Device: iPhone 17 Pro sim AA3B65AF.** The brief says this simulator runs iOS 26.3, but it is actually **iOS 27.2** (`simctl` lists runtime iOS-27-2). The keyboard still typed fine in my runs. The Mac was at load 290–345. I spent about 50 minutes.

## Findings (most severe first)

**1. Fix 12 reads verse numbers, scores and durations as a time of day. The numbers drop out of the name and an alert gets set. Minor.**
- Steps: type "Read John 13:34", "Matthew 18:20", "score 14:12", "Run marathon in 03:45" or "Watch 20:20 documentary", then press Return.
- Expected: these aren't times, so the numbers stay in the name. "John 3:16" and "ratio 16:9" do stay.
- Actual, as read by the rules (unit test):
  - "Read John" at 1:34 PM
  - "Matthew" at 6:20 PM
  - "score" at 2:12 PM
  - "Run marathon in" at 3:45 AM
  - "Watch documentary" at 8:20 PM
  - Each one gets a time, a bell, and a scheduled alert.
- Evidence: `TasquelTests/ReviewRegressionTimeWordsTests.notTimes`, which failed 5 of 7 cases in both runs. Log: `/Volumes/T7/Scratch/applereview-2026-12-16/Regression/shots/unit.log` (REVIEW lines).
- Cause: the new bare alternative `\b(?:0\d|1[3-9]|2[0-3]):[0-5]\d` at `Tasquel/ParsedTask.swift:1068` matches any HH:MM, with no context.
- Fix: take a bare 24-hour HH:MM only when the words also hold a day or date ("friday 21:00"), or when it ends the text and comes right after a verb or task word. Never take it after "in", after a capitalized name, or before more words.

**2. A 24-hour range loses both times. Minor (data loss).**
- "Shift wed 13:00-21:00" becomes "Shift" with **no time**. Both times are gone from the name and nothing is saved.
- "Shift wed 13:00 - 21:00" becomes "Shift 21:00" with no time, so the start is lost.
- Compare: "Shift wed 1pm-9pm" is read correctly as 1 PM.
- Evidence: `ReviewRegressionTimeWordsTests.twoTimes`, which failed 2 of 3 cases.
- Cause: the 24-hour form isn't part of the range alternatives (`ParsedTask.swift:1068`). Two matches mean `timeOfDayFound` returns nothing (`:1083`), yet the day-phrase stripping still removes them. That stripping uses `endOrTime` (`:1074`) through `relative.named`, called at `SmartAddReading.swift:124`.
- Fix: add HH:MM–HH:MM to the range alternative, or leave the name alone when no single time is taken.

**3. A single pasted line that ends in a line break is read by Smart Add, not added as typed. Minor.**
- Steps: copy one whole line from Notes, "dentist dec 22 3pm⏎", and paste it into Add Task.
- Expected: it goes in as typed, since pasted lines always go in as typed.
- Actual: it is added read, as "dentist · carry over · until Tue, Dec 22", 3:00 PM.
- Reproduced twice.
- Evidence: `ReviewRegressionFieldUITests.testSinglePastedLineEndingInNewlineGoesInAsTyped`. Screenshot: `/Volumes/T7/Scratch/applereview-2026-12-16/Regression/shots/reg-paste-one-line-nl.png`.
- Cause: `TaskRowCard.swift:5979` keeps `pasted` only when there are more than one line or text after the break. One line plus its break falls through to Return's Smart Add (`:5989`).
- Fix: treat a one-line paste with its break as pasted too. Keep the guard only for a Return typed after an autocorrection, where the change minus the "\n" is a replacement, not new text.

**4. Fix 8 doesn't reach Add Item or Add Sub-task: the last pasted line still stays in the field. Minor.**
- Steps: in Groceries, tap Add Item and paste "Bread⏎Butter⏎Jam".
- Actual: Bread and Butter are added; "Jam" stays in the field.
- Reproduced once on screen. The code confirms it: `submitTypedSubtask` (`TaskRowCard.swift:3157`) never uses `restAsALine`, and only `AddTaskRowCard`'s onChange passes `pasted`.
- Evidence: `ReviewRegressionFieldUITests.testPasteIntoAddItemAddsLastLineToo`. Screenshot: `/Volumes/T7/Scratch/applereview-2026-12-16/Regression/shots/reg-paste-add-item.png`.
- Fix: apply the same paste detection and `restAsALine` in `submitTypedSubtask`.

**Questioned, not reported as bugs:**
- "yoga every monday" typed on Wednesday goes to next week with the "Added to next week" pop-up. Fix 4a covers only non-repeating days, so this is not from tonight, but it reads against "a day gone by stays in this week". Screenshot: `/Volumes/T7/Scratch/applereview-2026-12-16/Regression/shots/reg-note-yoga_every_monday.png`.
- Since Tab now ends a line, a row pasted from a spreadsheet ("Milk⇥2") becomes two tasks.

## Couldn't verify: fix 1 (the notification ask)
- `ReviewRegressionPromptUITests.testNoAskWithoutDateThenOneAskForDateAndTime` was run once on a fresh install with real data.
- No prompt appeared for plain, goal, list or days-task adds. But **none appeared for "dentist dec 29 3pm" either**, even though that hits the time branch the first review saw ask.
- So iOS on this simulator most likely already had a notification decision that survived the uninstall. The result says nothing either way.
- The Date Reminders-off test stopped at Settings navigation, which is a problem in my test.
- Re-run both on a simulator that has had notification permission reset.

## Checked and fine
- Several pasted lines with no break at the end: all three go in as typed and the field ends empty.
- Paste into a field that already holds words: "Buy " + "milk⏎eggs" gives "Buy milk" and "eggs".
- One pasted line with no break stays in the field and nothing is added.
- Typing one key at a time, then Return: Smart Add still runs.
- Typing a whole line then Return, "call mom friday 21:00": read correctly, with 9 PM.
- 24-hour times "21:00", "07:15", "05:30" (5:30 AM) and "13:00" are read. "10:30" alone is not; "at 5" is still 5 PM; "at 10:30" and "9pm" unchanged.
- The "Added" note:
  - "dentist friday": one-time
  - "yoga every friday": repeating
  - "Read 90 pages": carry over goal
  - "Packing list": carry over list
  - "call bob monday": carry over, no longer "one-time"
- Field lines: 2 at AX-XXXL (1.97 times the empty height) and about 4 at the default size. Return still adds.
- AX options sheet: Cancel is at the top. After Cancel the words ("Dentist") and the pick (Repeating) are kept and the keyboard comes back. Return then adds it as Repeating.
- Bar colors: in Light the blue is deeper, in Dark lighter, in Seasonal a burnt orange. All are legible and nothing else changed color. The Retro screenshot was taken but I didn't look at it closely.
- Last Week on Dec 23: Dec 22 sits under Unfinished; Dec 23 (today) and Dec 26 sit under Still to come.
- No crash or hang in any run.

## Test files
- `/Volumes/T7/Scratch/applereview-2026-12-16/Regression/project/TasquelTests/ReviewRegressionTimeWordsTests.swift`:
  - `notTimes` covers #1.
  - `twoTimes` covers #2.
  - `twentyFour`, `unchanged` and `typedLines` are the fine checks.
- `/Volumes/T7/Scratch/applereview-2026-12-16/Regression/project/TasquelUITests/ReviewRegressionFieldUITests.swift`:
  - `testSinglePastedLineEndingInNewlineGoesInAsTyped` covers #3.
  - `testPasteIntoAddItemAddsLastLineToo` covers #4.
  - The fine checks:
    - pastes: `testPastedLinesAllGoInAsTyped`, `testPasteIntoFieldWithWords`, `testPasteOneLineStaysInField`
    - Return: `testTypedThenReturnStillRunsSmartAdd`, `testWholeLineTypedThenReturnRunsSmartAdd`
    - notes: `testNote*`
    - field lines: `testFieldGrowsToFourLinesAtDefaultSize`, `testFieldTwoLinesAtAXXXL`
    - AX sheet: `testAXSheetCancelKeepsWordsAndPicks`
    - bar colors: `testBarColorsEachAppearance`
- `/Volumes/T7/Scratch/applereview-2026-12-16/Regression/project/TasquelUITests/ReviewRegressionLastWeekUITests.swift`: `testStillToComeKeepsTodayAndLaterOnly` passes.
- `/Volumes/T7/Scratch/applereview-2026-12-16/Regression/project/TasquelUITests/ReviewRegressionPromptUITests.swift`: fix 1. Run each test after an uninstall **and** a notification-permission reset. The Settings navigation in the Date Reminders-off test needs fixing.
- Screenshots are `/Volumes/T7/Scratch/applereview-2026-12-16/Regression/shots/reg-*.png`; logs are `field.log`, `run2.log`, `run3.log` and `unit.log` in the same folder.

## Try on your phone
- Type "Read John 13:34" and "Shift wed 13:00-21:00" with Apple Intelligence on. Does the model's reading also lose the numbers or add an alert?
- Copy one line from Notes, including its line break, and paste it into Add Task. Is it added as typed or read?
- On a spare device or after a backup, type "dentist dec 29" as the first task with a date (no time). Does iOS ask to allow notifications exactly once?
- At the largest text size, type a long task. Does scrolling inside the two-line field keep the caret's line in sight?
