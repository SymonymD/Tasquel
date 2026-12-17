#!/usr/bin/env python3
"""Fill the /applereview brief template once per reviewer for Tasquel 1.3 (2026-12-16)."""
import re, pathlib

SKILL = pathlib.Path("/Users/johnfentner/.claude/skills/applereview/references")
W = pathlib.Path("/Volumes/T7/Scratch/applereview-2026-12-16")
REAL = "/Volumes/T7/Design/JB Portfolio/SYMONYM/Tasquel/Tasquel"
DIFF = W / "changes-since-1.2.diff"

template = (SKILL / "reviewer-brief.md").read_text().split("\n---\n", 1)[1].lstrip()
roles_md = (SKILL / "roles.md").read_text()

def role_text(heading):
    m = re.search(r"^## " + re.escape(heading) + r"\n(.*?)(?=^## |\Z)", roles_md, re.S | re.M)
    return m.group(1).strip().rstrip("-").strip()

def setup(tag):
    vals = {}
    for line in (W / f"setup-{tag}.txt").read_text().splitlines():
        if "=" in line:
            k, v = line.split("=", 1)
            vals[k] = v
    return vals

WHAT_CHANGED = f"""The full diff since the live version (1.2, build 16, branch `release-1.2`) is `{DIFF}` (your copy has no git history; 73 app files, about +15,700 / −2,450 lines). The user-facing list is `Tasquel/WhatsNew.swift` in your copy, and every rule is in CLAUDE.md. In a user's words:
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

Saved data changed: new task fields `timeOfDay`, `alertMinutesBefore`, `alertAt`, `remindersOff`, `dateIsDay`, `dayBeforeDate`, `checkNumber`, `dateRepeatWeek`, `dateRepeatShows`, `asksHideUntil`, `givesWayIn`, `skipsDates`; week fields `ownNames`, `skippedTasks`, `missedDates`, `skippedDates`; settings `expiryReminderDaysBefore`, `expiryReminderTime`; new `DateRepeat` kinds (`monthlyWeekday`, `everyDays`, `everyMonths`) that 1.2 reads as none. Data saved by 1.2 has none of them."""

APP_SUMMARY = """Tasquel is a weekly checklist for iPhone and iPad (iOS 26). Each week holds categories, shown as cards in a grid (two columns on iPhone, four on iPad); a card opens to show its tasks (on iPad half the width). Tasks have a type (checkbox, goal with a target, or list with items) and a mode (Carry Over: moves to next week until done; Repeating: every week; One-Time: never carries), and optionally a day, a date, a time and a reminder. Weeks page by swiping sideways or with the week selector in the bottom bar; past weeks are view only; future weeks are previews until edited and follow the week before. The day strip under the week's title opens the week's drop-down. There's Smart Add (Apple Intelligence reads a typed task; rules correct it; the rules alone without it), calendar events, themes (System, Light, Dark, Retro with colors, Seasonal), Settings, Help, What's New, a welcome tour. iPhone is portrait only; iPad turns every way. Everything is stored on the device.

**Today is Wednesday, 2026-12-16.** Weeks start on Monday by default, so this is the week of Dec 14: Monday and Tuesday have gone by. December's holiday mark shows in real-data launches; Christmas week is Dec 21–27 (`-demoToday 2026-12-23` with throwaway data, or `-demoRaccoon`, shows its raccoon). `-demoToday yyyy-MM-dd` moves the app's clock with any throwaway data, so a test can come back days or weeks later (`-isolatedDataID` keeps the data between launches). **Pin every test's date with `-demoToday`** so it still passes when re-run on another day."""

def spec_files(copy):
    return (f"`{copy}/CLAUDE.md` (the full spec: read \"Key behaviors\", \"UI Patterns\" and the **New task field** section, plus everything about your area; it's long and dense), "
            f"`{copy}/Tasquel/HelpSheet.swift` (the in-app Help, which is what users are told) and `{copy}/Tasquel/WhatsNew.swift` (what updaters are told is new). "
            f"The 1.3 plan is `{copy}/docs/plans/2026-11-29-release-1.3.md`.")

