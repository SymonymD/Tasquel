# Tasquel 1.2 review: your brief (read all of it first)

You're one of seven reviewers testing **Tasquel 1.2** in the iOS Simulator the way an Apple App Reviewer and a picky first-time user would. The developer wants to find usability problems and rejection risks *before* App Review and real users do.

**Your role: Update from the live version.** 

Real users don't start fresh: they update, with months of data saved. App Review only does fresh installs, so a broken update reaches users. Your job is to update from the live version to the new one and check that nothing is lost or changed.

Your copies:
- **Live version** (`62bd333 (1.1.1)`), in `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Update/old-project`, built with `-derivedDataPath /private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Update/old-derived`.
- **New version**, in `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Update/project`.

Both have the same bundle ID. Installing the new build over the old one keeps the app's data, just like an App Store update. `xcodebuild test` installs over the existing app too; it doesn't erase data.

**Start at the data level; it's fast and doesn't depend on the simulator.** If the app keeps its data in plain Swift model and store code (no UIKit in those files), compile those files from each copy for macOS with a small driver that makes the same calls the UI makes. The live version's code creates and saves the data; the new version's code loads it. If the app's behavior depends on time (rollovers, expirations, streaks, reminders), moving the store's clock forward shows what changes as time passes. On the first run this caught everything the update could break, deterministically, while the simulator was too loaded to launch. Then do the real install below when the simulator allows.

1. **Use the live version like a long-time user,** through a UI test in the old copy's UI test folder. Create every kind of item, with every option, mode and setting the app has, including anything that changed in this release (see "what changed"). Leave some things half-done: completed items, edited items, deleted items with Undo gone.
   - Launch **without** the throwaway-data or demo-data flags, so the data is saved where a real user's is. Your simulator is new, so nothing real is at risk.
   - Demo-data flags often don't save to disk, so create the data through the UI.
2. **Record the "before":** take a screenshot of every screen. Copy the saved data with `cp -R "$(xcrun simctl get_app_container <UDID> <bundle id> data)" /private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Update/shots/data-before`.
3. **Update:** build the new copy and install it over the old one (`xcrun simctl install <UDID> <path to new .app>`, or run a new-copy UI test). Don't delete the app first.
4. **Check the "after":**
   - Every item, option and setting is still there and still means the same thing.
   - Nothing is duplicated, moved to another day, reset to a default or lost.
   - Copy the data again (`data-after`) and compare the two. New fields are fine; changed or missing old values are findings.
   - Relaunch twice, then edit something and relaunch again: the first save in the new version rewrites the old file.
5. **Check new features on old data:** the new or changed features should work on items made by the live version, not only on new ones.

If the app also syncs (iCloud, CloudKit, an account), this covers local data only; say so in your report.

Leave a script, `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Update/shots/update_check.sh`, that repeats steps 1–4 from scratch: build the live version, seed the data, update, run the checks. It's re-run after the fixes, because a fix can change how data is saved.

In this app: the live version is 1.1.1 (14), commit 62bd333 (branch `release-1.1.1`). Saved data is `Documents/checklist.json` (all weeks and tasks) and `Documents/settings.json` in the app's data container, plus UserDefaults (`Library/Preferences/com.symonym.Tasquel.plist`). A fresh simulator shows onboarding on the first launch without `-isolatedData`; go through it (the old copy's `TasquelUITests/GoalUITests.swift` has `launchFresh`). **Don't add links in the real-data launches of the new version** (it would look up page names online). In 1.1.1, create: every type and mode, sub-tasks, a folded list, a list with checked items (repeating), goals with progress (Week goals; 1.1.1 has no Day goals, but has a goal's Days 5 | 7 and a Step), days and dates on tasks (this week, next week, months away), a date in the past (ran out), pins (two cards, two tasks), duplicates, a Just this week card, a reordered card, edits in next week (a renamed copy, a deleted repeating task), a deleted card, Retro or Seasonal, Sunday week start in one run and Monday in another. Then check in 1.2: everything is kept and means the same; goals made in 1.1.1 are Week goals with the same target, step and progress (a 1.1.1 goal with Days 5 is still a Week goal: Days is ignored for Week goals); no task gains a repeat, a link, a limit or "late"; the repeating list keeps its checks next week; **Last Week** opens by itself on the first 1.2 launch only if there's a week before with something to say (`lastRollUpWeek` is new, so the first launch counts as a new week); **What's New** appears for the updater; reminders keep their dates. Also give old tasks a repeat, a switch to a Day goal and a swipe-delete, and relaunch (add links to old data only at the data level or in a throwaway-data launch). The project's `TasquelTests/DateRepeatScenarioTests.swift` already has a 1.1.1-file check (`relaunchAsUpdatedFrom111`): read it, and go beyond it.

