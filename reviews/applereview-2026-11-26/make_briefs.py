#!/usr/bin/env python3
"""Fill the /applereview brief template once per reviewer for Tasquel 1.2 (2026-11-26)."""
import re, pathlib

SKILL = pathlib.Path("/Users/johnfentner/.claude/skills/applereview/references")
W = pathlib.Path("/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26")
REAL = "/Volumes/T7/Design/JB Portfolio/SYMONYM/Tasquel/Tasquel"
DIFF = W / "changes-since-1.1.1.diff"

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

WHAT_CHANGED = f"""The full diff since the live version (1.1.1) is `{DIFF}` (your copy has no git history; 32 app files, about +8,400 / −1,200 lines). The user-facing list is `Tasquel/WhatsNew.swift` in your copy. In a user's words:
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

Saved data changed: new task fields `link`, `keepsDuplicate`, `dateRepeat`, `dateRepeatDay`, `isPastDue`, `offeredDate`, `goalPeriod`, `goalDayProgress`, `goalWeekdays`, `goalOpenWeekdays`, `goalLimit`, `checksChangedHere`; an item's `link` and `keepsDuplicate`; settings.json `lastRollUpWeek`, `rollUpSince`, `sortsCheckedItems`. Data saved by 1.1.1 has none of them."""

APP_SUMMARY = """Tasquel is a weekly checklist for iPhone and iPad (iOS 26). Each week holds categories, shown as cards in a grid (two columns on iPhone, three or four on iPad); a card opens to full width to show its tasks. Tasks have a type (checkbox with sub-tasks, goal with a target and −/+ steps, or list with items) and a mode (Carry Over: moves to next week until done; Repeating: every week; One-Time: never carries), and optionally a day and a date. Weeks page by swiping sideways or with the arrows of the week selector in the bottom bar; past weeks are view only (a task's mode button there can bring it into this week); future weeks are previews until edited and follow the week before. There's Smart Add (Apple Intelligence reads a typed task; rules correct it), calendar events for the week, themes (System, Light, Dark, Retro with colors, Seasonal), Settings, Help, What's New, a welcome tour and onboarding. iPhone is portrait only; iPad turns every way. Everything is stored on the device.

**Today is Thursday, 2026-11-26: Thanksgiving Day in the US.** Weeks start on Monday by default (Settings ▸ Week), so this is the week of Nov 23: Monday–Wednesday have gone by, Friday–Sunday are ahead. A new task given a day already gone by goes into next week (by design). It's Thanksgiving week, so a launch with real data (no throwaway flags) shows the feathered mark and a turkey that runs out once per opening. Christmas week is Dec 21–27; `-demoToday 2026-12-23` (with throwaway data) or `-demoRaccoon` shows its raccoon. `-demoToday yyyy-MM-dd` moves the app's clock with any throwaway data, so a test can come back weeks later (`-isolatedDataID` keeps the data between launches)."""

def spec_files(copy):
    return (f"`{copy}/CLAUDE.md` (the full spec: read \"Key behaviors\" and \"UI Patterns\" plus everything about your area; it's long and dense), "
            f"`{copy}/Tasquel/HelpSheet.swift` (the in-app Help, which is what users are told) and `{copy}/Tasquel/WhatsNew.swift` (what updaters are told is new). "
            f"The 1.2 plan is `{copy}/docs/plans/2026-11-17-release-1.2.md`.")

NEVER_TAP = """  - **Settings ▸ Feature Ideas ▸ Send Anonymously** (in Retro: "> Send"). It posts to the live survey server (`https://jbfentner.com/tasquel/survey`). Ticking boxes and typing a comment are fine; never send.
  - **A task's or item's link button** ("Open link …", the purple ring after a name): it opens a real website or app. Holding it for its menu, Copy Link, Edit Link and Remove Link are fine.
  - **Adding links without throwaway data:** launched without `-isolatedData`, `-isolatedDataID` or `-demoData`, a task named for its link's site asks that site for its page name over the network. Add links only with throwaway data (it never goes online; `-fakeLinkNames` makes names up), or not at all in a real-data launch.
  - On the live website pages that Settings ▸ Support and Privacy open in Safari: reading is fine, but never submit anything there.
  - There's no StoreKit, mail or sharing. EventKit only reads (prefer `-fakeCalendar`). Notification permission prompts are fine to answer in your own simulator."""

