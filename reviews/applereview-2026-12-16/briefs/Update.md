# Tasquel 1.3 review: your brief (read all of it first)

You're one of seven reviewers testing **Tasquel 1.3** in the iOS Simulator the way an Apple App Reviewer and a picky first-time user would. The developer wants to find usability problems and rejection risks *before* App Review and real users do.

**Your role: Update from the live version.** 

Real users don't start fresh: they update, with months of data saved. App Review only does fresh installs, so a broken update reaches users. Your job is to update from the live version to the new one and check that nothing is lost or changed.

Your copies:
- **Live version** (`release-1.2 (8fd396f, 1.2 build 16)`), in `/Volumes/T7/Scratch/applereview-2026-12-16/Update/old-project`, built with `-derivedDataPath /Volumes/T7/Scratch/applereview-2026-12-16/Update/old-derived`.
- **New version**, in `/Volumes/T7/Scratch/applereview-2026-12-16/Update/project`.

Both have the same bundle ID. Installing the new build over the old one keeps the app's data, just like an App Store update. `xcodebuild test` installs over the existing app too; it doesn't erase data.

**Start at the data level; it's fast and doesn't depend on the simulator.** If the app keeps its data in plain Swift model and store code (no UIKit in those files), compile those files from each copy for macOS with a small driver that makes the same calls the UI makes. The live version's code creates and saves the data; the new version's code loads it. If the app's behavior depends on time (rollovers, expirations, streaks, reminders), moving the store's clock forward shows what changes as time passes. On the first run this caught everything the update could break, deterministically, while the simulator was too loaded to launch. Then do the real install below when the simulator allows.

1. **Use the live version like a long-time user,** through a UI test in the old copy's UI test folder. Create every kind of item, with every option, mode and setting the app has, including anything that changed in this release (see "what changed"). Leave some things half-done: completed items, edited items, deleted items with Undo gone.
   - Launch **without** the throwaway-data or demo-data flags, so the data is saved where a real user's is. Your simulator is new, so nothing real is at risk.
   - Demo-data flags often don't save to disk, so create the data through the UI.
2. **Record the "before":** take a screenshot of every screen. Copy the saved data with `cp -R "$(xcrun simctl get_app_container <UDID> <bundle id> data)" /Volumes/T7/Scratch/applereview-2026-12-16/Update/shots/data-before`.
3. **Update:** build the new copy and install it over the old one (`xcrun simctl install <UDID> <path to new .app>`, or run a new-copy UI test). Don't delete the app first.
4. **Check the "after":**
   - Every item, option and setting is still there and still means the same thing.
   - Nothing is duplicated, moved to another day, reset to a default or lost.
   - Copy the data again (`data-after`) and compare the two. New fields are fine; changed or missing old values are findings.
   - Relaunch twice, then edit something and relaunch again: the first save in the new version rewrites the old file.
5. **Check new features on old data:** the new or changed features should work on items made by the live version, not only on new ones.

If the app also syncs (iCloud, CloudKit, an account), this covers local data only; say so in your report.

Leave a script, `/Volumes/T7/Scratch/applereview-2026-12-16/Update/shots/update_check.sh`, that repeats steps 1–4 from scratch: build the live version, seed the data, update, run the checks. It's re-run after the fixes, because a fix can change how data is saved.

