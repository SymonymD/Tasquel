## Settings and themes review: Tasquel 1.3 (17), iPhone 17 Pro Max simulator, iOS 26.3

I found no crashes, hangs or broken settings. I found three real problems, all about the wrong words: the Undo note, Help and What's New each describe something different from what the app does. Each one was reproduced twice (runs r4 and r5).

### Findings

**1. The "Added …" note says "one-time" for a task that was added as Carry Over (Major)**
- **Device and settings:** Light look, `-demoData -demoToday 2026-12-16`, Errands card.
- **Steps:** Tap Add Task, type "Call Bob monday" on a Wednesday, press Return.
- **Expected:** The card under the field says "Call Bob · carry over · on Next Mon", and the note should say the same thing.
- **Actual:** The task is added correctly: Carry Over, dated Mon Dec 21, staying in this week (its options button reads "Task options: Checkbox, Carry Over"). But the Undo note under it says "Added Call Bob · one-time · set up from your words". So the card and the note contradict each other about the same task, seconds apart.
- **Evidence:** `shots/goneby-card-typing.png`, `shots/goneby-note.png`; test `testAddedNoteMatchesModeForGoneByDay` (fails on the note).
- **Likely cause:** The note's summary is built from the parsed reading (`TaskRowCard.swift:5789`, `describe(parsed)` at 5833). Today's rule 4a then changes the mode to Carry Over afterwards, inside `placingParsedTask` (`ParsedTask.swift:~197-201`). The note never sees that change.
- **Fix:** Build the note and the VoiceOver announcement from the task as it was actually placed, or have `placeParsedTask` return the final mode.

**2. Help says a day that has gone by sends the task into next week; since fix 4a it stays in this week (Major)**
- **Steps:** Settings, then How to Use Tasquel, then search "gone by". Compare with finding 1, where the task stays here.
- **Actual:** Two entries still describe the old rule:
  - Q&A "How do I plan next week?" says "give a new task a day that has already gone by this week: it goes into next week, on that day".
  - Dates "A Task's Day" says "A new task given a day gone by goes into next week".
- **Also stale:** Q&A "Is a date a deadline?" always says "A reminder comes at 9 AM the day before", and Dates says "the day before". Settings ▸ Reminders now lets people change both the day and the time.
- **Evidence:** `shots/goneby-1-help.png`, `shots/goneby-0-added.png`; test `testHelpMatchesGoneByDayRule` (finds 2 stale lines).
- **Cause:** Text at `HelpSheet.swift:29`, `:31` and the "A Task's Day" entry (Dates section, about line 88).
- **Fix:** Rewrite these to say "stays in this week, dated next week's day (pick One-Time to send it to next week)". Say "before its date, as set in Settings ▸ Reminders" rather than a fixed 9 AM.

**3. What's New 1.3 describes the old task field ("the button beside Add Task") (Minor)**
- **Device and settings:** Every appearance, `-demoWhatsNew`.
- **Actual:** The first item says "the button beside Add Task shows what it will be". The type and mode button now sits in the middle of the bar on the keyboard, and ✨ Smart Add isn't mentioned. Updaters are pointed at a button that isn't where they're told.
- **Evidence:** `shots/whatsnew-*-1.png`; test `testWhatsNewDescribesTheBar`.
- **Cause:** `WhatsNew.swift:23`.
- **Fix:** Something like: "…the button in the middle of the bar over the keyboard shows what it will be; ✨ Smart Add beside it reads the words more fully."

**4. Searching Help for "search" finds nothing (Minor)**
- **Steps:** Help, then the magnifying glass, then type "search".
- **Actual:** "Nothing in Help mentions 'search'". The 1.3 Search entry ("How do I find a task?") only says "magnifying glass" and "find". Separately, no Help entry describes the 1.3 App Icon picker; only What's New does.
- **Evidence:** `shots/help-search-search.png`; test `testHelpSearchFinds13Features` (fails only on "search").
- **Cause:** `HelpSheet.swift:37` has no word "search". `HelpSearch` matches plain words only, with no synonyms.
- **Fix:** Add "Search" to that entry's title or text. Add a short "App Icon" entry, for example under Weeks next to Seasonal Look.