**Look hardest at what changed since the last release:**
The full diff since the live version (1.1.1) is `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/changes-since-1.1.1.diff` (your copy has no git history; 32 app files, about +8,400 / −1,200 lines). The user-facing list is `Tasquel/WhatsNew.swift` in your copy. In a user's words:
1. **Links in tasks:** paste a link into Add Task or a list's Add Item; a purple ring button after the name opens it (its kind's icon: song, video, place…). With no words, the task is named for its site, then for the page's own name (looked up online, **never with throwaway data**; `-fakeLinkNames` makes one up after 3 s). Several links at once make a list of them. Holding the link button: Copy Link, Edit Link, Remove Link. A rename shows the link's address on a line under the name.
2. **Goals by the week or the day:** the goal editor's Per: Week | Day. A Day goal shows the week as seven dots with today's amount under them ("Today: 5 of 8 glasses"); tap an earlier day's dot to log for it. Days: Every Day, N days, Weekdays, Weekends, Pick Days (planned days; a day off the plan still counts). Aim: Reach | Stay Under (a limit: "150 left", "30m over", orange once over, never checked off). A small + beside the step (or a tap on the count) types an exact amount. A goal Smart Add makes opens its settings with what it read. Closed cards say a Day goal's today ("1/2 today", "30m over today", "off today").
3. **The week's drop-down:** the day strip under the week's title is one button; it drops a panel with one group at a time: Dates, Goals, One-Time, Carry Over, Later (dated after the week). Check tasks off there (they stay listed, checked, until it closes); tap one to go to it in its card. Swipe sideways in it to page weeks. A tap outside closes it.
4. **Last Week:** a sheet that opens by itself on the first open in a new week (only with real data, or `-demoRollUp`), and from the drop-down's Last Week line any time in the current week. Groups: Done, Goals, Carried Over (Go, Drop), Left Behind (Bring, which brings a ran-out task without its date). After a break it covers every week since the app was last opened ("Since the Week of …").
5. **Repeats:** a day's Repeat menu (Every Week, Every 2 Weeks, Off), and a date's Repeat (Never, Every Month, Every Year) in its calendar. The next one comes by itself, unchecked; later weeks show it ahead, faded and read-only. An Every Month date gone by unchecked (an unpaid bill) carries over, "Dec 15 · late", until checked off.
6. **New tasks carry over** until done unless another mode is picked (One-Time in a Just this week card). A dated task stays in its card past its date, "ran out", until the week ends; then Last Week lists it.
7. **Swipe to delete:** swipe a task's line or a list item left: a red trash grows in from its right end (at most a fifth of the width). It never deletes by itself; tap it (Undo follows). A swipe right on a line, or left with the trash showing, changes the week.
8. **Smart Add:** "next Thursday", "in two weeks", "by Friday", "every other Tuesday", "3 hrs", "150 g", "no more than 4 hours", bills ("pay electric bill dec 29th" offers it every month). **Return runs Smart Add when a line holds a day or a date**; otherwise Return adds the words as typed. A written date is offered on the task's line ("Due Sat, Dec 26? Set Date ✕") until set or dismissed.
9. **Faster weeks:** the week you land on takes taps sooner after a swipe.
10. **And more:** Settings ▸ Categories ▸ Sort Checked Items (checked items glide to the end of a list after a second; default on); any number of pinned cards; bigger day pills; What's New for 1.2; a Christmas raccoon that runs out from behind the mark in Christmas week (`-demoRaccoon`, `-demoRaccoonRun back|title|dash`).
11. **This morning's fixes** (from a switcher study, b94be8b): Last Week after a break; a late bill's options, calendar and VoiceOver ("Late since Tue, Dec 15 · carries over until it's done"); a ran-out task in a past week comes back without its date from its mode button; "Dentist Thursday 3 PM" is "Dentist 3 PM"; "every day at 7 AM" is once a day; closed cards' "over" and "off today"; a repeating list comes back with its checks in every week, a week saved ahead too.