In this app: the live version is 1.2 (16), branch `release-1.2`. Saved data is `Documents/checklist.json` and `Documents/settings.json` in the app's data container, plus UserDefaults. A fresh simulator shows onboarding on the first launch without `-isolatedData`; go through it (`launchFresh` in the old copy's `TasquelUITests/GoalUITests.swift`). **Don't add links in real-data launches** (page-name lookups go online). In 1.2, create: every type and mode, sub-tasks, lists with checked items (repeating), Week and Day goals with progress and limits, days, dates this week, next week and months away, a date gone by (ran out), repeats (every 2 weeks, every month on the 31st, every year, an unpaid bill going late), Hide Until where 1.2 has it, pins, duplicates, a Just this week card, edits in next week, a deleted card, Retro or Seasonal, Sunday start in one run. Then in 1.3: everything kept and meaning the same; no task gains a time, an alert, a skip or "late"; repeats' next dates where 1.2 would put them; Last Week; What's New 1.3 for the updater; Settings ▸ Reminders' defaults (the day before, 9 AM). Then use 1.3's new things on old data (a time and reminder, Skip, Move, Uncheck All, a day gone by) and relaunch. Also check the other way: 1.3's data opened by 1.2 (a user restoring an older backup): does 1.2 load it, or show its load-error screen? (Say which; reading unknown repeats as none is expected.)

**Look hardest at what changed since the last release:**
The full diff since the live version (1.2, build 16, branch `release-1.2`) is `/Volumes/T7/Scratch/applereview-2026-12-16/changes-since-1.2.diff` (your copy has no git history; 73 app files, about +15,700 / −2,450 lines). The user-facing list is `Tasquel/WhatsNew.swift` in your copy, and every rule is in CLAUDE.md. In a user's words:
1. **The new task field** (redesigned this week, the newest and least-tested part): tap Add Task at the top of an open card. A bar sits on the keyboard: in its middle the type and mode button (it shows what the typed words will become: "run 5 miles a week" a goal, "study every weeknight at 9pm" a days task, "Dog list" a list), ✨ Smart Add to its right (it lights and grows to words when the words read as something), Done at its right. Tapping the type and mode button opens an options panel in the keyboard's place (type, mode, Reminder · Weekly · Time, day and date, its own Add Task). Return adds the words as read (the rules' Smart Add), unless Checkbox was picked: then exactly as typed. Pasted lines always go in as typed. A pick lasts for one task. A Smart Add card under the field says what the words read as ("Dentist · one-time · on Thu").
2. **Reminders at a time:** a task's options have Reminder · Weekly · Time: a time of day and an alert (at the time, minutes, a day or a week before, or Custom… a date and time of its own); notifications have Mark Done, Remind Me in 1 Hour, Remind Me Tomorrow. A Reminder switch turns a task's reminders off. Settings ▸ Reminders sets when Date Reminders before a date come (days before, time). **Goals take no time** (only a days task, a goal ticked by day, keeps its time).
3. **Search:** the magnifying glass at the top right, or in the week's drop-down: tasks and list items in any week; a tap goes to the task.
4. **Move to another card:** swipe a task right ▸ Move.
5. **Uncheck All:** swipe a list right ▸ Uncheck All.
6. **Skip:** swipe a Repeating task (or one whose date repeats) left ▸ Skip, with a countdown; the drop-down's new Skipped group has Bring Back. (The drop-down's groups: Dates, Goals, One-Time, Carry Over, Skipped.)
7. **Dates and repeats:** Carry Over dates stay late until done, or until a repeat's next one; Every Week, every N days/weeks/months, the 2nd and 4th Monday, the first Saturday of the month; Hide Until (Week Of, a week or a month before, Don't Hide), and a "Hide until the week of …?" question on Set; Last Week lists missed dates. A day picked for a task is a date. A day typed or picked that has gone by this week stays in this week, dated next week's day (One-Time picked: it leaves for next week with a countdown pop-up).
8. **Cancel links:** "Cancel Netflix by Friday" gets a button to the service's cancel page (47 services).
9. **App Icon** picker in Settings (Match Theme, Tasquel, Light, Retro, Notepad, Goal); Review Last Week in the drop-down; Help with pictures and search; holiday looks end the day after the holiday; a rating request (rare; never with throwaway data unless `-reviewPromptAlways`).
10. **Today's logic test fixes** (uncommitted): pay/send/buy an amount is a plain task; "Save … for rent" is a goal, not a bill; a deadline goal stays in this week; a days task's daily alert returns after a one-off Custom… alert.

