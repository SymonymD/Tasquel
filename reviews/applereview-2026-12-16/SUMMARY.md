# Tasquel 1.3 (17) review: 2026-12-16

Seven reviewers worked in simulators, all on iOS 26.3:
- Everyday flows on an iPhone 17 Pro
- Code review, with unit tests on an iPhone 17 Pro
- The update from the live 1.2 (16), on an iPhone 17 Pro and at the data level
- Edge cases and small screens on an iPhone SE (3rd gen)
- Accessibility on an iPhone 17
- iPad on an iPad Pro 13" and 11" (M5)
- Settings and themes on an iPhone 17 Pro Max

The build is release-1.3 at 34afcb9, plus today's uncommitted logic test fixes. The Mac was at load averages of 300–640 for most of the run, so the reviewers ran fewer passes than planned.

## Status
- **Findings:**
  - 18 verified: 0 rejection risk, 3 major, 13 minor and 2 polish.
  - Every Major and Minor finding's repro test was re-run once by me, after the reviewers had each run it twice, and failed again for the stated reason. The polish findings were checked from screenshots and code. One finding (#9) is a design decision, not a bug.
  - Nothing was not reproduced, and no finding was a test artifact.
- **Tests at the start:**
  - Unit and persona tests: 1,392 ran. The only failures were the 8 known persona checks and one flaky one.
  - UI tests: 292 ran on iOS 26.3. One failed, a 1-point height test that passed when re-run alone.
- **The update from 1.2:** every card, task, check, goal, pin, repeat and setting is kept, at the data level and on screen. 1.2 also opens 1.3's files without its load-error screen. The one change: a Carry Over task whose date 1.2 had already let run out comes back late (#9).
- **Baseline:** I re-ran the 2026-11-26 review's 58 iPhone UI tests on 1.3: 22 pass and 36 fail. None looks like a bug that came back. The failures stop at steps 1.3 changed on purpose:
  - ✨ Smart Add no longer opens a goal's editor (about 12 tests).
  - A typed date applies at once, with no "Set date" offer (4).
  - The drop-down's Later group is now Skipped (6).
  - What's New says 1.3.
  - "Retro" now matches both the theme and the App Icon.
  - Settings ▸ Reminders was rearranged.

  Others are test artifacts:
  - The simulator ignores a dark-mode switch made from a test (4), a known trap.
  - XCUITest can't see VoiceOver's modal trait, which the drop-down has (`WeekPanel.swift:115`).

  One is unclear: Last Week's 30th carried-over row couldn't be scrolled to, in a sheet restyled since. Worth re-checking after the fixes. The old logic unit tests didn't run (wrong test name) and were left out. Log: `/Volumes/T7/Scratch/applereview-2026-12-16/Baseline/run.log`.
- **No crash or hang** in any run, including on the phone-sized 1 MB stack the Debug simulators now have.

## Findings

### Major
1. **A date typed into Add Task never asks for notification permission, so its reminder never comes.**
   - Device: iPhone 17 Pro, fresh install, real data.
   - Steps: type "Dentist Dec 22" and press Return. The task gets its date, but iOS never asks to allow notifications. Permission stays undecided, and every reminder is dropped.
   - So a new user who only types dates ("Pay rent on the 1st every month", "Cancel Netflix by Friday", "Dentist Thursday") never gets a reminder. A typed time ("Call Mom at 7pm") does ask. In 1.2, tapping Set Date asked; since dates apply at once, nothing asks.
   - Evidence: `evidence/code-typed-date-no-prompt.png`, test `ReviewCodeNotificationPromptUITests.testTypedDateAsksForNotificationPermission`.
   - Cause: `TaskRowCard.swift:5823` (`finishSmartAdd`) and `:6040` (the plain add) ask only for a time.
   - Suggested fix: also ask when the new task has a date and Settings ▸ Reminders' Date Reminders are on (and its own reminders aren't off).
   - Also affects: nothing else; it's the same call the date calendar's Set makes.