**5. Help's Smart Add example "Chen 2 pies" reads as a typo (Polish)**
- **Where:** `HelpSheet.swift:64`.
- **Fix:** Use an example like "Bake 2 pies".

### Checked and fine
- **Every appearance on the options panel and the bar:** System, Light, Dark, Retro, and Seasonal in all four seasons, each in light and dark. Text is readable, controls keep their style, and there's no developer text. Screenshots are `panel-*` and `bar-*`. I didn't re-check the Done and Smart Add contrast another reviewer already reported.
- **All six Retro colors:** Settings, the bar with a dark keyboard, and the panel (`retro-<Color>-*.png`).
- **Reminder and Time pages of the panel** in system dark, Retro, Light and Seasonal winter dark.
- **Settings top to bottom in every look:** row fills, tints and the App Icon carousel (`settings-*`).
- **Version:** About shows Version 1.3 and Build 17, matching the project's `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION`.
- **Phone switched to dark while the options panel is open:** the panel, bar and card follow at once, and go back to light.
- **Relaunch:** Dark look and Sunday week start survive it ("Week of Dec 13", strip starting on the 13th). Setting both back works.
- **Settings ▸ Reminders:** Date Reminders on shows Remind and At, off hides them. Picking "2 Days Before" works. The ? opens Help at Reminders.
- **What's New 1.3 and the header pill** in Light, Dark, Retro and Seasonal: the sheet looks right, Continue is visible, and all 11 items are there.
- **Help search** finds skip, move, uncheck, reminder, cancel, smart add, time and app icon.
- **Links:** Support, Privacy, Rate and Share point to the right URLs (checked in code, `SettingsSheet.swift:7-12`; not tapped).

### Test files
Everything is in `/Volumes/T7/Scratch/applereview-2026-12-16/Settings/project/TasquelUITests/ReviewSettingsTests.swift`.

| Finding or area | Test |
|---|---|
| Finding 1 | `testAddedNoteMatchesModeForGoneByDay` |
| Finding 2 | `testHelpMatchesGoneByDayRule` |
| Finding 3 | `testWhatsNewDescribesTheBar` |
| Finding 4 | `testHelpSearchFinds13Features` |
| Version 1.3 (17) | `testSettingsShowsProjectVersion` |
| Dark switch with the panel open | `testSystemDarkSwitchWhilePanelOpen` |
| Week start and look after relaunch | `testWeekStartAndAppearanceSurviveRelaunch` |
| Settings ▸ Reminders rows | `testRemindersRows` |

The screenshot sweeps are `testSweepOptionsPanelEveryAppearance`, `testSweepBarTypingEveryAppearance`, `testSweepSettingsEveryAppearance`, `testSweepWhatsNewAndHelp`, `testSweepRetroColors`, `testSweepReminderAndTimePages` and `testSweepRaccoon`.

To run them, use `shots/run.sh <log> <tests…>`, with `SCHEME=dark` and `xcrun simctl ui <udid> appearance dark` for the dark pass. A switch to dark from inside a test didn't take on this simulator. The run logs are `shots/r2.log` to `r6.log`.

### Not covered (out of time)
- Week start switched with Every Week dates, skips, days tasks and reminders already in place. Only the plain relaunch was tested.
- Changing App Icon choices (iOS's confirmation alert).
- Ticking and typing in Feature Ideas in each theme.
- Move's card list, Uncheck All, the Skipped group, the Repeat menu, Hide Until and cancel-link buttons in each look.
- The raccoon didn't show in my `-demoRaccoon` screenshots and I didn't follow up, so it's unchecked.

### To try on the phone
- Pick an App Icon, then switch theme with Match Theme: does iOS's alert appear only once, and does the home-screen icon change?
- Switch Control Center dark mode while the options panel is open: does the panel redraw without a flash?
- Seasonal look in dark mode at night: are the Add Task button and the "Picked by Smart Add" line easy to read?
- With notifications turned off in iOS Settings, open Settings ▸ Reminders: does the "Open Settings" row appear, and does it go to Tasquel's notification page?
- Retro Red and Purple on a bright day outdoors: are the small panel captions ("This week only") readable?
