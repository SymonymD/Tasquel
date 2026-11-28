## Settings and themes review: Tasquel 1.2 (iPhone 17 Pro Max simulator, iOS 26.3)

I found five problems: one Major and four Minor. None is a rejection risk. Every finding below was reproduced at least twice, except the reminder banner, which can only fire at 9 AM (caught once, with the cause confirmed in code).

Shots folder (S): `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Settings/shots`. Paths below are relative to S. Line numbers refer to my copy.

### 1. Findings, most severe first

**1. After switching weeks to start on Sunday on a Sunday, a Day goal's logged days show up on next week's days. Major.**
- Setup: System Light, throwaway data (`-isolatedDataID`, `-demoToday`).
- Steps:
  1. Monday Nov 23 (Monday start): Smart Add "Drink 8 glasses of water a day", then Save Goal. Tap +1 eight times, so Monday is done.
  2. Relaunch with Sunday Nov 29 as today and tap +1 twice.
  3. Settings ▸ Week ▸ Sunday.
- Expected: today still shows "2 of 8". Monday Nov 30 (still ahead) is empty. Nov 23's glasses stay in their own week.
- Actual: the screen shows "Week of Nov 29", and the dot for Monday Nov 30 is filled ("done" to VoiceOver) and counted in "1/7 days". Switching back to Monday puts everything back.
- Evidence: S/more/weekstart-sun-02-sundayMondayStart.png, S/more/weekstart-sun-03-afterSundayStart.png, S/more/weekstart-sun-04-backToMonday.png. `testWeekStartSwitchOnSundayKeepsDayGoalDays` failed in two runs: `"done" is not equal to "not done"`.
- Cause: `setWeekStartsOnSunday` (ChecklistStore.swift:647) moves every week by 6 days. `keepGoalStartsAfterWeekShift` (:680) remaps `goalOpenWeekdays` but not `goalDayProgress` (Models.swift:348, indexed by weekday), so Mon–Sat amounts land on the new week's Mon–Sat. From the code, Sunday→Monday on a Saturday puts last Sunday's amount on the coming Sunday.
- Fix: in the shift, move any per-day amount whose real date is outside its week into the week that holds it (also taking it off this week's `goalProgress`), the same way `keepDatesAfterWeekShift` handles dates.

**2. Last Week opens by itself again after a week-start change. Minor.**
- Steps:
  1. Add a carry-over task with today set to Nov 18.
  2. Launch on Nov 26 with `-demoRollUp`: Last Week opens (correct). Close it. A relaunch keeps it closed (correct).
  3. Settings ▸ Week ▸ Sunday, then Done. Press Home and reopen the app: Last Week pops up again.
  4. Switch back to Monday and relaunch: it pops up again.
- Evidence: S/more/rollup-weekstart-01-afterHomeAndBack.png and S/more/rollup-weekstart-02-afterMondayRelaunch.png. `testWeekStartChangeDoesntReopenLastWeek` failed both assertions in two runs.
- Cause: the week-start change moves the saved weeks but not settings.json's `lastRollUpWeek` / `rollUpSince`. `takeRollUpForNewWeek` (WeekOverview.swift:322) then sees Nov 23 ≠ Nov 22 and treats it as a new week. It also sets `rollUpSince` to nil (:323), which loses where "Since the Week of …" should start.
- Fix: shift both settings by `shift` in `setWeekStartsOnSunday`, then call `saveSettings()`.

**3. Seasonal at night: the goal's step button has white words on the pale accent (1.8–2.5:1). Minor (accessibility contrast).**
- Every season in dark mode. "+1" and "+45m" measured 1.80 (Spring), 1.81 (Summer), 2.48 (Fall) and 1.88 (Winter) to 1, under even 3:1. What's New's Continue button correctly uses `Theme.onAccent` (dark words).
- Cause: `stepPill` hard-codes white, TaskRowCard.swift:2728. A filled Day-goal dot's letter does the same (:1756, from the code; my shots had no filled dot in Seasonal dark). This was already the case in 1.1, but 1.2 puts it on every Day goal and limit.
- Fix: use `Theme.onAccent(theme)` wherever the fill is the accent.
- Evidence: S/evidence-seasonal-dark-step-contrast.png and S/more/seasonal-spring-dark-01-card.png (screenshots from `testSeasonalTourOnNewParts`).

**4. A monthly bill's reminder says it "expires tomorrow … is its last day". Minor.**
- Steps: real data, reminders on (the default). Type "Pay electric bill nov 27th", press Return, then Set Date on the offered "Fri, Nov 27, every month?". The task shows "Fri · monthly".
- Actual, at 9:00 AM: "Pay electric bill expires tomorrow / Friday, November 27 is its last day in Errands." In 1.2 a bill doesn't run out: it carries over, late. The same wording would apply to Every Year (a birthday "expires") and Every 2 Weeks. The Settings ▸ Reminders footer also says "a task's date, its last day".
- Evidence: S/more/reminder-banner-090003.png and S/more/reminder-bill-02-dateSet.png.
- Cause: ChecklistStore.swift:1820–1821 ignores `dateRepeat`; the footer text is at SettingsSheet.swift:407.
- Fix: for a repeating date, something like "Pay electric bill is due tomorrow · monthly".

**5. Help says a swipe on a task never changes the week, but it does. Minor.**
- Help ▸ Tasks ▸ Rename, Reorder and Delete says: "A swipe on a task never changes the week: swipe the card's top or the space between cards for that." Weeks ▸ Navigate Weeks says a swipe right on a task "hides it". In the app (by design since 2026-11-25), a swipe right on a line with no trash showing goes to the week before: Nov 23 → Nov 16.
- Evidence: S/more/help-swipe-01-afterSwipeRight.png, S/more/help-swipe-02-tasksTab.png, S/more/help-swipe-03-weeksTab.png. `testHelpSwipeWordsMatchTheApp` failed in two runs.
- Cause: HelpSheet.swift:52 and :31.
- Fix: reword both to say that a swipe right on a task, or left while its trash shows, changes the week.

### 2. Checked and fine
- Every look on 1.2's parts: System (light and dark), Light, Dark, Retro in all six colors, and Seasonal in all four seasons, light and dark. Covered: Day-goal dots and the Today line, a limit over in orange, the purple link ring, "Set Date ✕", the drop-down's five groups, and Last Week's four groups with Go/Drop/Bring and the summary line. All readable, no placeholder text.
- The What's New 1.2 sheet and Help's seven tabs in Light, Dark, Retro, Seasonal Winter dark and Fall light. Help describes every 1.2 feature; the swipe wording (finding 5) is the only mismatch I found.
- Leaving Dark or Retro for System, Light or Seasonal on a light phone: Settings, the main screen and the drop-down all go light.
- Switching the phone between dark and light with Settings, Help or the drop-down open, in System and in Seasonal: each follows at once.
- Sort Checked Items off: a checked item stays in place, and the setting survives a relaunch. Turned back on: the checked item moves to the end.
- Week ▸ Sunday on a Thursday: "“Call grandma” moved to the week after" appears, and this week's drop-down, Later and next week's Dates all agree. The Every 2 Weeks and dated tasks stay put.
- Last Week opens once per new week and not again on a relaunch in the same week.
- Version 1.2, Build 15, matching the project.
- Support and Privacy Policy open the right Tasquel pages in Safari, in the standard and Retro layouts. Settings is still open, at the same scroll position, on return.
- Feature Ideas in Retro: a tick and a typed comment stay; Send was never tapped.
- Reminders: iOS asks for permission at the first date set; after Allow there is no "Open Settings".
- Settings has no import, export or reset flow to test.

### 3. Test files
- `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Settings/project/TasquelUITests/ReviewSettingsUITests.swift`
  - `testThemesTourOnNewParts` and `testSeasonalTourOnNewParts` take the theme screenshots and pass. Each takes 8–9 minutes, so give them a 900 s test-time allowance.
- `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Settings/project/TasquelUITests/ReviewSettingsMoreUITests.swift`
  - Findings: #1 `testWeekStartSwitchOnSundayKeepsDayGoalDays`, #2 `testWeekStartChangeDoesntReopenLastWeek`, #5 `testHelpSwipeWordsMatchTheApp`. For #4, `testBillReminderIsScheduled` and `testBillReminderAllowNotifications` only set it up; they use real data and can't see the 9 AM banner.
  - Passing, for "Checked and fine": `testWeekStartSundayMovedNoteAndDropDownAgree`, `testSortCheckedItemsOffAndOn`, `testAboutShowsVersionAndBuild`, `testLeavingDarkLooksFollowsThePhone`, `testPhoneDarkModeSwitchedWhileOpen`, `testFeatureIdeasInRetroTickAndType`, `testWhatsNewRaccoonAndHelpInEachLook`.
  - Not yet passing, my fault, not the app's: `testSupportAndPrivacyOpenTheirPages` and `testSettingsAfterComingBackFromSupport` checked whether Settings was open the wrong way. I corrected that check after the last run, but haven't re-run them.
  - Never run: `testRemindersToggleAsksAndSaysWhenOff` needs notification permission not yet answered, so uninstall the app first.
- `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Settings/tools/watch.sh <SHOT_DIR>` must run beside `xcodebuild` for the light/dark switches. `XCUIDevice.shared.appearance` alone didn't take on this simulator, so the tests ask this script to switch it from the Mac.

### 4. Couldn't check in a simulator (phone checklist)
- Have a monthly bill due tomorrow and wait for the 9 AM reminder: does the wording read right?
- Change Settings ▸ Week on a Sunday with a Day goal you've logged: do the dots look right?
- In Seasonal at night, outdoors: is the green or blue "+1" step readable?
- Turn Match App Icon to Theme on and off with Retro selected: does the icon change after iOS's alert?
- With no `-demoSeason`, does Seasonal show Fall, then Winter from Dec 21?
- On iOS 27.2: do Sort Checked Items' glide, the What's New pill slide, and the turkey and raccoon look right at real speed? Do the toggles give haptics?
