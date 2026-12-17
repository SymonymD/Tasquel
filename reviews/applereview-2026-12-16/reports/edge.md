## Edge cases and small screens: Tasquel 1.3 (17) on iPhone SE (3rd gen), iOS 26.3, simulator 1E9275B9

The Mac was under very heavy load the whole time (load average 340–460). Setup steps took up to 60 s, so timings are not meaningful. I found two real issues. Neither is a rejection risk.

### Findings

**1. Major: at the largest text size on the SE, the line being typed in the new task field is hidden under the keyboard bar**
- **Device and settings:** SE, `UICTContentSizeCategoryAccessibilityXXXL`, `-isolatedData -demoToday 2026-12-16`.
- **Steps:** open Errands, tap Add Task, type a task that wraps to 4 or more lines, e.g. "Pick up the dry cleaning and the groceries on the way home friday 9pm".
- **Expected:** the spec (New task field, "an SE at the largest text sizes") says the field is kept in view. The line with the caret should be above the bar.
- **Actual:**
  - The field is 248.5 pt tall (y 125 to 373.5) while the bar starts at about 345. Done's top is at 355.
  - The caret line ("9pm") is half under the bar.
  - The first lines have scrolled out of sight inside the field.
  - The Smart Add card under the field can't be seen at all, so a VoiceOver or low-vision user can't check what they're typing or what it will become.
- **Reproduced:** 3 runs with two different texts (one long unbroken word, one sentence).
- **Evidence:** `shots/edge-typing-axxxxl.png`, `shots/edge-bar-longword-xxxl.png`, `shots/crop-longword-s.png`. Test `testTypedLineAboveBarAtAXXXXL` fails with `XCTAssertLessThanOrEqual failed: ("373.5") is greater than ("355.0")` (run4.log, run5.log).
- **Likely cause:**
  - `Tasquel/TaskRowCard.swift:6065–6083`: when the field is taller than the room above the bar, `keepPreviewInView` scrolls to `panelFieldID` with `.top`. The field's top is pinned 8 pt under the cards, so its bottom falls under the bar.
  - `TaskRowCard.swift:4853` lets the field grow to 4 lines (`lineLimit(1...4)`), which at AX-XXXL (about 62 pt a line) is more than the SE's roughly 230 pt of room.
- **Suggested fix:** limit the field's lines to what fits in `roomAboveBar` (1–2 lines at accessibility sizes, scrolling inside). Or, when it doesn't fit, keep the field's bottom (the caret) above the bar rather than its top.

**2. Minor: a 24-hour time ("21:00", "14:30") isn't read as the task's time; it stays in the name**
- **Device and settings:** any device. Found with `-AppleLocale de_DE`, but the region makes no difference.
- **Steps:** type "Call mom friday 21:00" and press Return.
- **Expected:** a task "Call mom" on Friday at 21:00 with its reminder, as "9pm" or "at 21:00" give.
- **Actual:** the task is named "Call mom Friday 21:00", with no time and no alert. The Added note says "Added Call mom Friday 21:00 · one-time".
- **Why it matters:** the app shows times in 24-hour format in those regions, so users there will type them that way. "at 21:00" works. A bare "Train 07:15" is added as typed.
- **Reproduced:** UI test in two runs, plus a unit test.
- **Evidence:**
  - Test `testGermanRegionAmountsAndTimes` (run6.log, run-final.log): `"Call mom friday 21:00" is named Call mom` fails, and the tree shows `Call mom Friday 21:00|Friday`.
  - Unit test `ReviewEdgeTimeWordsTests.twentyFourHour` fails for all three phrases (unit3.log).
  - Screenshot `shots/edge-german-callmom.png`.
- **Likely cause:** in `Tasquel/ParsedTask.swift:1066` (the `timeOfDay` regex), a time without am/pm only matches after "at" or "@". There is no plain `\b([01]?\d|2[0-3]):[0-5]\d\b` form.
- **Suggested fix:** accept `HH:MM` with hour 13–23, or with a leading zero, as a 24-hour time. Leave plain "3:30" as it is now.

### Checked and fine
- **Travel:** "Dentist friday 9pm" made in New York keeps "due in 2 days, on Friday, December 18" and "9:00 PM, alert", with no duplicate, after relaunching in Kiritimati (UTC+14), Pago Pago (UTC−11) and Tokyo.
- **Kiritimati on the real clock:** the day strip says "Today, Thursday, December 17" while it was Dec 16 at home. "Lunch today" is due today.
- **Sunday Dec 20 in Kiritimati and Pago Pago:** "monday" stays in this week dated Mon Dec 21; "tomorrow" goes to next week with the "Added to next week" pop-up (by design).
- **Year end:**
  - Dec 31 "friday" is due tomorrow (Jan 1).
  - Dec 28 "first saturday of the month" is Sat Jan 2, "every month on the first Saturday". The weekday stays in the name, which is by design.