SIM_LIMITS = """- **Simulator limits:** Apple Intelligence isn't in the simulator: test Smart Add with `-smartAddRules` (the rules the app applies after the model; real wording quality is a phone check). Haptics can't be felt. Your simulators run iOS 26.3; the user's phone runs iOS 27.2, which can differ in animation timing. Animations (the bar's house, the What's New pill, the turkey and raccoon, the edit-mode icons, the swipe's trash, the drop-down's reveal, checked items gliding) can't be seen by XCUITest: record the simulator (`xcrun simctl io <UDID> recordVideo`) and look at frames if you need to.
- **Throwaway data turns some things off on purpose:** with `-isolatedData`, `-isolatedDataID` or `-demoData` there's no "Today" pulse, no opening card wiggle, no turkey or raccoon (unless `-demoTurkey`/`-demoRaccoon`/`-allowTurkey`), no Last Week opening by itself (unless `-demoRollUp`), no page-name lookups, and no reminder scheduling or notification prompt, so XCUITest can settle. To check those, launch without those flags (your simulator is fresh, so nothing real is at risk; but see the never-tap list for links) and reset with `xcrun simctl uninstall <UDID> com.symonym.Tasquel`."""

LAUNCH_ARGS = """Debug builds only:
- `-isolatedData`: throwaway storage, fresh on every launch, onboarding first. `launchFresh` (in `TasquelUITests/GoalUITests.swift`) taps through onboarding.
- `-isolatedDataID <name>`: the same throwaway storage across launches. **Use it for relaunch checks.** Open cards aren't remembered across launches (by design), so open the card again after a relaunch.
- `-demoData`: throwaway storage, no onboarding, the current week filled with sample tasks. `-demoAppearance <system|light|dark|retro|seasonal>`, `-demoFirstCard <name>`, `-demoDaysAndPins` (days and pins in the sample).
- `-demoToday yyyy-MM-dd`: that day is today by the app's clock, with any throwaway data (so a test can come back a week or a month later with `-isolatedDataID`).
- `-demoRollUp`: Last Week opens by itself on the first open in a new week even with throwaway data.
- `-fakeCalendar`: sample calendar events. `-fakeLinkNames`: page names made up, no network.
- `-smartAddRules`: Smart Add without the model (2 s pause; `-smartAddDelay <seconds>` changes it).
- `-demoWhatsNew`: the header's What's New pill as if just updated. `-demoTurkey` / `-demoRaccoon` (`-demoRaccoonRun back|title|dash`): that character any day. `-demoHoliday <thanksgiving|holidaySeason|newYear>`: that holiday mark. `-demoSeason <spring|summer|fall|winter>`: that season for Seasonal (Seasonal otherwise follows the real date, not `-demoToday`).

Useful in the UI tests: `app.addTaskField` (`TasquelUITests/AddTaskField.swift`) taps a card's + and returns the Add task field. Closed cards are buttons labeled "Open <Card>, …". A task's options button is "Task options: <Type>, <Mode>". Checkboxes are "Complete <title>" / "Mark <title> incomplete". The day strip is the button "Week days" (it opens the drop-down). The group pickers are segmented controls: the drop-down's is "Week group", Last Week's "Last week group". The existing files in `TasquelUITests/` (WeekPanelUITests, ConflictsStudyUITests, SwipeToDeleteUITests, LinkUITests, GoalUITests, CheckedItemsUITests, PastWeekUITests and more) show many patterns; read one or two before writing your own. Controls near the bottom of a card can sit under the floating bottom bar: scroll before tapping (see the tips file)."""