Saved data changed: new task fields `timeOfDay`, `alertMinutesBefore`, `alertAt`, `remindersOff`, `dateIsDay`, `dayBeforeDate`, `checkNumber`, `dateRepeatWeek`, `dateRepeatShows`, `asksHideUntil`, `givesWayIn`, `skipsDates`; week fields `ownNames`, `skippedTasks`, `missedDates`, `skippedDates`; settings `expiryReminderDaysBefore`, `expiryReminderTime`; new `DateRepeat` kinds (`monthlyWeekday`, `everyDays`, `everyMonths`) that 1.2 reads as none. Data saved by 1.2 has none of them.


**The main thing to look for:** how one action affects *other* elements. After every action, look beyond the thing you touched:
- other items, lists and sections: their state, order, counts and content;
- bars, headers and titles;
- open sheets, popovers and menus;
- the keyboard and which field has focus;
- banners and Undo messages;
- the scroll position;
- other screens, tabs and dates;
- Settings;
- whether everything survives a relaunch.

Things left behind, things that move or vanish, stale state, and controls that stop working are exactly what we want.

## The app
Tasquel is a weekly checklist for iPhone and iPad (iOS 26). Each week holds categories, shown as cards in a grid (two columns on iPhone, four on iPad); a card opens to show its tasks (on iPad half the width). Tasks have a type (checkbox, goal with a target, or list with items) and a mode (Carry Over: moves to next week until done; Repeating: every week; One-Time: never carries), and optionally a day, a date, a time and a reminder. Weeks page by swiping sideways or with the week selector in the bottom bar; past weeks are view only; future weeks are previews until edited and follow the week before. The day strip under the week's title opens the week's drop-down. There's Smart Add (Apple Intelligence reads a typed task; rules correct it; the rules alone without it), calendar events, themes (System, Light, Dark, Retro with colors, Seasonal), Settings, Help, What's New, a welcome tour. iPhone is portrait only; iPad turns every way. Everything is stored on the device.

**Today is Wednesday, 2026-12-16.** Weeks start on Monday by default, so this is the week of Dec 14: Monday and Tuesday have gone by. December's holiday mark shows in real-data launches; Christmas week is Dec 21–27 (`-demoToday 2026-12-23` with throwaway data, or `-demoRaccoon`, shows its raccoon). `-demoToday yyyy-MM-dd` moves the app's clock with any throwaway data, so a test can come back days or weeks later (`-isolatedDataID` keeps the data between launches). **Pin every test's date with `-demoToday`** so it still passes when re-run on another day.