Saved data changed: new task fields `link`, `keepsDuplicate`, `dateRepeat`, `dateRepeatDay`, `isPastDue`, `offeredDate`, `goalPeriod`, `goalDayProgress`, `goalWeekdays`, `goalOpenWeekdays`, `goalLimit`, `checksChangedHere`; an item's `link` and `keepsDuplicate`; settings.json `lastRollUpWeek`, `rollUpSince`, `sortsCheckedItems`. Data saved by 1.1.1 has none of them.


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
Tasquel is a weekly checklist for iPhone and iPad (iOS 26). Each week holds categories, shown as cards in a grid (two columns on iPhone, three or four on iPad); a card opens to full width to show its tasks. Tasks have a type (checkbox with sub-tasks, goal with a target and −/+ steps, or list with items) and a mode (Carry Over: moves to next week until done; Repeating: every week; One-Time: never carries), and optionally a day and a date. Weeks page by swiping sideways or with the arrows of the week selector in the bottom bar; past weeks are view only (a task's mode button there can bring it into this week); future weeks are previews until edited and follow the week before. There's Smart Add (Apple Intelligence reads a typed task; rules correct it), calendar events for the week, themes (System, Light, Dark, Retro with colors, Seasonal), Settings, Help, What's New, a welcome tour and onboarding. iPhone is portrait only; iPad turns every way. Everything is stored on the device.

**Today is Thursday, 2026-11-26: Thanksgiving Day in the US.** Weeks start on Monday by default (Settings ▸ Week), so this is the week of Nov 23: Monday–Wednesday have gone by, Friday–Sunday are ahead. A new task given a day already gone by goes into next week (by design). It's Thanksgiving week, so a launch with real data (no throwaway flags) shows the feathered mark and a turkey that runs out once per opening. Christmas week is Dec 21–27; `-demoToday 2026-12-23` (with throwaway data) or `-demoRaccoon` shows its raccoon. `-demoToday yyyy-MM-dd` moves the app's clock with any throwaway data, so a test can come back weeks later (`-isolatedDataID` keeps the data between launches).

The spec is in `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Update/project/CLAUDE.md` (the full spec: read "Key behaviors" and "UI Patterns" plus everything about your area; it's long and dense), `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Update/project/Tasquel/HelpSheet.swift` (the in-app Help, which is what users are told) and `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Update/project/Tasquel/WhatsNew.swift` (what updaters are told is new). The 1.2 plan is `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Update/project/docs/plans/2026-11-17-release-1.2.md`.. **Read it first:**
- **A bug** is anything that contradicts the spec.
- **A usability issue** is anything the spec describes that is confusing or awkward in practice.

## Rules
- Work **only** in your own project copy, derived-data folder, shots folder and simulator(s):
  - copy: `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Update/project`
  - derived data: `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Update/derived`
  - shots: `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Update/shots`
  - simulator(s): `928AE850-6ABC-4B7A-B9A3-7BC27AFF2B59` (iPhone 17 Pro)
- Never build, edit or test anything in `/Volumes/T7/Design/JB Portfolio/SYMONYM/Tasquel/Tasquel`; that's the real project. Never touch another reviewer's simulator.
- **Never tap these.** They reach the real world and can't be taken back:
  - **Settings ▸ Feature Ideas ▸ Send Anonymously** (in Retro: "> Send"). It posts to the live survey server (`https://jbfentner.com/tasquel/survey`). Ticking boxes and typing a comment are fine; never send.
  - **A task's or item's link button** ("Open link …", the purple ring after a name): it opens a real website or app. Holding it for its menu, Copy Link, Edit Link and Remove Link are fine.
  - **Adding links without throwaway data:** launched without `-isolatedData`, `-isolatedDataID` or `-demoData`, a task named for its link's site asks that site for its page name over the network. Add links only with throwaway data (it never goes online; `-fakeLinkNames` makes names up), or not at all in a real-data launch.
  - On the live website pages that Settings ▸ Support and Privacy open in Safari: reading is fine, but never submit anything there.
  - There's no StoreKit, mail or sharing. EventKit only reads (prefer `-fakeCalendar`). Notification permission prompts are fine to answer in your own simulator.
  Opening their screens to check layout is fine.
- **Don't fix the app.** Find, reproduce and explain. You may read any source in your copy to name the likely cause.
- **Time:** aim to finish in about an hour. If you're running long, stop testing and report what you have.
- **The Mac is shared** with other reviewers. If a test run hangs before the app starts, check `uptime`: with a load average in the hundreds, wait a few minutes rather than retrying at once.
- **Never open the Mac's Simulator app** (no `open -a Simulator`). Your tests don't need its windows, its windows interrupt the developer, and quitting it shuts down every simulator on the Mac, other reviewers' too. Take screenshots and recordings with `xcrun simctl io <UDID> screenshot` / `recordVideo`.
- **One test run per simulator at a time.** Starting a second `xcodebuild test` on a simulator that's already running one kills the app under test there.
- **Simulator limits:** Apple Intelligence isn't in the simulator: test Smart Add with `-smartAddRules` (the rules the app applies after the model; real wording quality is a phone check). Haptics can't be felt. Your simulators run iOS 26.3; the user's phone runs iOS 27.2, which can differ in animation timing. Animations (the bar's house, the What's New pill, the turkey and raccoon, the edit-mode icons, the swipe's trash, the drop-down's reveal, checked items gliding) can't be seen by XCUITest: record the simulator (`xcrun simctl io <UDID> recordVideo`) and look at frames if you need to.
- **Throwaway data turns some things off on purpose:** with `-isolatedData`, `-isolatedDataID` or `-demoData` there's no "Today" pulse, no opening card wiggle, no turkey or raccoon (unless `-demoTurkey`/`-demoRaccoon`/`-allowTurkey`), no Last Week opening by itself (unless `-demoRollUp`), no page-name lookups, and no reminder scheduling or notification prompt, so XCUITest can settle. To check those, launch without those flags (your simulator is fresh, so nothing real is at risk; but see the never-tap list for links) and reset with `xcrun simctl uninstall <UDID> com.symonym.Tasquel`.

## Driving the app
Add your own XCUITest file(s) to `TasquelUITests` in your copy. Name them `ReviewUpdate*.swift` so they're easy to collect. Build and run:

```
cd /private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Update/project
xcodebuild -project Tasquel.xcodeproj -scheme Tasquel -destination 'id=<your simulator UDID>' \
  -derivedDataPath /private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Update/derived -parallel-testing-enabled NO \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 240 \
  -only-testing:TasquelUITests/<YourClass>/<testName> test > /private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Update/shots/run.log 2>&1
grep -E "error:|Test Case|REVIEW" /private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Update/shots/run.log
```

Give the Bash tool a long timeout (up to 600000 ms). The first build takes a few minutes, and later ones are incremental. Write to a log file as above: piping xcodebuild through grep hides all progress until it ends.

Your tests are kept and re-run after the fixes, to check that a fix didn't break something elsewhere. So write them to be re-run:
- give each finding its own test, named after it (`testUndoBannerStaysAfterRename`);
- **assert what should happen**, so the test fails while the bug is there and passes once it's fixed;
- keep the tests behind "Checked and fine" too, asserting what you saw work;
- make each test start from a clean launch and not depend on another test having run first.

### Launch arguments
Debug builds only:
- `-isolatedData`: throwaway storage, fresh on every launch, onboarding first. `launchFresh` (in `TasquelUITests/GoalUITests.swift`) taps through onboarding.
- `-isolatedDataID <name>`: the same throwaway storage across launches. **Use it for relaunch checks.** Open cards aren't remembered across launches (by design), so open the card again after a relaunch.
- `-demoData`: throwaway storage, no onboarding, the current week filled with sample tasks. `-demoAppearance <system|light|dark|retro|seasonal>`, `-demoFirstCard <name>`, `-demoDaysAndPins` (days and pins in the sample).
- `-demoToday yyyy-MM-dd`: that day is today by the app's clock, with any throwaway data (so a test can come back a week or a month later with `-isolatedDataID`).
- `-demoRollUp`: Last Week opens by itself on the first open in a new week even with throwaway data.
- `-fakeCalendar`: sample calendar events. `-fakeLinkNames`: page names made up, no network.
- `-smartAddRules`: Smart Add without the model (2 s pause; `-smartAddDelay <seconds>` changes it).
- `-demoWhatsNew`: the header's What's New pill as if just updated. `-demoTurkey` / `-demoRaccoon` (`-demoRaccoonRun back|title|dash`): that character any day. `-demoHoliday <thanksgiving|holidaySeason|newYear>`: that holiday mark. `-demoSeason <spring|summer|fall|winter>`: that season for Seasonal (Seasonal otherwise follows the real date, not `-demoToday`).

Useful in the UI tests: `app.addTaskField` (`TasquelUITests/AddTaskField.swift`) taps a card's + and returns the Add task field. Closed cards are buttons labeled "Open <Card>, …". A task's options button is "Task options: <Type>, <Mode>". Checkboxes are "Complete <title>" / "Mark <title> incomplete". The day strip is the button "Week days" (it opens the drop-down). The group pickers are segmented controls: the drop-down's is "Week group", Last Week's "Last week group". The existing files in `TasquelUITests/` (WeekPanelUITests, ConflictsStudyUITests, SwipeToDeleteUITests, LinkUITests, GoalUITests, CheckedItemsUITests, PastWeekUITests and more) show many patterns; read one or two before writing your own. Controls near the bottom of a card can sit under the floating bottom bar: scroll before tapping (see the tips file).

Also available in any app (pass through `app.launchArguments`):
- **Text size:** `-UIPreferredContentSizeCategoryName`, `UICTContentSizeCategoryAccessibilityXXXL` (also `…AccessibilityL`, `…XL`, `…XXL`, `UICTContentSizeCategoryXXXL`).
- **Another language:** `-AppleLanguages`, `(de)`, `-AppleLocale`, `de_DE`. Try `(ar)` for right-to-left.

`/Users/johnfentner/.claude/skills/applereview/references/simulator-tips.md` has everything else: dark mode, screenshots, recordings, rotation, relaunch, the accessibility audit, and the simulator traps that look like app bugs but aren't. **Read it before your first run.**

### Already known (don't report these)
- **The version is 1.2 (15).** The website's privacy policy still says the survey is the only thing Tasquel sends; the page-name lookups for links contradict it, and the developer updates it before submitting. Known; don't report it (do report anything else about privacy).
- **Cosmetic, known:** on a closed card a goal's name can shrink to "…" beside a long amount ("1h 30m / 2h max today"); "Expiration" is still the word in the edit-mode calendar's VoiceOver label, Settings ▸ Reminders ▸ Expiration Reminders and Help's "Dates and Expiration", and VoiceOver says "expires in 9 days"; a day logged before a Day goal was set up can make "6/5 days"; once, after closing every card, the board stayed scrolled past its end.
- **Planned for 1.3 (don't report as missing):** Uncheck All for a list, moving tasks between cards, a time of day with a reminder, streaks, a Today view, deadlines that stay past their date (only an Every Month date stays, late).
- **By design** (the developer's decisions; report only if it's broken, not because it's surprising): a written date is only offered until Set Date; Set Date on a date weeks off makes the task One-Time and moves the screen to that week; a day word ("tomorrow", "Thursday") makes a task One-Time; Return reads a line only when it holds a day or a date (the ✨ reads everything); "next week" is a date (the week's end); picking a day takes a date away (one choice); Carry Over brings a list's unchecked items only; a missed repeating task isn't in Last Week; Last Week is worked out live from this week; a goal's ring isn't a button (+ and the dots log); a limit day with nothing logged isn't "kept"; pasted lines leave the last one in the field until Return; the add row keeps the last type picked; Add Category's ✓ after an add ends Edit; a new task for a weekday gone by goes into next week; a one-time task dated after its week moves to its date's week; a repeating list keeps its checks; deleting a task doesn't ask (Undo for 5 s); no full-swipe delete and no long-press menus except the link button's; open cards aren't remembered across launches; red dots before tasks on closed cards mean not done.
- **Earlier reviews, still open:** Match App Icon to Theme can fail silently; Settings ▸ Saved Categories' name field cuts long names at the largest text size.
- **iPhone SE at the largest text size:** the week arrows are under 44pt. Known.
- Flaky UI tests under load: `GoalUITests.testReorderTasksByHandle` (drag timing) and `testEditGoalFieldsFocusOnFirstTap`.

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
   - evidence: screenshot paths in `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Update/shots`, the test name and its output
   - likely cause, as file:line in your copy
   - a suggested fix
2. **Checked and fine:** one line each, so we know what's covered.
3. **Your test files:** their paths, which test reproduces which finding, and which tests cover the "Checked and fine" areas.
4. **Couldn't check in a simulator:** things in your area that only a real device shows, such as haptics, Apple Intelligence, the camera, how a gesture or animation feels under a finger, real-world speed, notifications arriving. One line each, written as something to try ("drag an item to the bottom of a long list: does the scrolling feel too fast?"). These become the user's phone checklist.

Keep the report under about 1,200 words and put the detail in the evidence files. Quality over quantity: three real, well-evidenced findings beat fifteen guesses.