NEVER_TAP = """  - **Settings ▸ Feature Ideas ▸ Send Anonymously** (in Retro: "> Send"). It posts to the live survey server (`https://jbfentner.com/tasquel/survey`). Ticking boxes and typing a comment are fine; never send.
  - **A task's or item's link button** ("Open link …", the purple ring after a name) and a **cancel link** button: they open real websites. Holding a link button for its menu (Copy, Edit, Remove Link) is fine.
  - **Settings ▸ Rate Tasquel and Share Tasquel** (they open the App Store or a share sheet to real accounts).
  - **Adding links without throwaway data:** launched without `-isolatedData`, `-isolatedDataID` or `-demoData`, a task named for its link's site asks that site for its page name over the network. Add links only with throwaway data (`-fakeLinkNames`), or not at all.
  - Support and Privacy open live website pages: reading is fine, never submit anything.
  - No StoreKit or mail. EventKit only reads (prefer `-fakeCalendar`). Notification prompts are fine to answer in your own simulator."""

SIM_LIMITS = """- **Simulator limits:** Apple Intelligence isn't in the simulator: Smart Add there is the rules alone (`-smartAddRules` makes ✨ use them with a 2 s pause); real model wording is a phone check. NaturalLanguage's word model is missing on the iOS 26.3 simulator, so the goal rule's verb test falls back to "an amount of effort alone" there (CLAUDE.md, ActionWords). Haptics can't be felt. Your simulators run iOS 26.3; the user's phone runs iOS 27.2 (the 27.2 simulator stalls on its keyboard in UI tests, which is why you're on 26.3). Notifications: `-demoToday` moves only the app's clock, so an alert can't be made to fire; check what would be scheduled through the app's state in a unit test (`store.timeAlerts`, `expiryReminders`), and the rows' bells and times on screen. Animations (the bar's ✨ growing, the options panel sliding up, the swipe's trash, the drop-down's reveal) can't be seen by XCUITest: record the simulator and look at frames if needed. A Debug simulator has a phone's 1 MB main-thread stack (`PhoneStack`): a crash in `swift_getTypeByMangledName` or "stack guard region" is a real phone crash, report it as Rejection risk.
- **Throwaway data turns some things off on purpose:** with `-isolatedData`, `-isolatedDataID` or `-demoData` there's no "Today" pulse, no opening card wiggle, no turkey or raccoon (unless `-demoRaccoon`), no Last Week opening by itself (unless `-demoRollUp`), no page-name lookups, no notification permission prompt, no rating request. To check those, launch without those flags (your simulator is fresh, so nothing real is at risk; but see the never-tap list) and reset with `xcrun simctl uninstall <UDID> com.symonym.Tasquel`."""

LAUNCH_ARGS = """Debug builds only:
- `-isolatedData`: throwaway storage, fresh on every launch, onboarding first. `launchFresh` (in `TasquelUITests/GoalUITests.swift`) taps through onboarding.
- `-isolatedDataID <name>`: the same throwaway storage across launches. **Use it for relaunch checks.** Open cards aren't remembered across launches (by design).
- `-demoData`: throwaway storage, no onboarding, the current week filled with sample tasks. `-demoAppearance <system|light|dark|retro|seasonal>`, `-demoFirstCard <name>`, `-demoDaysAndPins`, `-demoGoalsAndLinks`, `-demoOpenCards`, `-demoLastWeek`, `-demoCalendarDates`.
- `-demoToday yyyy-MM-dd`: that day is today by the app's clock, with any throwaway data.
- `-demoRollUp`: Last Week opens by itself on the first open in a new week even with throwaway data.
- `-fakeCalendar`: sample calendar events. `-fakeLinkNames`: page names made up, no network.
- `-smartAddRules`, `-smartAddDelay <s>`: ✨ Smart Add with the rules only.
- `-uiState rest|focused|typing:<words>|optionsOpen:<words>|optionsReminder:<words>|optionsTime:<words>|editingTask|taskOptions|taskReminder|barLight:<words>`: opens with the new task field in that state (see `Tasquel/DebugUIState.swift`). `-slowMotion <n>` slows the bar's and panel's moves.
- `-demoWhatsNew`: the header's What's New pill as if just updated. `-demoRaccoon`, `-demoHoliday <…>`, `-demoSeason <…>`. `-reviewPromptAlways`: the rating request with throwaway data.

Useful in the UI tests: `app.addTaskField` (`TasquelUITests/AddTaskField.swift`) opens a card's Add Task field. Closed cards are buttons labeled "Open <Card>, …". A task's options button is "Task options: <Type>, <Mode>". Checkboxes are "Complete <title>" / "Mark <title> incomplete". The day strip is the button "Week days". Read `TasquelUITests/NewTaskFieldUITests.swift`, `SmartAddUITests.swift`, `TimeAlertUITests.swift`, `Release13UITests.swift` and `WeekPanelUITests.swift` for patterns before writing your own (292 UI tests all passed on iOS 26.3 today). Controls near the bottom of a card can sit under the floating bottom bar: scroll first."""