ALREADY_KNOWN = """- **The version is 1.2 (15).** The website's privacy policy still says the survey is the only thing Tasquel sends; the page-name lookups for links contradict it, and the developer updates it before submitting. Known; don't report it (do report anything else about privacy).
- **Cosmetic, known:** on a closed card a goal's name can shrink to "…" beside a long amount ("1h 30m / 2h max today"); "Expiration" is still the word in the edit-mode calendar's VoiceOver label, Settings ▸ Reminders ▸ Expiration Reminders and Help's "Dates and Expiration", and VoiceOver says "expires in 9 days"; a day logged before a Day goal was set up can make "6/5 days"; once, after closing every card, the board stayed scrolled past its end.
- **Planned for 1.3 (don't report as missing):** Uncheck All for a list, moving tasks between cards, a time of day with a reminder, streaks, a Today view, deadlines that stay past their date (only an Every Month date stays, late).
- **By design** (the developer's decisions; report only if it's broken, not because it's surprising): a written date is only offered until Set Date; Set Date on a date weeks off makes the task One-Time and moves the screen to that week; a day word ("tomorrow", "Thursday") makes a task One-Time; Return reads a line only when it holds a day or a date (the ✨ reads everything); "next week" is a date (the week's end); picking a day takes a date away (one choice); Carry Over brings a list's unchecked items only; a missed repeating task isn't in Last Week; Last Week is worked out live from this week; a goal's ring isn't a button (+ and the dots log); a limit day with nothing logged isn't "kept"; pasted lines leave the last one in the field until Return; the add row keeps the last type picked; Add Category's ✓ after an add ends Edit; a new task for a weekday gone by goes into next week; a one-time task dated after its week moves to its date's week; a repeating list keeps its checks; deleting a task doesn't ask (Undo for 5 s); no full-swipe delete and no long-press menus except the link button's; open cards aren't remembered across launches; red dots before tasks on closed cards mean not done.
- **Earlier reviews, still open:** Match App Icon to Theme can fail silently; Settings ▸ Saved Categories' name field cuts long names at the largest text size.
- **iPhone SE at the largest text size:** the week arrows are under 44pt. Known.
- Flaky UI tests under load: `GoalUITests.testReorderTasksByHandle` (drag timing) and `testEditGoalFieldsFocusOnFirstTap`."""