- **Reminder times across DST (unit test, 5 zones):** across Mar 14 2027 in New York, Phoenix, Tokyo, Kiritimati and Pago Pago, a 9 PM alert comes at 9:00 PM, "1 day before" at 9 PM the day before, and "30 min before" at 8:30 PM.
- **Options panel at XXXL (non-accessibility):** the panel and its Time and Reminder pages fit on the SE; Add Task and Set can be tapped and are clear of the bar.
- **Options at AX-XXXL:** they open as a sheet with Add Task pinned at the bottom and it adds. Pulling the sheet down adds nothing and keeps the words.
- **Bar at AX-XXXL with ✨ lit:** Done, the type and mode button and Smart Add stay on screen without overlapping. Smart Add stays a sparkle, as the spec says.
- **Pasted lines:** emoji, Hebrew (right-to-left), a link and "Read 90 pages" go in as typed, one task each, with fake link names. The last line has no line break after it, so it stays in the field until Return or Done (spec: "finished lines").
- **100 tasks:** 100 pasted tasks, then one more added at the top. It is added and in view, and the field keeps the keyboard.
- **Lifecycle:**
  - A force-quit right after adding keeps the task.
  - Backgrounding mid-typing adds the words as a task, once (spec: "added however the keyboard closes").
- **Arabic language/region:** the panel works and adds. Dates show as "14 Dec"; the app isn't localized, so the layout stays left-to-right.
- **Decimal comma:** "Run 2,5 km a week" gives a goal of 2.5 km.

### Test files
- `/Volumes/T7/Scratch/applereview-2026-12-16/Edge/project/TasquelUITests/ReviewEdgeUITests.swift`
  - Finding 1: `testTypedLineAboveBarAtAXXXXL`.
  - Finding 2: `testGermanRegionAmountsAndTimes`.
  - Checked and fine: `testTravelKeepsDateAndTime`, `testKiritimatiRealToday`, `testSundayInFarZones`, `testYearEndFriday`, `testFirstSaturdayAcrossYearEnd`, `testOptionsPanelAddTaskReachableAtXXXL`, `testOptionsSheetDismissKeepsWordsXXXL`, `testPanelPagesFitAtXXXL`, `testBarWithLongWordAtXXXL`, `testPastedLinesWithLinkEmojiRTL`, `testHundredTasksThenAddAtTop`, `testForceQuitRightAfterAddSaves`, `testBackgroundMidTypingKeepsWords`, `testArabicNewTaskField`.
  - Every check-and-fine test passed on its last run. `testForceQuitRightAfterAddSaves` and `testGermanRegionAmountsAndTimes` were cut off in the very last run because my runs overlapped, not by the app; both had already run in `run-final.log`, where force-quit passed. The travel test now uses a fresh data ID each run: an earlier failure was leftover data from my own previous run.
- `/Volumes/T7/Scratch/applereview-2026-12-16/Edge/project/TasquelTests/ReviewEdgeTimeWordsTests.swift`: finding 2 (`twentyFourHour`). `atTimes` and `decimalComma` pass.
- `/Volumes/T7/Scratch/applereview-2026-12-16/Edge/project/TasquelTests/ReviewEdgeDSTTests.swift`: DST and time zone alerts, which pass.
- Logs and screenshots are in `/Volumes/T7/Scratch/applereview-2026-12-16/Edge/shots` (run1–7, run-final, unit1–3).

### Couldn't check in a simulator (phone checklist)
- Set a 9 PM reminder, change the phone's time zone in Settings: does the alert still come at 9 PM local time, and does the row's time stay the same?
- On a 24-hour-clock phone, type "Dentist friday 14:30": the time stays in the name (finding 2). Does Apple Intelligence's Smart Add read it?
- At the largest accessibility text size on a small phone, type a long task: can you see the line you're typing, and the Smart Add card?
- Paste 100 lines into Add Task: does it feel quick, or does it stall?
- Pull down Control Center while typing a task: are the words added once, and does the keyboard come back cleanly?
- Watch ✨ Smart Add grow as the words are read, at the largest text size: does it nudge the middle button smoothly?