2. **The new task bar's blue Done and the lit ✨ Smart Add words are hard to read in the System and Light looks.**
   - Measured contrast: Done 2.6:1, Smart Add 2.1:1, where 4.5:1 is needed. Seasonal is 3.1–4.1:1, Dark's Smart Add 3.8:1. Retro passes.
   - The automated audit flags it in every bar state. Easy to miss outdoors.
   - Evidence: `evidence/access-f-bar-contrast-light.png`, test `ReviewAccessFindingsUITests.testBarTextContrastInLightLook`.
   - Cause: `Theme.accent` is system blue (`Theme.swift:177`); Done uses it at `TaskRowCard.swift:5084`, Smart Add at `:5420`/`:5438`.
   - Suggested fix: on the bar use the deeper blue already kept for small text (`Theme.pastDayDateLight`, #0060DF) and a deeper Seasonal accent, or lighten the lit capsule.
   - Also affects: only the bar, if the change is kept to its text. Changing `Theme.accent` itself would recolor every blue control.
3. **On an iPhone SE at the largest text size, the line being typed in Add Task is hidden under the keyboard bar.**
   - A task that wraps to 4 lines makes the field 248pt tall where about 230pt fit. Its caret line is half under the bar, its first lines have scrolled out of sight, and the Smart Add card can't be seen.
   - Evidence: `evidence/edge-edge-typing-axxxxl.png`, test `ReviewEdgeUITests.testTypedLineAboveBarAtAXXXXL`.
   - Cause: the field grows to 4 lines (`TaskRowCard.swift:4853`, `lineLimit(1...4)`), and `keepPreviewInView` (`:6065–6083`) keeps the field's top in view, not its caret.
   - Suggested fix: allow fewer lines at accessibility sizes, scrolling inside, or keep the field's bottom above the bar when it doesn't fit.
   - Also affects: the add row's scroll on every iPhone (only the too-tall case should change).
   - Shares code with: 11.

### Minor
4. **The "Added …" note says "one-time" for a task that stayed as Carry Over.**
   - On a Wednesday, type "Call Bob monday" and press Return. The task is right: Carry Over, dated Mon Dec 21, kept in this week.
   - But the Smart Add card said "carry over", and the Undo note says "Added Call Bob · one-time". VoiceOver hears the same.
   - This comes from today's fix 4a.
   - Evidence: `evidence/settings-goneby-note.png`, test `ReviewSettingsTests.testAddedNoteMatchesModeForGoneByDay`.
   - Cause: the note is written from the reading (`TaskRowCard.swift:5789`, `describe(parsed)` at `:5833`) before `placingParsedTask` (`ParsedTask.swift:~197`) changes the mode.
   - Suggested fix: write the note from the task as placed.
   - Also affects: the deadline goal of fix 5a, which changes the mode the same way, so its note is wrong too.
   - Shares code with: 5.
5. **Help still says a day gone by sends a new task to next week, and that reminders come at 9 AM the day before.**
   - Since fix 4a the task stays in this week.
   - Q&A "How do I plan next week?" (`HelpSheet.swift:29`) and Dates "A Task's Day" (`:86`) describe the old rule.
   - "Is a date a deadline?" (`:31`) gives a fixed 9 AM the day before, though Settings ▸ Reminders changes both.
   - Evidence: `evidence/settings-goneby-1-help.png`, test `ReviewSettingsTests.testHelpMatchesGoneByDayRule`.
   - Suggested fix: "stays in this week, dated next week's day; pick One-Time to send it to next week", and "before its date, as set in Settings ▸ Reminders".
   - Also affects: nothing else (text only). The Q&A loses its second way to plan next week, unless One-Time is mentioned.
6. **Mark Done on a Sunday-night alert, tapped on Monday, does nothing, but the notification still goes away.**
   - A Carry Over checkbox's 9 PM Sunday alert offers Mark Done. Tapped Monday morning, the task stays unchecked.
   - Evidence: unit test `ReviewCode13MarkDoneTests/markDoneAfterWeekTurns()`.
   - Cause: `ChecklistStore.swift:3431` refuses an alert whose day isn't in the current week. That is right for Repeating tasks, but not for Carry Over, whose same task is now in the new week.
   - Suggested fix: for a Carry Over line, check off its copy in the current week; or don't offer Mark Done on a week's last day.
   - Also affects: snoozes from an old notification (Remind Me) use the same week check.
7. **Last Week lists dates already gone by under "Still to come".**
   - Opened on Wed Dec 23, tasks dated Mon Dec 21 and Tue Dec 22 sit beside one dated Dec 25 under "Still to come: carried along until their dates". The rows show no date, so nothing says they're late.
   - Evidence: `evidence/everyday-tocome_dec23.png`, test `ReviewEverydayFindings.testLastWeekStillToComeExcludesDatesGoneBy`.
   - Cause: `LastWeekSheet.swift:193` compares the date with this week's start, not today.
   - Suggested fix: compare with today, so dates gone by fall into "Unfinished last week".
   - Also affects: only Last Week's Carried Over group.
8. **The last line of a paste stays in the field, and Return then reads it with Smart Add.**
   - Pasting "run 5 miles a week / Packing list / dentist dec 22 3pm" (no line break at the end, as copied from Notes) adds the first two as typed.
   - The third stays in the field with a Smart Add card. Return then adds it read ("dentist", Dec 22, 3 PM), unlike the lines pasted with it. The spec says pasted lines go in as typed; it also speaks of "finished lines".
   - Evidence: `evidence/everyday-paste2_01.png`, test `ReviewEverydayFindings.testPastedLastLineGoesInAsTyped`.
   - Cause: `TypedLines` (`TaskRowCard.swift:3826`) keeps text after the last line break as the field's text.
   - Suggested fix: after a paste of several lines, add the leftover line as typed too, or remember that the field's text was pasted.
   - Also affects: the sub-task and list item fields, which share `TypedLines`.
   - Shares code with: 13.
9. **(A decision) A Carry Over task whose date 1.2 had already let run out comes back after the update, marked late.**
   - In 1.2, "Submit form" dated Fri Dec 11 and not done dropped out of the week of Dec 14 and was listed as left behind in Last Week.
   - Updated to 1.3, it's back in Work as "late, due Friday", in every week until it's checked off. It's the only thing the update adds.
   - This is 1.3's rule ("Dates That Wait for You") applied to old data.
   - Evidence: `evidence/update-before-card-Work.png`, `evidence/update-after-card-Work.png`, `tests/Update/update_check.sh`.
   - Cause: `Models.swift:1421` (`isExpired`: any Carry Over date before today stays) and the update's sync from the week of Dec 7.
   - Options:
     - (a) On the first 1.3 launch, leave dated Carry Over tasks that ran out before the week 1.2 last opened as 1.2 left them.
     - (b) Keep it, and say in What's New that dates which ran out come back.
   - Recommendation: (a), since an updater sees forgotten old tasks reappear, late, all at once.
10. **VoiceOver stops on two blank, unlabeled places just above and below the Add Task field**, in every open card.
    - Evidence: `evidence/access-f-blank-stops.png`, test `ReviewAccessFindingsUITests.testAddTaskFieldHasNoBlankVoiceOverStops`.
    - Cause: the scroll markers at `TaskRowCard.swift:4527` and `:4531` use `.accessibilityHidden(true)`, which the open card's `accessibilityHidden(false)` undoes (the app's own comment at `:173`).
    - Suggested fix: `.hiddenFromVoiceOver()` on both.
    - Also affects: nothing else.