ALREADY_KNOWN = """- **The version is 1.3 (17).** Everything since 1.2 is on `release-1.3`; this week's new task field and today's logic test fixes are uncommitted in the real project (your copy has them).
- **By design** (the developer's decisions; report only if it's broken, not because it's surprising): goals have no time or reminder (days tasks keep theirs); a pick in the type and mode button lasts one task; Return adds the rules' reading, Checkbox picked adds as typed; pasted lines go in as typed; a day gone by stays in this week, dated next week's day, unless One-Time is picked; "tomorrow" on a Sunday goes into next week; paying, sending or buying an amount is a plain task with the amount in its name ("Buy 3 lemons"), while doing an amount of effort is a goal ("Read 90 pages"); a deadline goal stays in this week until its date; a repeating list keeps its checks; card order never changes week to week; deleting a task doesn't ask (Undo); no full-swipe delete; the add row's options are a panel in the keyboard's place on iPhone, a popover on iPad; Every Week dates on a Repeating task follow its day.
- **Known and open:** 8 old persona logic checks (data-layer edge cases, not screen); on an iPhone SE at accessibility text sizes about 10 older large-text UI tests fail (layouts tight at the largest sizes); the SE's week arrows are under 44pt at the largest sizes; Saved Categories' name field cuts long names at the largest size; the type and mode popup for a task needed a ladder of layouts to stay under the phone's stack (keep an eye on new nesting).
- **Planned later (don't report as missing):** a widget, sharing, streaks, a Today view, daily reminders for goals, Spanish."""

