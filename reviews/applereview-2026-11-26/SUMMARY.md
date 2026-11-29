# Tasquel 1.2 review: 2026-11-26

Seven reviewers in simulators (iOS 26.3), on `release-1.2` at b94be8b, version 1.2 (15):
- **Everyday flows:** iPhone 17 Pro.
- **Settings and themes:** iPhone 17 Pro Max.
- **iPad:** iPad Pro 13-inch (M5) and 11-inch (M5).
- **Accessibility:** iPhone 17.
- **Edge cases and small screens:** iPhone SE (3rd generation).
- **Code review:** reading the code, plus unit tests on an iPhone 17 Pro.
- **Update from the live 1.1.1 (14):** iPhone 17 Pro, plus a data-level check on macOS.

Today was Thursday, Nov 26 (Thanksgiving): in a Monday-start week, Monday to Wednesday had gone by. Reviewers moved the app's clock with `-demoToday` to come back days, weeks and months later.

## Status
- **Since the review (Nov 27–28):** the findings you picked, the regression reviewer's, a crash on the phone and the code review's are fixed, uncommitted. 609 unit tests and the full UI suite (149) pass. See "After the fixes" below.
- **23 findings after merging duplicates:** 0 rejection risk, 3 major, 19 minor, 1 polish. Every one is in 1.2's new parts except 20 (two iPad windows share a week, since 1.0) and 11 (the step pill's color, since 1.1); 22 came back (from the baseline).
- **How they were checked:**
  - Re-run by me: 6 (the code reviewer's three unit tests fail as reported), 4 and 5 (the update reviewer's data tests fail as reported), 9 (the code reviewer's UI test fails as reported; its companion, a name typed during the lookup is kept, passes).
  - Reproduced by two reviewers independently: 1 (Edge and Settings, in opposite directions), 6 (Code and Settings), 8 (Everyday and Settings), 13 (Edge, Accessibility and iPad).
  - Confirmed from the screenshots and the code: every other Major and Minor finding.
  - None turned out to be a test artifact. Several reviewer tests failed for their own reasons first (a label read instead of a value, a tap on the wrong "Sunday", an Undo that ran out during a 60 s wait); the reviewers caught those.
- **Tests before the review, on b94be8b:** 572 unit tests passed; the UI suites for the drop-down, Last Week, past weeks and the conflicts study passed (15 tests); `build-for-testing` succeeded.
- **Update from 1.1.1: no data lost.** 1.1.1's files load in 1.2 with no old value changed, at the data level (two scenarios: Monday start in Retro, Sunday start in Seasonal, a month of use each) and through a real install over 1.1.1, twice. Views agree on Nov 26, Nov 30 and Dec 8. What's New shows for the updater; Last Week opens once on the first 1.2 launch. Two update findings: 4 and 5.
- **Baseline: the Nov 15 review's 102 iPhone tests (and its corrected Nov 10 regression tests), re-run on 1.2:** 51 pass, 6 skipped, 45 fail. I ran the 45 failures on the live 1.1.1 too, today:
  - **33 fail on 1.1.1 as well:** they were written for Sunday, Nov 15 (today's real date differs), look for the 1.1 day filter's pills (gone since 1.2's day strip), or switch the simulator to dark mode, which it doesn't take (as on Nov 15). Test artifacts.
  - **9 pass on 1.1.1 and fail on 1.2 because 1.2 changed on purpose:** new tasks carry over (so a dated task no longer moves to its week: 2 tests); any number of pinned cards (2); tasks with a day no longer go first (1); rent is offered every month (1); a left swipe on a row shows its trash (1). Two more are test artifacts on 1.2's layout: a row now under the bottom bar at the largest text size, and the bar's new + also named "Add Category".
  - **1 came back:** finding 22.
  - Old open items: Saved Categories' long names at the largest size still fail (known). The 22 iPad tests weren't re-run.
- **The Mac was overloaded again:** a load average of 200–600 for most of the review (wave 1 alone reached 400), so reviewers got fewer runs than planned. The Everyday reviewer had no time for links, Every 2 Weeks or Every Year (the Edge, Code and Update reviewers covered those).

## Findings

### Rejection risk
None.

### Major
1. **Changing the week start moves a Day goal's logged amounts onto other days, some still to come** (iPhone SE and 17 Pro Max). Log a glass of water on Sunday Nov 22 with weeks starting Sunday, then switch to Monday: the coming Sunday, Nov 29, shows "1 of 8". Switch Monday→Sunday on a Sunday and Monday–Saturday's amounts land on next week's Monday–Saturday, counted as done. Expected: amounts stay on their dates. Evidence: `evidence/edge-weekstart-3-monday.png`, `evidence/settings-weekstart-sun-03-afterSundayStart.png`. Cause: `ChecklistStore.swift:647` (`setWeekStartsOnSunday`) moves each week by the shift; a Day goal's amounts are kept by weekday (`goalDayProgress`, `Models.swift:344`) and aren't moved (only `goalOpenWeekdays` is, `keepGoalStartsAfterWeekShift`). Suggested fix: when the week start changes, move each amount by its real date; one whose date leaves the week goes to the week that holds it (or stays only in that week's total). Also affects: the week's total, days met, closed cards' "today", Last Week's Goals. Shares code with: 6, 22.
2. **A Day limit's dots tell VoiceOver the opposite of the screen** (iPhone 17, VoiceOver). "Calories under 2,300 a day", +750: today's dot reads "today, done" while the screen says 1,550 left; over the limit it reads "today, 3,750 of 2,300", with no "over" (only the orange says so). Evidence: `evidence/access-c-f1-partway.png`, `evidence/access-c-f1-over.png`. Cause: `TaskRowCard.swift:1763` (`goalDotValue` uses `goalIsMet`, which for a limit means something logged under the most). Suggested fix: for a limit, "over by …", "… left" today, "kept" only for days gone by, as the Today line says. Also affects: nothing else (the dot's drawing already treats today apart). Shares code with: 7 (limits' words in Last Week).
3. **At the largest text size, typing an amount runs off the card** (iPhone 17, AccessibilityXXXL). A goal's small + ("Type an amount"), then 30: the ✓ ("Add amount") is off the screen at x 417 on a 402pt screen, and the minutes field shows "0" of "30". The keyboard's Done still adds it, but nothing says so. Evidence: `evidence/access-s-f5-ax5.png`. Cause: `TaskRowCard.swift:1809` (✕, the fields and ✓ in one row). Suggested fix: at accessibility sizes, the fields on a line of their own with ✕ and ✓ under them. Also affects: the goal editor's amount fields (the same fields), Retro. Shares code with: 16.

### Minor
4. **A goal saved in 1.1.1 with Days 5 and Step on Auto steps by a different amount after the update** (update). 300 pages: + was +60, now +50 (6 taps, not 5); 5 hours: +1h, now +45m; 25: +5, now +4. Evidence: `evidence/update-before-card-Study.png`, `evidence/update-after-card-Study.png`; the update reviewer's data test fails (re-run by me). Cause: `Models.swift:676` (`goalStepOrAutomatic` ignores `goalDays` for a Week goal; 1.1.1's editor saved Days 5 | 7 with an Auto step, which the spec didn't expect). Suggested fix: on load, give such a goal 1.1.1's step (target ÷ days, rounded up) as its typed Step, and clear `goalDays`. Also affects: the goal editor's Step field (it would show that step, not Auto), copies in later weeks. Shares code with: nothing.
5. **Tasks with a day move down their card after the update** (update; a design change you made on Nov 22). 1.1.1 listed tasks with a day first, by weekday; 1.2 leaves every task where it is, so "Trash out · Today" goes from first to third and "Buy pie" to last, with no word in What's New. Evidence: `evidence/update-before-02-home.png`, `evidence/update-after-card-Home.png`. Cause: `Models.swift:926` (`orderedTasks`). Suggested fix: on the first 1.2 launch after an update, save each card's order as 1.1.1 showed it, so nothing moves; or a line in What's New ▸ And More. Also affects: pins (first either way), the card's saved order. Shares code with: nothing.
6. **Last Week opens by itself a second time in the same week after a week-start change, or after a trip west across Monday midnight** (Code, Settings). It then covers a week already reviewed, or "Since" is lost. Evidence: the code reviewer's three unit tests (re-run by me: all fail); `evidence/settings-rollup-weekstart-01-afterHomeAndBack.png`. Cause: `setWeekStartsOnSunday` doesn't move `lastRollUpWeek` or `rollUpSince` with the weeks; `takeRollUpForNewWeek` (`WeekOverview.swift:322`) opens whenever the week differs, earlier too. Suggested fix: move both with the weeks; open only for a later week. Also affects: this morning's "Since the Week of …" (which reads `rollUpSince`). Shares code with: 1, 22.
7. **Last Week's summary calls a limit that went over a goal "partway", and counts its days as "days hit"** (Everyday). "Screen time no more than 2 hours a day", 2h 30m logged: the summary says "1 goal partway · 0 of 4 days hit" while Goals says "Screen time · over · 0 of 4 days". Evidence: `evidence/everyday-G01-limit-summary.png`. Cause: `WeekOverview.swift:121` (`goalsPartway` includes limits) and `LastWeekSheet.swift:319` (days hit includes limits). Suggested fix: leave limits out of both, with a part of their own ("1 limit kept", "1 over"). Also affects: nothing else. Shares code with: 2 (limits' words).
8. **Help says a swipe on a task never changes the week, but a right swipe does** (Everyday, Settings). Tasks ▸ Rename, Reorder and Delete: "A swipe on a task never changes the week"; Weeks ▸ Navigate Weeks: a right swipe "hides" the trash. Since Nov 25 a right swipe on a line (or left with the trash showing) goes to the week before (or after). Evidence: `evidence/everyday-H02-help-rename-reorder-delete.png`. Cause: `HelpSheet.swift:52` and `:31`. Suggested fix: reword both. Also affects: nothing else.
9. **A link's page name that arrives while you're renaming the task is overwritten when the rename ends unchanged** (Code). Add a Spotify link alone, tap its name before the page name comes, wait, tap Done: the task goes back to "Spotify" for good. List items do the same. Evidence: the code reviewer's UI test (failed 2 of 2). Cause: `TaskRowCard.swift:2532` (the rename copies the name once) and `commitTitle` (`:2557`) saves that copy. Suggested fix: when the field still says what it started with, don't rename. Also affects: every rename that ends without a change (Done, a tap elsewhere), tasks and items; the link line; Escape. Shares code with: nothing.
10. **A monthly bill's reminder says it "expires tomorrow ... is its last day"** (Settings, real data). In 1.2 a bill doesn't run out (it stays, late), and a birthday every year doesn't expire either. Evidence: `evidence/settings-reminder-banner-090003.png`. Cause: `ChecklistStore.swift:1820` (the reminder's words ignore `dateRepeat`); the Reminders footer (`SettingsSheet.swift:407`). Suggested fix: for a date that repeats, "… is due tomorrow". Also affects: the "Expiration" wording left in three places (known). Shares code with: nothing.
11. **Seasonal at night: a goal's filled step button has white words on the pale accent** (Settings; since 1.1, on every Day goal and limit now). "+1" measures 1.8:1 (Spring), 1.8 (Summer), 2.5 (Fall), 1.9 (Winter). Evidence: `evidence/settings-seasonal-dark-step-contrast.png`. Cause: `TaskRowCard.swift:2728` (`stepPill` hard-codes white), and a filled Day-goal dot's letter (`:1756`). Suggested fix: `Theme.onAccent`, as What's New's Continue uses. Also affects: every look's step button (onAccent is white where white works). Shares code with: 2 (the dots).
12. **New buttons smaller than 44pt** (Accessibility). Day-goal dots 30×23; the offered date's Set Date 77×25; Last Week's Go, Drop and Bring 31pt tall. Evidence: `evidence/access-f2-targets.png`. Cause: `TaskRowCard.swift:1666`, `:1201`; `LastWeekSheet.swift:156–203`. Suggested fix: a 44pt minimum (`touchTarget()`, `.controlSize(.large)`). Also affects: the dots' row height, Last Week's rows. Shares code with: 13 (Last Week's layout).
13. **The group pickers cut their names on every iPhone** (Edge, Accessibility, iPad). The week's drop-down shows "One-Ti…" and "Carry O…" at the default text size on an iPhone 17 ("Carry…" on an SE), and with Bold Text even on Dates; Last Week shows "Carried O…". Evidence: `evidence/edge-thirty-1-panel.png`, `evidence/access-c-x-dropdown-dates.png`. Cause: `GroupSlicer.swift:47` (five segments at the extra-large size across ~340pt). Suggested fix: shorter names where narrow ("Once", "Carry", "Carried"), or a smaller size when they don't fit. Also affects: iPad, larger text, Retro (it shrinks already). Shares code with: 12.
14. **The week's drop-down isn't modal for VoiceOver** (Accessibility). The dimmed cards and the bottom bar stay reachable; a double-tap there only closes it. Cause: `WeekPanel.swift:91`. Suggested fix: `.accessibilityAddTraits(.isModal)` on the panel, or hide what's behind. Also affects: the day strip (it must stay reachable to close it).
15. **A date's next one, shown ahead in a later week, reads "Complete …, expires in 32 days" to VoiceOver, with the hint "View only"** (Accessibility). A sighted tap says "Not here yet". Evidence: `evidence/access-f4-foreseen.png`. Cause: `CategoryCard.swift:795` (they're drawn as past-week rows). Suggested fix: the name, then "Not here yet, comes after …", no "Complete". Also affects: past weeks' rows (unchanged).
16. **At the largest text size, the goal editor's Delete Task and Cancel are cut, and Smart Add's note breaks "Added" and "Undo" mid-word** (Accessibility). Evidence: `evidence/access-sheet-ax-goaleditor.png`. Cause: the editor's button row (`TaskRowCard.swift:2240`) and the note (`:3460`, `:3902`). Suggested fix: stack the buttons full width; Undo under the note. Also affects: the Duplicate note (same view). Shares code with: 3.
17. **Swipe to delete has no VoiceOver action, and the trash says only "Delete"** (Accessibility, from the code). The card's Edit ▸ Delete still works. Cause: `SwipeToDelete.swift:62`. Suggested fix: a "Delete" action on the line (not in past weeks); the trash labeled "Delete <name>". Also affects: the line's other actions. Shares code with: 19.
18. **iPad: the Add Task field folds away after the type/mode popup** (iPad 11-inch). Type a task, Return, tap the add row's type/mode button, pick One-Time, close it: the field is gone behind its + and the keyboard is down. Your own `WeekPanelUITests.testStripDropsDownTheWeek` fails on iPad at this step. Evidence: `evidence/ipad-addrow-2-after-popup.png`. Cause: `TaskRowCard.swift:3804` (iPad takes the keyboard before the popup; only Add Task gives it back). Suggested fix: give the field its focus back when the popup closes. Also affects: the iPhone path (unchanged).
19. **iPad: in a half-width lane, the swipe's trash covers half a long name** (iPad 11-inch landscape). It's a fifth of the window (242pt) in a 530pt lane: "…book the fligh". Evidence: `evidence/ipad-lane-trash-long-name.png`. Cause: `SwipeToDelete.swift:80` (sized by the window). Suggested fix: a fifth of the line, or a cap near 96pt. Also affects: iPhone (a fifth of the line there anyway), list items. Shares code with: 17.
20. **iPad: two windows share one week; paging in one pages the other** (iPad 13-inch, windowed apps; since 1.0). Cause: one store for every window (`TasquelApp.swift:25`), and the week shown is in it. From the code, the keyboard's Done, an open trash and the drop-down's reveal are shared too. Suggested fix: for 1.2, turn multiple windows off (`UIApplicationSupportsMultipleScenes` NO); later, each window its own week. Also affects: every screen that reads the week shown. **Fixed Nov 28:** one window only (see "One window on iPad" below).
21. **Page-name lookups follow a short link's redirect to another site before checking** (Code, from reading; no network here). `https://bit.ly/…` alone: the request follows the redirect and reads up to 2 MB there before throwing it away. It's what opening the link does, so no data leaks, but the privacy policy should say "the link's site, or where it sends you". Cause: `LinkNaming.swift:41`. Suggested fix: stop at a redirect to another site, or say so in the policy. Also affects: the privacy policy you're writing.