11. **At accessibility text sizes, a new task's options open as a full sheet with no Cancel**, only Add Task.
    - Pulling the sheet down does go back and keeps the words. But Voice Control's "tap Cancel" has nothing to match, and nothing on screen shows the way back.
    - Evidence: `evidence/access-f-ax-options-sheet.png`, test `ReviewAccessFindingsUITests.testOptionsSheetHasCancelAtLargestText`.
    - Cause: `optionsPicker(inPanel: false)` shown as a sheet (`TaskRowCard.swift:5305`).
    - Suggested fix: a Cancel at the sheet's top.
    - Also affects: iPad's add row popover, which uses the same picker; the Cancel should show only in the sheet.
    - Shares code with: 3.
12. **A 24-hour time ("Call mom friday 21:00", "Train 07:15") isn't read as the task's time.** It stays in the name, with no time or alert. "at 21:00" works.
    - Evidence: `evidence/edge-edge-german-callmom.png`, test `ReviewEdgeUITests.testGermanRegionAmountsAndTimes`.
    - Cause: the time pattern (`ParsedTask.swift:1066`) takes a time without am/pm only after "at" or "@".
    - Suggested fix: also take HH:MM with an hour of 13–23 or a leading zero; leave a plain "3:30" as it is.
    - Also affects: every place that reads times (the live reading, Return, ✨, the model's check).
13. **iPad: a Tab typed in Add Task goes into the name** ("Milk⇥Eggs" shows with a wide gap and isn't found by "Milk Eggs"). A rename field treats Tab as Return.
    - Evidence: `evidence/ipad-tab-in-add-field-added.png`, test `ReviewIPadTests.testTabInAddTaskFieldIsNotInTheName`.
    - Cause: `TypedLines` (`TaskRowCard.swift:3826`) splits only on line breaks.
    - Suggested fix: treat Tab as a line end in the add fields.
    - Also affects: the sub-task and list item fields.
    - Shares code with: 8.
14. **iPad: the phone's options panel, opened in a narrow window, stays when the window is widened, stretched across the whole width** (Add Task 786–984pt wide).
    - It still works, and the next time the options open, they come up as the popover.
    - Evidence: `evidence/ipad-resize-panel-2-wide.png`, test `ReviewIPadTests.testResizeWideWithOptionsPanelUp`.
    - Cause: `optionsArePopover` is read only when the options open (`TaskRowCard.swift:5305–5307`).
    - Suggested fix: close the panel (or switch to the popover) when the window turns regular width.
    - Also affects: nothing else.
15. **What's New 1.3 points to "the button beside Add Task".** The type and mode button now sits in the middle of the bar on the keyboard, and ✨ Smart Add isn't mentioned.
    - Evidence: test `ReviewSettingsTests.testWhatsNewDescribesTheBar`.
    - Cause: `WhatsNew.swift:23` (written today).
    - Suggested fix: "…the button in the middle of the bar over the keyboard shows what it will be…".
16. **Searching Help for "search" finds nothing, and no Help entry covers the App Icon picker.**
    - Evidence: `evidence/settings-help-search-search.png`, test `ReviewSettingsTests.testHelpSearchFinds13Features`.
    - Cause: the entry "How do I find a task?" (`HelpSheet.swift:37`) says only "magnifying glass".
    - Suggested fix: add the word "search" there, and a short App Icon entry.

### Polish
17. **Settings ▸ App Icon: the names of icons not picked are at 3.4:1 on white.**
    - Cause: `Color.secondary` at `SettingsSheet.swift:648`.
    - Suggested fix: use `Theme.textSecondary` (6.4:1).
    - Evidence: `evidence/access-s2-appicon.png`.
18. **Help's Smart Add example "Chen 2 pies" reads like a typo** (`HelpSheet.swift:64`).
    - Suggested fix: "Bake 2 pies", which reads as the same plain task.

## Questioned, left as designed
- **The last pasted line staying in the field (#8)** can be read as intended ("finished lines" are added). It's listed as a finding because the line is then treated differently from the rest of the paste.
- **Pulling the large-text options sheet down keeps the words** and adds nothing (#11's way back). Fine, but it's not shown.
- **"tomorrow" typed on a Sunday goes to next week with its pop-up; "monday" stays in this week** (Edge). By design.
- **The weekday stays in the name in "first saturday of the month"** (Edge). By design.

## Not reproduced / test artifacts
- No finding fell here. Each reviewer's own test mistakes are noted in their reports, for example:
  - Everyday's exploratory `testDaysLaterJourney`;
  - Update's `ReviewUpdateAfter13` tests 1–3;
  - Edge's leftover data in one travel run.

## Checked and fine
- **Every brief phrase by Return:** goals, days tasks, lists, dates, a day gone by, bills, "pay $40 to Sam". The type and mode button and the Smart Add card match what was added, and the next add is back to defaults.
- **New task field controls:** options panel picks last one task, double Return adds once, Done and tap-outside add half-typed words, and the Hide Until question after a typed bill leaves the field clean.
- **Swipes and search:** Move, delete with Undo, and search to a later week. VoiceOver custom actions exist for Delete, Skip, Move to… and Uncheck All.
- **Relaunch and lifecycle:** after a relaunch and a force-quit right after adding, everything is kept. Going to the background mid-typing adds the words once.
- **DST and time zones:** across Mar 14 2027 in five zones, alerts land at the clock time (9 PM, a day before, 30 min before). A date and time typed in New York holds in Kiritimati, Pago Pago and Tokyo. Year end works, and "first Saturday of the month" across Dec → Jan.
- **Code:**
  - Debug-only code stays out of Release (`PhoneStack`, `DebugUIState`, `-reviewPromptAlways`).
  - Nothing new goes online.
  - The privacy manifest is complete.
  - The rating request uses Apple's `requestReview` only (5.6.1).
  - New saved fields decode leniently.
  - Pending alerts are capped at 48 of iOS's 64.
  - The new word rules have no runaway patterns: 300 characters read in under a second on a loaded Mac.
- **Update from 1.2:**
  - Saved data: goals with day dots and limits, renames and deletes ahead in Christmas week, pins and card order are all kept.
  - Repeats: next dates match 1.2's through Feb 2027.
  - New features: nothing gains a time, an alert or a skip. Settings ▸ Reminders starts at the day before, 9 AM. What's New's pill shows for updaters.
  - 1.3's new actions on old tasks (a time, Skip, Move, Uncheck All) survive a relaunch, and 1.2 still opens the files after them.
- **Accessibility:**
  - Labels: the bar says what the words will be; Smart Add's state and hints; the options panel's Selected and header traits; the dimmed Reminder says why.
  - At large text: search results wrap readably. At AX-XXXL the Reminder page, the task popup and the panel scroll with Add Task reachable.
  - Reduce Motion: the code fades the panel and Smart Add's growth instead of moving them.
- **iPad:**
  - Layout: the four-column grid with half-width open cards through opening and rotating, and window widths around the 720pt line.
  - Popovers: the add row's popover through rotation and narrowing; the task popup and calendar from a bottom row in landscape with the keyboard up; Custom… reminder.
  - Elsewhere: search and Move in landscape, and Settings' App Icon carousel and Help search.
- **Settings and themes:**
  - Every look (System, Light, Dark, Retro in all six colors, Seasonal in four seasons, each light and dark) on the bar, the options panel and its Reminder and Time pages, Settings and What's New.
  - The version reads 1.3 (17).
  - Dark switched with the panel open redraws, and the look and week start survive a relaunch.
  - Settings ▸ Reminders' rows work.
- **The SE at XXXL (below accessibility sizes):** the options panel and its pages fit with Add Task reachable. 100 tasks, then an add at the top. Pasted emoji, Hebrew and links.

## Try on your phone
1. **Fresh-install check of #1 (only on a spare device or after a backup: deleting the app deletes its data):** type "Dentist Thursday" and press Return. Does iOS ask to allow notifications? If allowed, does a reminder come the day before at 9 AM?
2. **The bar outdoors:** in the System look, in bright light, can you read the blue Done and the lit ✨ Smart Add on the keyboard bar?
3. **Notification buttons:** let a dated task's 3 PM alert and a days task's 9 PM weeknight alert arrive. Do Mark Done and Remind Me in 1 Hour work, from the lock screen with Tasquel closed, and does the change hold after reopening?
4. **Mark Done across the weekend:** on Sunday evening, let a Carry Over task's alert come, and tap Mark Done on Monday morning. Is the task checked off? (#6 says no.)
5. **Smart Add with Apple Intelligence:** type "Save $200 for rent", "Dentist friday 14:30" and "run 5 miles a week". Is each read as you'd expect (a goal; Friday at 14:30; a weekly goal)? Does ✨ grow smoothly as the words are read, and shrink after Return?
6. **Paste from Notes:** paste a few lines copied from Notes into Add Task. Does the last line staying in the field feel like a bug?
7. **VoiceOver:** swipe through an open card. Do you hear silence just above and below Add Task (#10)? Use the rotor's Actions on a task: are Delete, Skip, Move to… and Uncheck All there, and do they work?
8. **Largest text size:** type a long task in Add Task. Can you see the line you're typing and the Smart Add card? Open its options: is it clear how to get back to typing?
9. **A time zone change:** set a 9 PM reminder, change the phone's time zone in Settings. Does the alert still come at 9 PM local time?
10. **The update:** when 1.3 reaches your phone from the App Store, does any old Carry Over task whose date ran out in 1.2 come back late (#9)? And does the first Date Reminder arrive once, at 9 AM the day before?

## Files
- Reports: `reports/<role>.md`.
- Briefs: `briefs/<role>.md`, made by `make_briefs.py`.
- Tests: `tests/<role>/`. The Update reviewer's data-level drivers and `update_check.sh` are in `tests/Update/`.
- Evidence: `evidence/` (screenshots shrunk to 1000 px).
- `plan.md`, `submission-notes.md`.
- The reviewers' full copies, logs and screenshots are in `/Volumes/T7/Scratch/applereview-2026-12-16/<Role>/` until scratch is cleared.

## Regression check (2026-12-16 night to Dec 17, 3 AM)

After all 18 fixes, the code review's 4 follow-ups, the regression reviewer's findings, JB's phone round (one-day goal, empty list with a date, Hide Until as a line in the type and mode menu with no pop-ups) and the Appearance selector:

- **Unit suite:** 1845 passed.
- **Full UI suite (iOS 26.3, 17 Pro):** 277 passed, 8 failed. All 8 traced and passing on rerun:
  - 4 came from tonight's paste rule ("one line with its break of 2+ words is a paste"): UI tests type "Dentist Dec 22⏎" in one change, so it read as pasted. The rule is gone: a single line with its break is read as Return reads it (the regression review's note 3 is left as Return). A paste now needs words after a line break, so "⏎⏎" typed at once is two Returns.
  - 4 were Hide Until tests: the menu's week words ("Week of May 10", not "Week of Mon, May 10"); a menu pick now always counts as an answer (1 Week Before is Every Month's default, so it saved nothing and nothing moved); the line shows what the dates do when nothing is saved (a repeat's default, "1 Week Before", for Every Month); one test looked for the moved note too late.
- **Update from 1.2 (data level):** 0 failures, and 1.2 still reads 1.3's files.
- **Reviewers' tests in a fresh copy:** 26 unit tests and 84 UI tests passed. Fixed from what failed:
  - "Shift 13:00-21:00" was read as a date (Apple's detector, a range from the real now): the date was set and the times left the name. A clock's minutes beside a dash are no longer a written date (`TypedDate.isWrittenOutDate`, `TwentyFourHourRangeTests`).
  - The bar's words in the light look measured 4.1:1 (Done) and 3.6:1 (lit Smart Add) on the gray keyboard bar: `Theme.barTextLight` #004BB3, now 5.8:1 and 5.0:1.
  - Double Return typed at once added nothing: fixed by the paste rule above.
- **Test artifacts and out-of-date tests:** the Hide Until pop-up test (gone by design); the single pasted line (left as Return, above); "Gym 05:30" and "Meeting 13:00" read as times (24-hour times now need a day word, by design); a 100-line paste whose test expects the last line left in the field (fix 8 adds it); the days journey (Last Week opens by itself over the card after the week changes); the type probe (looks for the field by a label it no longer has while wrapping); the pasted-lines test (the simulator's Paste menu didn't paste). The 3 notification prompt tests can't run on a simulator that has already answered the permission prompt.
- **Phone:** final build installed Dec 17 ~3:10 AM (backup `phone-backup-2026-12-17a`, the same data as 16g). Crash check passed Dec 17 5:35 AM.