IN_APP = {
"Everyday": """In this app, the journeys to run end to end (pin dates with `-demoToday`, start on 2026-12-16):
- **The new task field, hardest:** open a card, tap Add Task; type plain words, a goal ("run 5 miles a week", "Read 90 pages"), a days task ("study every weeknight at 9pm"), a list ("Packing list"), a date ("dentist dec 22 3pm"), a day gone by ("call mom monday"), a bill ("pay electric bill dec 29"); watch the type and mode button and ✨ change as you type; Return; ✨; the options panel (change type, mode, day, date, time, reminder, then its Add Task); Checkbox picked then Return; paste several lines; Done; tap outside the field. After each add: where did the task go, is the Smart Add card's promise what was added, did the keyboard, bar and panel go away cleanly, is the next add back to defaults.
- **Reminders:** a time and alert on a checkbox, a days task, a dated task; Custom…; the Reminder switch off and on; Settings ▸ Reminders; a goal shows no Time.
- **Swipes:** Move, Uncheck All, Skip with its countdown and Bring Back from the drop-down's Skipped; delete and Undo.
- **Search** from the header and the drop-down; Go to a task in a later week.
- **Days later** (`-isolatedDataID`, then `-demoToday` a few days and weeks on, `-demoRollUp`): carry-overs, late dates, repeats' next ones, Last Week's groups (Bring, Drop, Go, missed dates).
- After every step, check the rest of the screen: the drop-down, the closed card's line, Last Week, the week after.""",
"Settings": """In this app: every appearance (System, Light, Dark, Retro and each Retro color, Seasonal with each `-demoSeason`, in light and dark) on 1.3's new parts: **the new task field's bar and options panel** (`-uiState optionsOpen:…`, `barLight:…`), the Reminder · Weekly · Time row and its pages, the Reminder switch, search results, Skip's countdown and the Skipped group, Move's card list, Uncheck All, the date calendar's Repeat menu and Hide Until, the "Hide until the week of …?" question, cancel link buttons, Help's pictures and search, the App Icon carousel, What's New 1.3 (`-demoWhatsNew`), December's holiday mark and the raccoon. Settings ▸ Week (Sunday/Monday start) with Every Week dates, skips, days tasks and reminders. Settings ▸ Reminders (days before, time, notifications off message). Feature Ideas (open, tick, type; **never send**). Help: is everything 1.3 added described, and does it match what the app does?""",
"IPad": """In this app: the **new task field on iPad** (its options are a popover, not a panel; a hardware keyboard: Return, Escape, Tab; the floating keyboard; Smart Add's card), in both orientations, Split View and Slide Over widths; the four-column grid with half-width open cards (open and close cards in each column, several open at once, rotate); the type and mode popup and the date calendar from rows at the top, middle and bottom with and without the keyboard; the Reminder page (Custom… date and time); search in the drop-down; swipes (Move, Skip, Uncheck All, delete) with a trackpad and with touch; drag a task by its handle across a long card; the App Icon carousel; Help's search.""",
"Access": """In this app: VoiceOver on **the new task field** (the bar's type and mode button: label and value say what the words will be?; ✨ Smart Add's state; Done; the options panel's rows and its Add Task; the Smart Add card), the Reminder · Weekly · Time row (a dimmed Reminder says why), the Reminder switch, the time and alert pages; search (field, results, Go); Skip's countdown and Bring Back; Move's card list; Uncheck All as an action; swipe actions as VoiceOver actions on every row; the App Icon carousel. Contrast: the bar on the keyboard in every look, the lit ✨, orange passed times, the options panel, Help's pictures. Reduce Motion: the bar's ✨ growth, the panel sliding up. Largest text sizes: the bar and panel (does Add Task stay reachable?), the Reminder page, search results, the type and mode popup (a ladder of layouts). Voice Control: "tap Add Task", "tap Done".""",
"Edge": """In this app: **time and dates** — reminders across a DST change (Mar 14 2027 in New York) and in time zones (`Pacific/Kiritimati`, `Pacific/Pago_Pago`): does a 9 PM alert come at 9 PM?; Every Week, every N days, two a month and the first Saturday of the month across month and year ends (Dec 28 → Jan 4); skips across a week-start switch; a day typed on a Sunday ("monday", "tomorrow"); a days task set up mid-week; missed dates after a three-week gap. **The new task field on the SE:** long words in the field, the bar with ✨ lit and grown, the options panel with the keyboard's height (does everything fit? can Add Task be reached?), at large text sizes; pasted text with many lines and links; emoji and right-to-left text; 100 tasks in a card, then add at the top.""",
"Code": f"""In this app: read the diff since 1.2 first (`{DIFF}`), especially the new and largely rewritten parts: `AddRowAccessory.swift`, `SmartAddReading.swift`, `ActionWords.swift`, `TaskRowCard.swift` (`AddTaskRowCard`, `smartAdd(rulesOnly:)`, `finishSmartAdd`), `TaskOptionsPicker.swift`, `ParsedTask.swift` (`placingParsedTask`, `goalByWhen`, `weekdayWords`), `TypedDate.swift`, `ChecklistStore.swift` (reminders: `timeAlerts`, `expiryReminders`, `alertMoment`, snoozes; `skipDate`, `bringBack…`, `moveTask`, `uncheckAll`, `search`, `placeNextDates`, missed dates), `TaskNotifications.swift` (Mark Done and snoozes from a notification: which week does it act on?), `Models.swift` (the new fields' lenient decoding; `DateRepeat`), `PhoneStack.swift` and `DebugUIState.swift` (Debug only: are they truly out of a Release build?). Check that nothing new goes online (only the survey and link page names), that notifications are requested only on use, that the rating request follows App Review 5.6.1, and the privacy manifest. Regex catastrophes in the new word rules. The App Review checklist is `/Users/johnfentner/.claude/skills/applereview/references/app-review-checklist.md`. Unit tests are Swift Testing in `TasquelTests/` (1,392 run; 8 known persona checks fail); add yours as `TasquelTests/ReviewCode*.swift` (`TestClock` and `makeIsolatedStore` show how) and run only them with `-only-testing:TasquelTests/<YourSuite>` on your simulator. Don't run the UI suite.""",
"Update": """In this app: the live version is 1.2 (16), branch `release-1.2`. Saved data is `Documents/checklist.json` and `Documents/settings.json` in the app's data container, plus UserDefaults. A fresh simulator shows onboarding on the first launch without `-isolatedData`; go through it (`launchFresh` in the old copy's `TasquelUITests/GoalUITests.swift`). **Don't add links in real-data launches** (page-name lookups go online). In 1.2, create: every type and mode, sub-tasks, lists with checked items (repeating), Week and Day goals with progress and limits, days, dates this week, next week and months away, a date gone by (ran out), repeats (every 2 weeks, every month on the 31st, every year, an unpaid bill going late), Hide Until where 1.2 has it, pins, duplicates, a Just this week card, edits in next week, a deleted card, Retro or Seasonal, Sunday start in one run. Then in 1.3: everything kept and meaning the same; no task gains a time, an alert, a skip or "late"; repeats' next dates where 1.2 would put them; Last Week; What's New 1.3 for the updater; Settings ▸ Reminders' defaults (the day before, 9 AM). Then use 1.3's new things on old data (a time and reminder, Skip, Move, Uncheck All, a day gone by) and relaunch. Also check the other way: 1.3's data opened by 1.2 (a user restoring an older backup): does 1.2 load it, or show its load-error screen? (Say which; reading unknown repeats as none is expected.)"""
}