IN_APP = {
"Everyday": """In this app, the journeys to run end to end:
- **A week of use:** a card with a checkbox (with sub-tasks), a Week goal, a Day goal (Pick Days), a limit, a list with items, and a repeating grocery list. Add with Return and with Smart Add (`-smartAddRules`): days, "next Thursday", "by Friday", a bill with a date, a goal with an amount. Check, log, swipe-delete and Undo. Then come back on later days and weeks with `-isolatedDataID` and `-demoToday` (and `-demoRollUp`): Last Week's groups, Bring, Drop and Go; the drop-down's groups (check off there, tap to go); ran-out dates; repeats (every 2 weeks, every month, an unpaid bill going late); the repeating list's checks; Day goals' dots and closed-card text.
- **Links** with throwaway data only: paste one, several, a link with words, into Add Task and Add Item; rename to edit the link; hold the button for its menu (never open a link).
- **Swipes:** swipe to show the trash, tap it, Undo; swipe right on a line; swipe while a name is being edited; scroll an open card that has swipeable rows.
- After every step, check the rest of the screen: the drop-down, the closed card's line, Last Week, the week after.""",
"Settings": """In this app: every appearance (System, Light, Dark, Retro and each Retro color, **Seasonal** with each `-demoSeason`, in light and dark) on 1.2's new parts: the week's drop-down and its groups, Last Week's sheet (groups, Go/Drop/Bring buttons, the summary line), Day goals' dots and the Today line, a limit's orange, the goal editor's Per, Days and Aim rows, the small + and typed amount, link buttons (purple rings) and the rename's link line, the offered date on a line ("Set Date ✕"), "late" and "ran out" marks, the swipe's red trash, faded next-date rows in later weeks, the What's New 1.2 sheet (`-demoWhatsNew`), the raccoon (`-demoRaccoon`) and holiday marks. Settings ▸ Categories ▸ Sort Checked Items on and off (a list's checked items glide to the end; off, they stay in place). Settings ▸ Week (Sunday/Monday start) with Day goals, repeats every 2 weeks and dated tasks: does the drop-down, Last Week and the "moved" note agree? Settings ▸ Reminders. Feature Ideas (open, tick, type; **never send**). Help's tabs: is everything 1.2 added described, and does it match what the app does?""",
"IPad": """In this app: the **week's drop-down** on iPad (from the day strip: its size, its reveal from under the header, a tap outside, swiping weeks inside it, in both orientations and in a narrow window); **Last Week's sheet** size; the half-width lanes in landscape with Day goals' dots, links and the goal editor; **swipe to delete** with a trackpad or pointer and with touch (the trash is at most a fifth of the window's width: check it in a narrow window and full width); Smart Add's offered date on a line; the type/mode/day popup's Repeat menu and the date calendar's Repeat row from rows at the top, middle and bottom, with and without the keyboard and a hardware keyboard (Return and Escape in a rename with a link line under it); the link button's hold menu with a pointer; two windows side by side (an edit in one, the other's drop-down and Last Week).""",
"Access": """In this app: VoiceOver on the **day strip button** (label, hint, value) and the drop-down (its groups, each row's label with card and date, checking off, going to a task, closing it); **Last Week** (the "Close" ✓, the group picker, each row with Go/Drop/Bring and their hints, the summary); **Day goals** (the dots: each day's label and state, picking a day, the Today line), a limit's over state, the small + and the typed-amount field; **link buttons** ("Open song, Spotify"), the hold menu's actions as VoiceOver actions, the rename's link line; **swipe to delete**: is there a VoiceOver way to delete (custom action) without the swipe?; the offered date's Set Date and ✕; "late" and "ran out" as values; the faded next-date rows in later weeks (are they announced as not here yet?). Contrast: the drop-down's rows and groups, Last Week's buttons, the purple link ring on light cards, the faded next dates, the orange over state, in every look including Seasonal. Reduce Motion: the drop-down's reveal, checked items gliding, the swipe's trash, the raccoon (none). Largest text sizes: the drop-down, Last Week, the goal editor with Per/Days/Aim, Day goal dots and their Today line, an offered date on a long name.""",
"Edge": """In this app: **time and dates with 1.2's repeats and Last Week** — repeats every 2 weeks, every month (a task for the 31st: Feb, Apr), every year (Feb 29), across month and year ends (Dec 28 → Jan 4) with `-demoToday`; an unpaid bill after a gap of months; Last Week after a 3-week break with a week saved ahead in between; a Day goal set up mid-week, then a week-start switch (Sunday/Monday); time zones (`Pacific/Kiritimati`, `Pacific/Pago_Pago`) with Day goals' dots (which day is today?), dated tasks and the drop-down's Dates; Smart Add's relative dates on the week's last day and at year end ("next Thursday" on a Sunday, "in two weeks" on Dec 24). **Content on the SE:** long names with a link button, "⧉ Duplicate", "· late" and a pin; a list of 100 items with Sort Checked Items on; 30 tasks in the drop-down; Last Week with dozens of rows; the goal editor with the keyboard up; an offered date on a long name; swiping the trash on a narrow line. Pasted text with several links and line breaks into Add Task and Add Item.""",
"Code": f"""In this app: read the diff since the live version first (`{DIFF}`), especially `ChecklistStore.swift` (sync with the week before, `followingRepeating`, `placeNextDates`, `markUnpaidBills`, `bringIntoCurrentWeek`, `logGoal`, `setTaskLink`/`lookUpPageName`/`takePageName`, `removeExpiredTasks`, `takeRollUpForNewWeek`), `WeekOverview.swift` (`weekOverview`, `comingUp`, `weekRollUp`, `rollUpWeeks`), `Models.swift` (the new fields and their lenient decoding; `DateRepeat.next`, Day goal math, `goalTodayFraction`), `TaskLines.swift`, `TaskLink.swift` and `LinkNaming.swift` (the only network request besides the survey: check it can't run with throwaway data or in unit tests, its size and time limits, and that it only reads the link's own site), `ParsedTask.swift` and `TypedDate.swift` (Smart Add rules: regex catastrophes, `endOrTime`, `withoutTimesOfDay`), `SwipeToDelete.swift`, `WeekPanel.swift`, `LastWeekSheet.swift`, `ContentView.swift` (the week handover, `openRollUpIfNewWeek`, the cameo). Date logic remains the riskiest: DST weeks (Nov 1 and Mar 8 2026, Mar 14 and Nov 7 2027 in New York), month ends for Every Month (the 31st), Feb 29 for Every Year, Every 2 Weeks across a week-start switch. The App Review checklist is `/Users/johnfentner/.claude/skills/applereview/references/app-review-checklist.md` (new network use in this release: check the privacy manifest and anything App Review would ask about it). Unit tests are Swift Testing in `TasquelTests/` (572 pass now); add yours as `TasquelTests/ReviewCode*.swift` (use a fixed `Calendar` and time zone; `TestClock` in TasquelTests.swift shows how, and `makeIsolatedStore` there is `private`, so write your own copy) and run them on your simulator with `-only-testing:TasquelTests`. Don't run the UI suite.""",
"Update": """In this app: the live version is 1.1.1 (14), commit 62bd333 (branch `release-1.1.1`). Saved data is `Documents/checklist.json` (all weeks and tasks) and `Documents/settings.json` in the app's data container, plus UserDefaults (`Library/Preferences/com.symonym.Tasquel.plist`). A fresh simulator shows onboarding on the first launch without `-isolatedData`; go through it (the old copy's `TasquelUITests/GoalUITests.swift` has `launchFresh`). **Don't add links in the real-data launches of the new version** (it would look up page names online). In 1.1.1, create: every type and mode, sub-tasks, a folded list, a list with checked items (repeating), goals with progress (Week goals; 1.1.1 has no Day goals, but has a goal's Days 5 | 7 and a Step), days and dates on tasks (this week, next week, months away), a date in the past (ran out), pins (two cards, two tasks), duplicates, a Just this week card, a reordered card, edits in next week (a renamed copy, a deleted repeating task), a deleted card, Retro or Seasonal, Sunday week start in one run and Monday in another. Then check in 1.2: everything is kept and means the same; goals made in 1.1.1 are Week goals with the same target, step and progress (a 1.1.1 goal with Days 5 is still a Week goal: Days is ignored for Week goals); no task gains a repeat, a link, a limit or "late"; the repeating list keeps its checks next week; **Last Week** opens by itself on the first 1.2 launch only if there's a week before with something to say (`lastRollUpWeek` is new, so the first launch counts as a new week); **What's New** appears for the updater; reminders keep their dates. Also give old tasks a repeat, a switch to a Day goal and a swipe-delete, and relaunch (add links to old data only at the data level or in a throwaway-data launch). The project's `TasquelTests/DateRepeatScenarioTests.swift` already has a 1.1.1-file check (`relaunchAsUpdatedFrom111`): read it, and go beyond it."""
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
        section = (section.replace("{{OLD_REF}}", "62bd333 (1.1.1)")
                          .replace("{{OLD_COPY}}", s["OLD_COPY"])
                          .replace("{{OLD_DERIVED}}", s["OLD_DERIVED"])
                          .replace("{{COPY}}", copy)
                          .replace("{{SHOTS}}", shots))
    section = "\n\n" + section + "\n\n" + IN_APP[tag]
    filled = template
    repl = {
        "APP_NAME": "Tasquel", "VERSION": "1.2", "TEAM_SIZE": "seven",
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