The spec is in `/Volumes/T7/Scratch/applereview-2026-12-16/Update/project/CLAUDE.md` (the full spec: read "Key behaviors", "UI Patterns" and the **New task field** section, plus everything about your area; it's long and dense), `/Volumes/T7/Scratch/applereview-2026-12-16/Update/project/Tasquel/HelpSheet.swift` (the in-app Help, which is what users are told) and `/Volumes/T7/Scratch/applereview-2026-12-16/Update/project/Tasquel/WhatsNew.swift` (what updaters are told is new). The 1.3 plan is `/Volumes/T7/Scratch/applereview-2026-12-16/Update/project/docs/plans/2026-11-29-release-1.3.md`.. **Read it first:**
- **A bug** is anything that contradicts the spec.
- **A usability issue** is anything the spec describes that is confusing or awkward in practice.

## Rules
- Work **only** in your own project copy, derived-data folder, shots folder and simulator(s):
  - copy: `/Volumes/T7/Scratch/applereview-2026-12-16/Update/project`
  - derived data: `/Volumes/T7/Scratch/applereview-2026-12-16/Update/derived`
  - shots: `/Volumes/T7/Scratch/applereview-2026-12-16/Update/shots`
  - simulator(s): `7F9CF7B2-10AE-42D0-BD8A-025E709413FB` (iPhone 17 Pro)
- Never build, edit or test anything in `/Volumes/T7/Design/JB Portfolio/SYMONYM/Tasquel/Tasquel`; that's the real project. Never touch another reviewer's simulator.
- **Never tap these.** They reach the real world and can't be taken back:
  - **Settings ▸ Feature Ideas ▸ Send Anonymously** (in Retro: "> Send"). It posts to the live survey server (`https://jbfentner.com/tasquel/survey`). Ticking boxes and typing a comment are fine; never send.
  - **A task's or item's link button** ("Open link …", the purple ring after a name) and a **cancel link** button: they open real websites. Holding a link button for its menu (Copy, Edit, Remove Link) is fine.
  - **Settings ▸ Rate Tasquel and Share Tasquel** (they open the App Store or a share sheet to real accounts).
  - **Adding links without throwaway data:** launched without `-isolatedData`, `-isolatedDataID` or `-demoData`, a task named for its link's site asks that site for its page name over the network. Add links only with throwaway data (`-fakeLinkNames`), or not at all.
  - Support and Privacy open live website pages: reading is fine, never submit anything.
  - No StoreKit or mail. EventKit only reads (prefer `-fakeCalendar`). Notification prompts are fine to answer in your own simulator.
  Opening their screens to check layout is fine.
- **Don't fix the app.** Find, reproduce and explain. You may read any source in your copy to name the likely cause.
- **Time:** aim to finish in about an hour. If you're running long, stop testing and report what you have.
- **The Mac is shared** with other reviewers. If a test run hangs before the app starts, check `uptime`: with a load average in the hundreds, wait a few minutes rather than retrying at once.
- **Never open the Mac's Simulator app** (no `open -a Simulator`). Your tests don't need its windows, its windows interrupt the developer, and quitting it shuts down every simulator on the Mac, other reviewers' too. Take screenshots and recordings with `xcrun simctl io <UDID> screenshot` / `recordVideo`.
- **One test run per simulator at a time.** Starting a second `xcodebuild test` on a simulator that's already running one kills the app under test there.
- **Simulator limits:** Apple Intelligence isn't in the simulator: Smart Add there is the rules alone (`-smartAddRules` makes ✨ use them with a 2 s pause); real model wording is a phone check. NaturalLanguage's word model is missing on the iOS 26.3 simulator, so the goal rule's verb test falls back to "an amount of effort alone" there (CLAUDE.md, ActionWords). Haptics can't be felt. Your simulators run iOS 26.3; the user's phone runs iOS 27.2 (the 27.2 simulator stalls on its keyboard in UI tests, which is why you're on 26.3). Notifications: `-demoToday` moves only the app's clock, so an alert can't be made to fire; check what would be scheduled through the app's state in a unit test (`store.timeAlerts`, `expiryReminders`), and the rows' bells and times on screen. Animations (the bar's ✨ growing, the options panel sliding up, the swipe's trash, the drop-down's reveal) can't be seen by XCUITest: record the simulator and look at frames if needed. A Debug simulator has a phone's 1 MB main-thread stack (`PhoneStack`): a crash in `swift_getTypeByMangledName` or "stack guard region" is a real phone crash, report it as Rejection risk.
- **Throwaway data turns some things off on purpose:** with `-isolatedData`, `-isolatedDataID` or `-demoData` there's no "Today" pulse, no opening card wiggle, no turkey or raccoon (unless `-demoRaccoon`), no Last Week opening by itself (unless `-demoRollUp`), no page-name lookups, no notification permission prompt, no rating request. To check those, launch without those flags (your simulator is fresh, so nothing real is at risk; but see the never-tap list) and reset with `xcrun simctl uninstall <UDID> com.symonym.Tasquel`.

## Driving the app
Add your own XCUITest file(s) to `TasquelUITests` in your copy. Name them `ReviewUpdate*.swift` so they're easy to collect. Build and run:

```
cd /Volumes/T7/Scratch/applereview-2026-12-16/Update/project
xcodebuild -project Tasquel.xcodeproj -scheme Tasquel -destination 'id=<your simulator UDID>' \
  -derivedDataPath /Volumes/T7/Scratch/applereview-2026-12-16/Update/derived -parallel-testing-enabled NO \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 240 \
  -only-testing:TasquelUITests/<YourClass>/<testName> test > /Volumes/T7/Scratch/applereview-2026-12-16/Update/shots/run.log 2>&1
grep -E "error:|Test Case|REVIEW" /Volumes/T7/Scratch/applereview-2026-12-16/Update/shots/run.log
```

Give the Bash tool a long timeout (up to 600000 ms). Your copy was built before you started, so builds are incremental. Write to a log file as above: piping xcodebuild through grep hides all progress until it ends.

Your tests are kept and re-run after the fixes, to check that a fix didn't break something elsewhere. So write them to be re-run:
- give each finding its own test, named after it (`testUndoBannerStaysAfterRename`);
- **assert what should happen**, so the test fails while the bug is there and passes once it's fixed;
- keep the tests behind "Checked and fine" too, asserting what you saw work;
- make each test start from a clean launch and not depend on another test having run first.
- **pin the date** with the app's clock hook, if Launch arguments lists one, in every test that looks at days, dates or weeks; a test that reads the real today fails when it's re-run on another day.

### Launch arguments
Debug builds only:
- `-isolatedData`: throwaway storage, fresh on every launch, onboarding first. `launchFresh` (in `TasquelUITests/GoalUITests.swift`) taps through onboarding.
- `-isolatedDataID <name>`: the same throwaway storage across launches. **Use it for relaunch checks.** Open cards aren't remembered across launches (by design).
- `-demoData`: throwaway storage, no onboarding, the current week filled with sample tasks. `-demoAppearance <system|light|dark|retro|seasonal>`, `-demoFirstCard <name>`, `-demoDaysAndPins`, `-demoGoalsAndLinks`, `-demoOpenCards`, `-demoLastWeek`, `-demoCalendarDates`.
- `-demoToday yyyy-MM-dd`: that day is today by the app's clock, with any throwaway data.
- `-demoRollUp`: Last Week opens by itself on the first open in a new week even with throwaway data.
- `-fakeCalendar`: sample calendar events. `-fakeLinkNames`: page names made up, no network.
- `-smartAddRules`, `-smartAddDelay <s>`: ✨ Smart Add with the rules only.
- `-uiState rest|focused|typing:<words>|optionsOpen:<words>|optionsReminder:<words>|optionsTime:<words>|editingTask|taskOptions|taskReminder|barLight:<words>`: opens with the new task field in that state (see `Tasquel/DebugUIState.swift`). `-slowMotion <n>` slows the bar's and panel's moves.
- `-demoWhatsNew`: the header's What's New pill as if just updated. `-demoRaccoon`, `-demoHoliday <…>`, `-demoSeason <…>`. `-reviewPromptAlways`: the rating request with throwaway data.

Useful in the UI tests: `app.addTaskField` (`TasquelUITests/AddTaskField.swift`) opens a card's Add Task field. Closed cards are buttons labeled "Open <Card>, …". A task's options button is "Task options: <Type>, <Mode>". Checkboxes are "Complete <title>" / "Mark <title> incomplete". The day strip is the button "Week days". Read `TasquelUITests/NewTaskFieldUITests.swift`, `SmartAddUITests.swift`, `TimeAlertUITests.swift`, `Release13UITests.swift` and `WeekPanelUITests.swift` for patterns before writing your own (292 UI tests all passed on iOS 26.3 today). Controls near the bottom of a card can sit under the floating bottom bar: scroll first.

Also available in any app (pass through `app.launchArguments`):
- **Text size:** `-UIPreferredContentSizeCategoryName`, `UICTContentSizeCategoryAccessibilityXXXL` (also `…AccessibilityL`, `…XL`, `…XXL`, `UICTContentSizeCategoryXXXL`).
- **Another language:** `-AppleLanguages`, `(de)`, `-AppleLocale`, `de_DE`. Try `(ar)` for right-to-left.

`/Users/johnfentner/.claude/skills/applereview/references/simulator-tips.md` has everything else: dark mode, screenshots, recordings, rotation, relaunch, the accessibility audit, and the simulator traps that look like app bugs but aren't. **Read it before your first run.**

### Already known (don't report these)
- **The version is 1.3 (17).** Everything since 1.2 is on `release-1.3`; this week's new task field and today's logic test fixes are uncommitted in the real project (your copy has them).
- **By design** (the developer's decisions; report only if it's broken, not because it's surprising): goals have no time or reminder (days tasks keep theirs); a pick in the type and mode button lasts one task; Return adds the rules' reading, Checkbox picked adds as typed; pasted lines go in as typed; a day gone by stays in this week, dated next week's day, unless One-Time is picked; "tomorrow" on a Sunday goes into next week; paying, sending or buying an amount is a plain task with the amount in its name ("Buy 3 lemons"), while doing an amount of effort is a goal ("Read 90 pages"); a deadline goal stays in this week until its date; a repeating list keeps its checks; card order never changes week to week; deleting a task doesn't ask (Undo); no full-swipe delete; the add row's options are a panel in the keyboard's place on iPhone, a popover on iPad; Every Week dates on a Repeating task follow its day.
- **Known and open:** 8 old persona logic checks (data-layer edge cases, not screen); on an iPhone SE at accessibility text sizes about 10 older large-text UI tests fail (layouts tight at the largest sizes); the SE's week arrows are under 44pt at the largest sizes; Saved Categories' name field cuts long names at the largest size; the type and mode popup for a task needed a ladder of layouts to stay under the phone's stack (keep an eye on new nesting).
- **Planned later (don't report as missing):** a widget, sharing, streaks, a Today view, daily reminders for goals, Spanish.

### Before reporting anything
- **Reproduce it at least twice.**
- **Separate app bugs from problems in your own test code.** Timing, typing too fast, a wrong label and off-screen elements are test problems. If something is merely off-screen, scroll first.
- **Look at your screenshots.** Many problems are visual and pass every assertion.
- **A hang is serious.** If a query fails with "main thread busy" or "Timed out while evaluating UI query", the app hung. Record exactly what led to it.

## Your report
Return it as your final message. Don't write it to a file (the harness doesn't allow it); it's saved for you.

1. **Findings, most severe first.** Give each one:
   - a title
   - a severity:
     - **Rejection risk:** a crash, hang, data loss, broken feature, misleading UI, a privacy or guideline problem, or an accessibility blocker.
     - **Major:** a user is likely to get confused or stuck, or an action visibly breaks another element.
     - **Minor:** noticeable, but the user can recover.
     - **Polish:** a visual nit.
   - device and settings
   - exact steps
   - expected vs actual
   - evidence: screenshot paths in `/Volumes/T7/Scratch/applereview-2026-12-16/Update/shots`, the test name and its output
   - likely cause, as file:line in your copy
   - a suggested fix
2. **Checked and fine:** one line each, so we know what's covered.
3. **Your test files:** their paths, which test reproduces which finding, and which tests cover the "Checked and fine" areas.
4. **Couldn't check in a simulator:** things in your area that only a real device shows, such as haptics, Apple Intelligence, the camera, how a gesture or animation feels under a finger, real-world speed, notifications arriving. One line each, written as something to try ("drag an item to the bottom of a long list: does the scrolling feel too fast?"). These become the user's phone checklist.

Keep the report under about 1,200 words and put the detail in the evidence files. Quality over quantity: three real, well-evidenced findings beat fifteen guesses.