ROLES = [
    ("Everyday", "Everyday flows"),
    ("Settings", "Settings and themes"),
    ("IPad", "iPad"),
    ("Access", "Accessibility"),
    ("Edge", "Edge cases and small screens"),
    ("Code", "Code review"),
    ("Update", "Update from the live version"),
]

for tag, heading in ROLES:
    s = setup(tag)
    copy, derived, shots = s["COPY"], s["DERIVED"], s["SHOTS"]
    sims = [v for k, v in s.items() if k.startswith("SIM_")]
    sim_text = ", ".join(f"`{u}` ({name})" for u, name in (x.split("|", 1) for x in sims))
    section = role_text(heading)
    if tag == "Update":
        section = (section.replace("{{OLD_REF}}", "release-1.2 (8fd396f, 1.2 build 16)")
                          .replace("{{OLD_COPY}}", s["OLD_COPY"])
                          .replace("{{OLD_DERIVED}}", s["OLD_DERIVED"])
                          .replace("{{COPY}}", copy)
                          .replace("{{SHOTS}}", shots))
    section = "\n\n" + section + "\n\n" + IN_APP[tag]
    filled = template
    repl = {
        "APP_NAME": "Tasquel", "VERSION": "1.3", "TEAM_SIZE": "seven",
        "ROLE_NAME": heading, "ROLE_SECTION": section,
        "WHAT_CHANGED": WHAT_CHANGED, "FOCUS_LINE": "",
        "APP_SUMMARY": APP_SUMMARY, "SPEC_FILES": spec_files(copy),
        "COPY": copy, "DERIVED": derived, "SHOTS": shots, "SIMULATORS": sim_text,
        "REAL_PROJECT": REAL, "NEVER_TAP": NEVER_TAP, "SIMULATOR_LIMITS": SIM_LIMITS,
        "UITEST_FOLDER": "TasquelUITests", "ROLE_TAG": tag,
        "PROJECT_FLAG": "-project Tasquel.xcodeproj", "SCHEME": "Tasquel",
        "UITEST_TARGET": "TasquelUITests", "LAUNCH_ARGS": LAUNCH_ARGS,
        "TIPS_PATH": str(SKILL / "simulator-tips.md"), "ALREADY_KNOWN": ALREADY_KNOWN,
    }
    for k, v in repl.items():
        filled = filled.replace("{{" + k + "}}", v)
    left = re.findall(r"\{\{[A-Z_]+\}\}", filled)
    assert not left, (tag, left)
    out = W / tag / "brief.md"
    out.write_text(filled)
    print(tag, len(filled.split()), "words ->", out)