22. **Came back: switching the week start on a Sunday leaves a new task for a day gone by a week late** (baseline, `ReviewRegressionUITests.testWeekSwitchOnSundayBringsNextWeeksDayTaskHere`: passes on 1.1.1, fails on 1.2). On Sunday Nov 15, add "Gym class" for Thursday: it goes into next week (Thu the 19th). Switch to weeks starting Sunday: in 1.1.1 it came into this week (the 19th is in it); in 1.2 it stays a week later, on Thursday the 26th. Cause: `ChecklistStore.swift:718` (`keepDatesAfterWeekShift` keeps only One-Time tasks on their dates, the Nov 15 fix) and 1.2's new tasks carry over. Suggested fix: keep a carry-over task's day or date on its real date too when the week start changes (it then comes into the week holding it). Also affects: carry-over copies in later weeks (they follow their source), Just this week cards (as for One-Time). Shares code with: 1, 6.

### Polish
23. **iPad, windowed apps: the ●●● window controls sit on the turkey's feathers** (holiday weeks only; the mark's ring is clear). Evidence: `evidence/ipad-narrow-1-board-crop.png`.

## Questioned, left as designed
- **A dated task 1.1.1 had already removed comes back after the update, "ran out", until the week ends** ("Submit form", dated Tue). That's 1.2's rule (a date stays in its card until the week ends, then Last Week lists it), so updaters see it reappear once.
- **After 9 weeks away with only one week saved,** Last Week says "Last Week · Week of Dec 28" (one week covered: right by the rule; the weeks between weren't saved).
- **The first open after updating in Thanksgiving week** stacks the turkey, Last Week and the What's New pill (the pill was still sliding out when the sheet came up). Worth a look on the phone.
- **Known, now easy to reproduce:** closing the only open card, scrolled partway down, leaves the board scrolled past its end, the top row out of view. It happened on every run of the Everyday reviewer's `testJourney1DayOne`.

## Not reproduced / test artifacts
- The 5-minute "hang" at AccessibilityXXXL in the goal editor: the accessibility audit, not the app (0.18 s without it).
- Everyday's "no Undo after a delete while another row was renamed": the 5 s Undo ran out during 60 s waits under load.
- Settings' Support and Privacy tests and Edge's duplicate check failed on the tests' own checks (corrected by the reviewers; the screenshots show the app right).

## Checked and fine
- **Smart Add (rules):** lists, bills offered every month, "next Thursday" (also on a Sunday), "by Friday", "in two weeks" over the year end, Day goals and limits opening their settings; 500-character pathological lines under 2 s; Unicode.
- **Day goals:** logging, typed amounts, the Today line, dots across days, DST Sundays in New York, Santiago and Tokyo, Kiritimati and Pago Pago.
- **Repeats:** Every Month on the 31st after months away (one bill, late, "late, due Thursday, December 31"), Every 2 Weeks across a week-start switch, unpaid bills in Dates and Later.
- **The drop-down:** its groups and counts, check-off, 30 tasks, iPad sizes and rotation, a 375pt window.
- **Last Week:** opening once a week, Left Behind with Bring, Carried Over with Go and Drop, after a two-week break, 30 rows, iPad sheet size.
- **Links:** pasted lines with links, two links as a list, a long name with link, pin and Duplicate on the SE, the hold menu and link line on iPad, no network in tests or with throwaway data, the lookup's limits.
- **Lists:** Sort Checked Items on and off (100 items), a repeating list keeping its checks.
- **Swipe to delete:** trash, delete, Undo; a half-typed task kept on a week swipe; a rename kept through background and relaunch.
- **Every look:** System, Light, Dark, Retro (six colors), Seasonal (four seasons, light and dark) on every 1.2 part; What's New and Help in each; the phone's dark switch with sheets open.
- **Settings:** version 1.2 (15); Support and Privacy open the right pages; Feature Ideas (never sent); the notification prompt at the first date; Week ▸ Sunday with dated and repeating tasks.
- **Accessibility:** the day strip, the drop-down's rows, link buttons and their actions, Day-goal dot labels, Last Week's buttons and headers, the offered date's buttons; Reduce Motion, Bold Text, Increase Contrast and Reduce Transparency.
- **Privacy and review checklist:** the privacy manifest's reasons, launch arguments behind `#if DEBUG`, no encryption, the calendar purpose string, no risky force unwraps.

## Try on your phone
1. **The first open after updating from the App Store's 1.1.1, this week:** do the turkey, Last Week and the What's New pill feel like too much at once? Do your reminders still come?
2. **Paste a Spotify link alone, tap its name straight away, wait for the song's name, then Done.** Does it go back to "Spotify"? (9)
3. **Change Settings ▸ Week mid-week with a Day goal you've logged, then change it back.** Do the dots stay on their dates? A day that leaves the week stays in the goal's total but off its dots, and is back on its dot after you switch back. Does Last Week stay closed? (1, 6)
4. **Seasonal at night:** is a goal's "+1" readable? (11)
5. **With Apple Intelligence:** "Water 8 glasses a day", "Screen time no more than 2 hours a day", "pay electric bill dec 1st", "Dentist Thursday 3 PM". Do you get what the rules give (a Day goal of 8, a limit, a monthly date, "Dentist 3 PM" on Thursday)?
6. **Swipe right across a task while reading.** Does going to last week feel like a mistake? Does scrolling a long open card from a task row work the first time?
7. **Check off ten tasks in a row in the drop-down.** Does the list stay put under your finger?
8. **Paste several links from Safari or Notes into Add Task:** is there an Allow Paste prompt, and how fast do names come on cellular? In Airplane Mode, does a link stay named for its site with no stall?
9. **A monthly bill due tomorrow:** how does the 9 AM reminder read? (10)
10. **With VoiceOver,** on a Day limit's dots and when Last Week opens by itself: where does focus go? (2)
11. **At the largest text size** (Settings ▸ Accessibility ▸ Display & Text Size ▸ Larger Text, all the way right): open a goal with a unit ("Read 300 pages this week") and its settings, then type an amount with the small +. Does everything stay on the card, and do Delete Task, Cancel, Save Goal, ✕ and ✓ all work? With VoiceOver on, can you find them by touch? (3, and fix (b) below)
12. **Open every card that has a goal,** then type an amount with the small + on one. Does the app stay open? (the crash on Nov 27, which only a phone showed)

## After the fixes (2026-11-27 and 28)

You picked "All three Major, plus 4–8, 10, 13 and 22" on Nov 27. They are fixed on `release-1.2`, uncommitted, with tests (`AppleReview12FixTests`, 26 unit tests; `AppleReview12FixUITests`, 3 screen tests). CLAUDE.md's "The 1.2 review's fixes" has the details.

### What each fix does, and what else it touched
- **1. A week-start change keeps Day goals' amounts on their dates.** Your rule (Nov 27): amounts keep their dates, and nothing moves between weeks. An amount whose date leaves its week stays in that goal's total, off its dots, in a new saved field (`goalOffWeekProgress`). It goes back onto its dot when a switch brings its date into the week again. Also touched:
  - the goal's check, which follows its days after a switch (F1 below);
  - typing a smaller total, which takes from those amounts too;
  - copies in later weeks, which start without them;
  - a unit change, which converts them or clears them, as for the days.
- **2. A Day limit's dots say what the screen says.** Today's dot says "… of … max, … left", and "over by …" once over. A day gone by says "kept under", "over by …" or "nothing logged", and a later day says "not yet" (small finding (a)). Also touched: nothing else; Reach goals' dots read as before.
- **3. Typing an amount at the largest text size.** The fields get a line of their own, with ✕ and ✓ under them, and the fields grow with the text. Also touched: the goal editor's amount fields, which grow too.
- **4. The update from 1.1.1 keeps a Days 5 goal's step.** On load, such a goal gets 1.1.1's step (target ÷ days, rounded up: +60 for 300 pages) as its typed Step, and Days is cleared. Also touched: its editor's Step now shows that number, not Auto.
- **5. The update keeps each card's order as 1.1.1 showed it.** On the first launch after an update from before 1.2, tasks with a day are saved first, by weekday, once. After that, the order is 1.2's. Also touched: the saved order only; pins stay first.
- **6. Last Week doesn't open again after a week-start change.** The last week it opened for, and "Since", move with the weeks. It opens only for a later week, so it won't open after a trip west either.
- **7. Last Week's summary has its own words for limits:**
  - "1 limit kept";
  - "1 limit kept on 3 of 4 days" (F2 below);
  - "1 limit over".

  Limits aren't counted as "partway" or as "days hit" any more, and "tasks done" no longer counts them.
- **8. Help's swipe wording** matches the app.
- **10. A bill's reminder says it's due.** "… is due tomorrow. It's due Tuesday, Dec 1, in Bills." The Reminders footer in Settings says the same. (The code review's 7, below, narrowed this from every repeating date to bills.)
- **13. The group pickers fit.** Where the full names don't fit, they show "Once", "Carry", "Carried" and "Left", and VoiceOver and Voice Control still hear the full names. Retro shows "ONCE" (small finding (c)).
- **22. A switch on a Sunday brings a new carry-over day task into its week.** Carry-over tasks of your own now move with their date, like One-Time tasks. Untouched copies of a repeating task still follow their source.

### What the regression reviewer found, and what was decided
- **F1:** after a week-start switch, a Day goal's check didn't follow its days. Fixed.
- **F2:** a Day limit kept on some days was missing from the summary. Fixed ("kept on X of Y days").
- **F3:** a carry-over task's day across a switch when next week already holds its copy. Left for 1.3 (your call): the fix moves tasks between copies, which is too risky the weekend before submitting.
- **Small:** (a) later days' dots said "nothing logged"; (b) a goal's amount ran off the card at the largest text size; (c) Retro's "Once". All fixed.
- **The first fix 1 lost amounts on a switch and back.** You then picked "Amounts keep their dates" (above), which replaced it.

### Save Goal at the largest text size (from fix (b)): fixed
- **What it was:** at the largest text size, the goal editor's Save Goal, Cancel and Delete Task couldn't be found by touch with VoiceOver, or tapped by the test framework, once fix (b) made the editor fit the card. The row that holds them was grouped for accessibility (`.accessibilityElement(children: .contain)`, added Oct 19 with the Delete button), so a touch at a button found the row.
- **Fix (your pick, "Apply if tests pass"):** the grouping is gone (`TaskRowCard.swift`, `editGoalButtons`). VoiceOver still reads Delete Task, Cancel and Save Goal in that order. The tests that couldn't tap Save Goal now pass, and so does the full UI suite.

### On your phone: opening a goal card crashed (Nov 27 evening): fixed
- **What happened:** opening any card with a goal closed the app. The crash log showed the main thread's stack overflowing while iOS worked out the type of a goal's steps row, which fix 3 had nested deeper. A phone gives the main thread 1 MB of stack and a simulator 8 MB, so every test passed in simulators.
- **Fix:** the typed-amount layouts sit behind `AnyView` (`TaskRowCard.swift`, `goalSteps` and `stepsRow`), which splits the type into smaller pieces. You confirmed "cards open fine now" on the Debug build.
- **Now on your phone:** a Release build with every fix (installed Nov 28, 06:12).

### The code review of the fixes (Nov 28)
`/code-review` found 14 issues in the fixes. Tests: `CodeReview12FixTests` (11).
- **1–4, week-start switches:** all four reproduced. That was the third round of fixes there, so you set the rule ("Patch all four, add one rule"):
  - a switch never changes what a past week finished; a Day goal's done state is decided last, for this week and later;
  - only a task's own original moves with its date; a carried or repeating copy stays in its week;
  - a moved task's amounts keep their dates.
- **Also fixed, your pick:**
  - **5:** someone updating from 1.1.1 keeps 1.1.1's Auto step on Week goals ("Read 300 pages" stays +43, "Water glasses" +2). Their editor shows it as a typed Step.
  - **6:** Last Week opens once after the clock is set ahead and back.
  - **7:** a reminder says "is due tomorrow" only for a bill (a monthly date, not a repeating copy or a goal). Other dates say "expires tomorrow", and only a bill is marked late when unpaid.
  - **8:** changing a goal's unit converts its amounts from days outside the week too.
  - **9:** if the first load after the update fails, the update's one-time steps wait for a load that works.
  - **10:** at the largest text size, a long amount shrinks further (to 30%) to stay on the card.
  - **14:** Last Week's Done says "Nothing checked off; Goals has how far each one got" when goals or limits got partway.
- **Left for 1.3:** 11, keeping a goal's amounts by date only (too big for 1.2), and 12–13, two small cleanups.

### Regression check, after every fix (Nov 28)
- **Unit tests:** 609 of 609 pass.
- **The full UI suite:** 149 tests: 145 pass, 4 are skipped as before, 0 fail.
- **The reviewers' tests, re-run in a fresh copy of the fixed code:**
  - **Everyday:** 10 of 10 pass.
  - **Edge:** 9 of 9 pass. The time-zone test failed at first because it's Sunday in Kiritimati today, the week's last day. "Call mom tomorrow" went into next week and the app went with it, as designed, so the test tapped next week's goal. The test now comes back to this week. It passes, and the glass stays on its day after the "trip".
  - **Settings:** 5 of 5 pass, including a switch on a Sunday and back with a Day goal, and Last Week not reopening.
  - **The code reviewer's, update reviewer's and regression reviewer's unit tests:** 20 of 20 pass. One regression test expected a past week's Day goal to count a day a switch brought in. Under your rule (past weeks keep what they finished) it doesn't, so I changed the test.
  - **Accessibility:** 9 of 12 pass. 12, 14 and 15 fail as expected, since they're open. The tests the Save Goal problem broke now pass. One test stalled while the full suite ran beside it, and passed when run alone.
  - **iPad 11-inch:** 6 of 8 pass. 18 and 19 fail as expected, since they're open.
  - **The regression reviewer's screen tests:** 9 of 9 pass. Its scroll helper stopped while "Edit goal" was still under the see-through header, so I fixed the helper.
- **Baseline (the Nov 15 review's tests):** 57 pass, 39 fail and 6 are skipped, with no new failures (run Nov 27, after the first fixes; not re-run after the code review's).
- **The update check, at the data level (re-run after the code review's fixes):** nothing lost. The + amounts and card order match 1.1.1, "Water glasses" included.

### Your phone check (Nov 28 morning)
You tried the checklist on the Release build. What you found, and what changed (tests: `PhoneCheck1128Tests`, 8; `PhoneCheck1128UITests`, 3):
- **A task gone into next week had a puzzling note:** "here, as Monday had gone by". It now says what was added and where: "Added Clean sink · one-time · Week of Nov 30". This applies to Smart Add and to Return. The pop-up still says why.
- **Renaming had no visible way to finish.** A filled ✓ ("Save Name") now sits at the end of the line while you rename a task, sub-task or item. Return, Done and a tap elsewhere still save too.
- **In next week, + on a Day goal did nothing visible.** The amount went in with no day, so no dot showed it. A Day goal in a week that hasn't started now takes no amount. Tapping +, a dot or the typed amount's + shows "This week hasn't started yet" under the dots for 3 seconds. Week goals there still take amounts, as before.
- **A bug: − on a day picked from a Day limit's dots, past that day's zero, took time from the next day.** − on a Day goal or limit now takes back only from its own day (today, or the one picked), and dims at that day's zero. A Week goal's − still takes from the week's total. One older test expected the old way and was changed.
- **The trash's opening was "too linear".** Swiping on, it stretches up to 15% wider, then springs back to its width. If you let go before it's fully out, it shoots out to 115% and settles. With Reduce Motion on, it just opens.
- **"Pay rent 310 copeland first of every month" became a carry-over goal of 310.** There were three causes:
  - Apple Intelligence took the street number for an amount. A bill is now never a goal, from the model or the rules.
  - "first" in words wasn't read as a day of the month. Now "first" through "thirty-first" before "of every/each/the month" is read.
  - The typo fixer could change "copeland" to "cropland", "cope-land" or "Copland". A word is now corrected only when it's one letter off, or two from a day or date word, and never into a split or a name. This also ends the on-and-off failures of the "wensday" test.

  The result is "Pay rent 310 copeland", offered as a monthly date on the 1st. Tests: `PhoneCheckSmartAddRentTests` and `addressNumberInABill`.
- **The "This week hasn't started yet" note is centered under the dots.**
- **"Swipe right across a task while reading"** was my bad wording. It means: does a sideways swipe on a task row, out of habit from another app, take you to last week by surprise?

### One window on iPad (Nov 28 afternoon): finding 20, fixed
Your pick. Tasquel now has one window: `Tasquel/Info.plist` sets `UIApplicationSupportsMultipleScenes` to NO, so the home screen icon's menu has no New Window or Show All Windows. Two windows had shared the week shown, the keyboard's Done, an open trash and the drop-down. Windowed apps, Split View and Stage Manager resizing still work.
- **How:** with Xcode's generated scene manifest on, its `true` overrode the file's NO in the built app. So `INFOPLIST_KEY_UIApplicationSceneManifest_Generation` is now NO, and Info.plist holds the whole manifest (that key and the empty scene configurations Xcode generated). The built app's Info.plist differs from before only in that key. The calendar purpose string, orientations, `ITSAppUsesNonExemptEncryption` and the alternate icon are unchanged. The synchronized `Tasquel` folder leaves the file out of the app's resources, as Xcode's Info tab does.
- **Tests:** `OneWindowUITests` (iPad) fails with the old setting ("New Window", "Show All Windows") and passes with the new one. The narrow-window test (`ReviewIPadWindowUITests.testNarrowWindow`, now switching the simulator to Windowed Apps first) resizes the window to 375 points and back. At that width the drop-down fits and the trash is a fifth of the window. The Tasquel mark stays clear of the window controls. Unit tests: 623 of 623.
- **The full UI suite on iPads** (153 tests; it's written for the iPhone, where it passes): 13-inch 119 passed, 31 failed, 3 skipped; 11-inch 128 passed, 22 failed, 3 skipped. Each failing test was re-run on the commit before (cd3173e, multiple windows on), on the same simulator. All fail there too, except the two Seasonal dark-switch tests, which pass when run alone (the known simulator trap). Most are the iPhone layout the tests expect: cards side by side, the keyboard's toolbar. Rotation, the keyboard on rotating and the bottom bar pass on both iPads. One failure is a real crash, below.
- **New, found by this run (not from the one-window change): Help and What's New crash from Settings on the 11-inch iPad.** In portrait, opening How to Use Tasquel or What's New in 1.2 from Settings ends the app: a UIKit focus assertion, `parentEnvironment != nil` (`_UIFocusContainerGuideFallbackItemsContainer`). It also crashes on turning to portrait with Help open, on any date, in a Release build, and on a fresh simulator. The 13-inch is fine. It's new in 1.2: 1.1.1 opens both on the same simulator. Bisected to 778b1e8, the first 1.2 code commit; the cause within it is still being narrowed. Waiting on your call before any fix.
- **The two-window review tests** (Nov 10, Nov 15, and `testTwoWindowsKeepTheirOwnWeek` from this review) now skip, saying why.

### The 11-inch iPad crash (Nov 28 evening): fixed
Your pick: move the switch.
- **Cause:** the Sort Checked Items switch, added in 778b1e8, sat in Settings ▸ Categories beside the sort menu. Taking it out stopped the crash. Turning off its keyboard focus (`.focusable(false)`) didn't help; its own section did.
- **Fix:** Sort Checked Items now has its own section just below Categories, with its explanation ("Checked items in lists and sub-tasks move below the rest.") as that section's footer. Categories' footer no longer mentions it. Retro's Settings, a different layout, is unchanged and opens Help fine.
- **Tests:** `SettingsSheetsUITests` opens How to Use Tasquel, What's New and the Welcome Tour from Settings, turns the iPad upright with Help open, and opens Help from Retro's Settings. The first four fail on the 11-inch before the fix (the app ends) and pass after it, on the 11-inch and 13-inch, with no crash reports. The Retro one, added with the fix as a guard, passes on the 11-inch. The older Help and What's New tests pass on both iPads too. Full suites with the fix: unit tests 623 of 623 pass. The iPhone UI suite (iPhone 17 Pro) has no failures. On the 11-inch iPad, the 18 that fail all failed before the fix too (the iPhone-layout ones above); the older Help and What's New tests now pass there. One test froze per device under load (Choose Emoji after a rename on the iPhone, fast typing after Return on the iPad), and each passes twice when run alone.

### Still open
- 9, 11, 12, 14–19, 21 and 23 from the review.
- F3.
- The "+50" step pill, cut at the largest text size (since before 1.2).
- The code review's 11–13.

These are on the 1.3 list in `docs/plans/2026-11-17-release-1.2.md`. Finding 21 belongs in the privacy policy's wording before you submit.

## Files
- Reports: `reports/` (one per reviewer). Briefs: `briefs/`. The plan: `plan.md`. Verification: `verification-notes.md`.
- Tests: `tests/<role>/` (every reviewer's test files; the update reviewer's scripts and data drivers in `tests/Update/`).
- Evidence: `evidence/` (shrunk screenshots, named `<role>-<shot>.png`).
- App Store text: `submission-notes.md`.
