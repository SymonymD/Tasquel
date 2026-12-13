# Switcher study report: Theo (firefighter/paramedic, 24 on / 48 off, ten years on Google Calendar, dark mode)

Evidence folder: `/private/tmp/claude-501/s/563786447371/scratchpad/switcher-study-2026-12-12/Theo/shots/` (each shot is a `.png` plus a `.txt` accessibility tree; shrunk copies are in `shots/small/`). Total time was about 62 minutes over 45 test runs.

## 1. First impressions (first minute)
- **Tour:** I tapped Skip at once. Its first page said "Your weekly task planner that keeps you on track … it stays behind, it carries over if it's unfinished, or it comes back every week" (01a).
- **Board** (01b): "Week of Dec 14", a day strip (14, 15, **16th**, 17 … 20 with a ⌄), and five cards (Errands, Work, Fitness, Study, Appointments) each saying "No tasks yet · Tap to add". The bottom bar has a gear, ‹ / a calendar icon / ›, and Edit.
- **What I thought it was:** a weekly to-do board, not a calendar. Nothing showed times or a month grid. The cards felt like Google Calendar's separate calendars, but without colors.
- **Familiar:** the week strip, and the calendar icon (I hoped it was a Month view).
- **Foreign:** "Completed: 0/0" on every card. A checklist that I'd have to bend into a shift calendar.

## 2. Per goal

**Goal 1: places for station, home and training. Done easily.**
- Edit, then "+" ("Add Category"), then "Create New Category". The field placeholder is "Category name"; there is an icon menu but no color.
- I tapped "Add Category" three times. The hint "Added Training · add another, or tap ✓" helped.
- Icons are a fixed list (Folder, Star, Heart, Home, Shopping, Work, Exercise, Reading, Art, Music, Food, Travel, Gift, Tools, Nature, Pets, Appointments, Ideas, Sparkles, "Choose Emoji…"). There is nothing firefighter-like, so Station got the Work briefcase.
- Evidence: 02a, 03a, 04b, 05a-icon-picker, 05e, 05g.

**Goal 2: the rotation and other dated things. Mostly easy for the shift; trouble with the filter.**
- **"Shift every 3 days starting Thu Dec 17 7am"** gave "Added Shift · carry over · Thu, Dec 17, every 3 days", with 7:00 AM and a bell (07b). Excellent.
- **"Pack gear bag every 3 days from Dec 16 at 8pm"** gave "Added Pack gear bag · carry over · Wed, Dec 16, every 3 days", 8:00 PM (08a).
- **"Union meeting first Tuesday of every month 7pm"** gave "Added Union meeting Tuesday · carry over · Tue, Jan 5, every month on the first Tuesday", 7:00 PM. The date is right, but "Tuesday" was left in the title (09a).
- **"Change furnace filter every 90 days last done Nov 1"** went wrong. It made "Change furnace filter last done", dated **Mon, Nov 1 [2027]** ("in 11 months"), then asked "Hide 'Change furnace filter last done' Until… 1 Week Before / 1 Month Before / Don't Hide" (09c, 10d).
  - Part of this was my test's fault: it landed in Station instead of Home. I fixed that with Task options ▸ "Move", whose menu reads "Move to: Training, Home, …", and got the toast "Moved … to Home" with Undo (12a, 12b).
  - I fixed the date with the date chip: the calendar is headed "**Until**" and opened on November 2027; I tapped ‹ ten times to January 2027, picked Jan 30 and tapped Set (13b, 14c).
  - I renamed it by tapping the title (15b).
- **What "comes next":** the date picker says only "Thu, Dec 17, then every 3 days" and circles only the one date. It doesn't mark Dec 20, 23 … (15c, 15d). Union: "Tue, Jan 5, then every month on the first Tuesday", "Every 1st Tue".

**Goal 3: gym 3 days a week, any days. Done with trouble.**
- Typing "Gym 3 days a week" made a plain checkbox, "Task options: Checkbox, Carry Over" (16b). The simulator's stand-in parser may understand less than a real phone.
- I fixed it by hand: Task options ▸ Goal ▸ Repeating ▸ Done, then typed 3 in the "Target" field and tapped Set. That gave "0/3" with −, +1 and + (18a, 19c, 19f).
- Marking a gym day is +1 (22c shows 1/3). There's no record of which day I went.

**Goal 4: see the coming weeks. Found, but wrong for my rotation.**
- The calendar button ("Go to Week") shows a month grid with dated days circled, plus a "Station (2)" chip (16c, 17a, 17b).
- **It skips real shift days.** Its own accessibility values list, for example:
  - Week of Dec 14: "December 16, 17". Dec 19 (gear bag) and Dec 20 (shift) are missing.
  - Week of Dec 21: "December 22, 23". Missing 25 and 26.
  - Week of Dec 28: "28, 29" plus "January 3". **Jan 1 is missing.**
  - February circles 2, 3, 8, 9, 14, 15, 17, 21, 23, 24. Missing Feb 6, 12, 18, 27 (shifts) and 5, 11, 20, 26 (gear bag).
- All circles are one color, so I can't tell a shift from a gear bag.
- Paging › to the week of Dec 21, the Station card showed Pack gear bag "Next Mon" and "Tue", and Shift "Next Tue" and "Wed". So it previewed next week's items but left out that week's Fri 25 and Sat 26 (20c, 23d, 24a).
- The ⌄ drop-down's "Dates" tab lists only "2 due this week" (20a).
- Verdict: I could not see which days I'm off.

**Goal 5: Thursday Dec 17. Done with trouble.**
- Station showed **two "Pack gear bag" rows**: "Sat" (Dec 19) and "Wed · late". Last night's was the second one (21b).
- My test's first tap hit the top one, Saturday's, which a hurried person could do too. I unticked it and ticked "Wed · late" (21d, 22a).
- Ticked today's Shift. Gym +1 gave 1/3 (22c).
- Ticking today's shift did not show Sunday's shift yet.

**Goal 6: Sunday Dec 20, trade away Dec 23, then recover the furnace filter. Removing Dec 23 was not possible; I needed Help. Recovery done with trouble.**
- On Sunday, Shift "Today" (Dec 20) appeared correctly (23b).
- Tries to remove Dec 23:
  1. In the week of Dec 21, swiping the "Wed" shift row changed the week instead (23e, 24b).
  2. Tapping it said "**Not here yet** — 'Shift' for Wed, Dec 23 comes once the one before it has gone by. Until then it's shown here, to see what's coming." (25a)
  3. Swiping today's shift offered only a trash button (26b).
  4. Ticking today's shift didn't bring Dec 23 forward (28d).
  5. The repeat menu in the date picker offers "Never / Every 2 Weeks / Every Month (on the 20th) / Every Month (on the 3rd Sunday) / Every 3 Days / Every Year", and no skip (32b).
- **Help (opened #1):** Settings ▸ How to Use Tasquel, search "skip" (31a): "Swipe a task or list item left for its trash button (a swipe alone never deletes); on a Repeating task, Skip beside the trash takes it out of this week only." Not answered: my shift isn't "Repeating", so I got no Skip.
- Result: Dec 23 left my plate only by itself, while I was away (see section 10).
- **Furnace filter:**
  - Swipe, then the trash button, gave "Deleted 'Change furnace filter'" with "Undo delete" (33c).
  - My run ended before I tapped Undo. After relaunch, Search said "Nothing matches 'furnace'" (34b). There's no Recently Deleted, so I retyped "Change furnace filter every 90 days starting Jan 30" ("Added … Sat, Jan 30, every 90 days").
  - Deleting again and tapping Undo at once brought it back (35d). Undo works if you're quick; after that it's gone for good.

**Goal 7: 30 minutes before everything, plus the shift the evening before at 9 PM. 30 minutes for everything is not possible; 9 PM the evening before is not possible as a repeat. Needed Help.**
- **Settings ▸ Reminders** (29b, 36a): "Time Alerts" on; "Expiration Reminders" on; "Remind, 1 Day Before" (choices: On the Day / 1, 2 or 3 Days Before / 1 Week Before, 36c); "At, 9:00 AM". There is no "30 minutes before" default for everything.
- **On the shift itself:** the date chip ▸ Reminder ▸ "Alert" menu offers "None, At the time, 5 min before, 15 min before, 30 min before, 1 hour before, 1 day before, 1 week before, Custom…" (37a, 38a). So 30 minutes is per task only.
- "Custom…" is a fixed date and time, not a relative one. For the Dec 20 shift it defaulted to "On Dec 21, 2026, 7:00 AM" ("Alert Mon, Dec 21, 7:00 AM"), which is after the shift (39a).
- I settled for "1 day before", shown as "Alert the day before at 7:00 AM" (40a). It carried to the Jan 1 shift ("7:00 AM, 1 day before", run 43).
- **Help (opened #2)**, via the "About Reminders" (?) button. Word for word on which wins: "In Settings ▸ Reminders, Time Alerts turns on tasks' alerts: a notification at a task's time, or as long before as its alert says. Press and hold one to mark the task done, or have it come back in an hour or tomorrow. Expiration Reminders tell you before a task's date, or a bill's due day: Remind picks how long before, At the time of day. **A task's own alert takes its place.** Notifications must be allowed for Tasquel in the Settings app." (31c, 36b). That answered which one wins.
- What I'd expect: a 6 AM ping on Jan 1 would be useless; I wanted 9 PM on Dec 31.

**Goal 8: Thursday Dec 31. Done easily.**
- "Last Week" opened by itself: "Since the Week of Dec 14 · 1 goal partway · 4 done · 3 carried over". The Carried tab listed Union meeting Tuesday, Pack gear bag and Change furnace filter, each with Go / Drop (41a).
- The **Jan 1 shift is there** ("Fri 7:00 AM"), the union meeting shows "Next Tue 7:00 PM" (Jan 5), and Pack gear bag shows "Today" plus a leftover "Dec 22 · late" (42e).
- "Recert exam Friday February 5" gave a dialog: "Added to the week of Feb 1, 2027 — A one-time task goes into the week of its date. OK / Show" (43c, 43e).

**Goal 9: Monday Feb 8, after five weeks away. Rotation correct; the rest messy.**
- **What I expected:** shifts on Feb 9 and 12, the furnace filter late, the union meeting from Feb 2 late, and the exam in last week.
- **What I found:**
  - Shift "Tue" (Feb 9) is correct, and Pack gear bag "Today" (Feb 8) is correct. **No drift.**
  - Also still there: "Shift · Fri · late · Jan 1 · late" and "Pack gear bag · Thu · late · Dec 31 · late" (44e).
  - Union meeting shows "Duplicate · Jan 5 · late" and "Duplicate · Mar 2 · in 3 weeks". **The Feb 2 meeting doesn't appear anywhere** (44d).
  - Furnace filter shows "Duplicate · Jan 30 · late" and "Duplicate · Apr 30" (44f).
  - Recert exam is in Last Week ▸ Left Behind: "was Feb 5 · week of Feb 1 · Bring" (44b-lastweek-LeftBehind).
- **Last Week said** "Since the Week of Dec 28 · 1 done · 4 carried over · 1 left behind" (44a). There was nothing about the ~12 shifts that passed.
- Nothing was doubled in the rotation, but the "Duplicate" tags made me think something had been.

**Goal 10: "Swap shift with Dave Feb 12". Done easily.**
- 4 taps plus typing: open Station, Add Task, Return, Done. It made "Added Swap shift with Dave · carry over · until Fri, Feb 12" (45b, 45c).
- Google Calendar is about the same, maybe 5 taps (+, title, date, pick the 12th, Save).
- It's a deadline ("until"), not an event, but fine.

**Final look (45d, 45e):**
- The drop-down shows "7 due this week, soonest first": Jan 5 late, Jan 30 late, today, tomorrow, "Thursday · late · until Thu, Dec 31", Swap (Friday), "Friday · late · until Fri, Jan 1".
- That's stale clutter. The calendar still skips Feb 11, 14, 18 and 20.

## 3. Translation table
| Google Calendar | Tasquel |
|---|---|
| Event with a time | A task with a date chip, time and bell ("Thu 7:00 AM"), shown as a deadline ("Until", "expires") |
| Custom repeat "every 3 days" | Works when typed; the repeat menu has no every-N-days choice unless you typed one |
| Monthly on the first Tuesday | Works when typed; the menu also offers "Every Month (on the 3rd Sunday)" |
| Every 90 days | Works when typed; "last done Nov 1" was misread as Nov 1, 2027 |
| Colors per kind of event | Missing: cards have icons only, and the month grid uses one color |
| Separate calendars | Cards (categories) |
| Default notification 30 min | Missing: only a per-task "30 min before"; the global setting is day-based Expiration Reminders |
| Notification the evening before at 9 PM | Missing as a repeat: "1 day before" keeps the event's time; Custom is a one-off fixed date |
| Month view | "Go to Week" month grid, but it skips occurrences |
| Agenda / Schedule | The ⌄ drop-down: Dates / Goals / Once / Carry / Later |
| Delete this event only | Missing for date repeats (Skip exists only for weekly "Repeating" tasks) |
| Trash / restore | An Undo toast only; no Recently Deleted |
| Move an event to another calendar | Task options ▸ Move, or a swipe right |
| Search | The magnifier at the top |
| Goals (Google Calendar had these once; I'm not sure they still exist) | Goal type, 0/3 with +1 |

## 4. What I'd miss from Google Calendar (ranked)
1. A Month view that shows every shift day, so I can see my days off. *Dealbreaker.*
2. Skipping or deleting one occurrence ("this event only") for a traded shift. *Dealbreaker.*
3. Default and relative alerts: 30 minutes for everything, and "the day before at 9 PM". *Annoying.*
4. Colors per kind of event, in the grid too. *Annoying.*
5. Events being events: past shifts quietly disappearing, not turning "late". *Annoying.*
6. A custom repeat picker (every N days) without typing. *Nice to have.*
7. Trash / undo after the toast fades. *Nice to have.*

## 5. What Tasquel gives me that Google Calendar doesn't
1. **Typing in plain words worked** for "every 3 days … 7am", "first Tuesday of every month 7pm" and "every 90 days", with a clear "Added … · every 3 days" readback and Undo. That beats Google Calendar's forms.
2. Chores that stay until done (gear bag, furnace filter) and a weekly gym count (0/3 with +1). Google Calendar can't do either.
3. Last Week's recap (Done / Goals / Carried / Left Behind) with Go / Drop / Bring.
4. The rotation's own anchor never drifted: Feb 9 was right after five weeks away.

Honestly, for shifts that's not much. For chores it's real.

## 6. Ideas for the next update
- **A rotation-aware month view:** circle every occurrence of a repeating date, use per-card colors, and tap a day to list what's on it. Ties to item 4.1 and goal 4.
- **"Skip this one"** on a date repeat's preview row in a future week (the "Not here yet" row), and on its swipe. Ties to item 4.2 and goal 6.
- **For dated events away for weeks:** let past occurrences of a timed repeat lapse quietly, or put them under Last Week's "Left Behind", instead of keeping a Jan 1 shift "late" in February. Ties to item 4.5 and goal 9.
- **A global default alert** (for example 30 min before), plus a relative "day before at [time]" choice. Ties to item 4.3 and goal 7.
- **Show "next: Dec 20, 23, 26 …"** in the date picker. Ties to goal 2.
- **Smart Add:** read "last done Nov 1" as the anchor (next due Jan 30), keep "Tuesday" out of titles, and make "3 days a week" a goal of 3. Ties to goals 2 and 3.
- **Explain "Duplicate"**, or drop the tag when it's simply the late copy plus the next one. Ties to goal 9.

## 7. Anything that looked broken or wrong
- **Weeks calendar and week previews skip occurrences** of every-3-days repeats (Dec 19/20, 25/26, Dec 31/Jan 1, Feb 5/6, …), while next week's items preview in the current week (16c, 17a, 20c, 23d, 24a). High confidence: read from the app's own accessibility values.
- **The Feb 2 union meeting is missing** after time away: only "Jan 5 · late" and "Mar 2" exist (44d). The same pattern holds for shifts and the furnace filter. High confidence.
- **The "Duplicate" tag** is on the union meeting (both copies), the furnace filter (both copies), and the Dec 22 gear bag in the week of Dec 21 (23d, 44d, 44f). High confidence that it shows; unclear what it's meant to mean.
- **Custom alert defaults to a time after the task** ("Dec 21, 7:00 AM" for a Dec 20 7:00 AM shift) (39a). High confidence.
- **The drop-down's "soonest first"** puts Dec 31 and Jan 1 late items under "Thursday"/"Friday", below today, while Jan 5 and Jan 30 late items are on top (45e). Medium-high confidence.
- **The date picker opened on Nov 2027** for the misparsed furnace filter (13b). Expected given the parse.
- **An open card's collapse button sits under the floating Edit button** when the card is long (21b). My tap hit Edit and entered Edit mode (21e); another tap on a row behind the bar opened Settings (run 27). Low-medium confidence: the misses are partly my test code tapping under the floating bar, but a person sees the arrow half-covered too.
- **Swiping a row in a future week changes the week** (23e, 24b). Probably by design for preview rows; a person would hit it.

## 8. Verdict
- Would I switch? No, not for the rotation.
- Still using it after a week? Yes, but only as a chore list beside Google Calendar (gear bag, furnace filter, gym count).
- What sends me back: the month view skipping shift days, no way to skip a traded shift, and stale "late" shifts after a recert month.
- The core promise held up better than expected: the rotation itself didn't drift.

## 9. Test file
`/private/tmp/claude-501/s/563786447371/scratchpad/switcher-study-2026-12-12/Theo/project/TasquelUITests/SwitcherTests.swift` (test01 to test45).

## 10. Over the weeks
- **Thu Dec 17** (21b):
  - Expected: today's shift, and last night's gear bag ticked or late.
  - Found: Shift "Today", gear bag "Wed · late", and the next gear bag ("Sat") already there, so two rows with the same name.
- **Sun Dec 20** (23b, 23c):
  - Expected: today's shift.
  - Found: correct, plus Saturday's gear bag late, both done items still shown, and Dec 23 only as a preview I couldn't act on.
- **Thu Dec 31** (41a, 42e):
  - Expected: shifts on Dec 23, 26 and 29 shown as done or missed.
  - Found: all three gone silently, with nothing in Last Week. The Dec 22 gear bag stayed "late". The Jan 1 shift and the Jan 5 union meeting were right.
  - So the traded Dec 23 shift "went away" only because I was absent; worked shifts vanished the same way.
- **Mon Feb 8** (44a to 44g):
  - The rotation is correct (Feb 9).
  - Stale "late" copies: Jan 1 shift, Dec 31 gear bag, Jan 5 union meeting, Jan 30 filter.
  - The Feb 2 meeting is missing. "Duplicate" tags are everywhere. Recert is under Left Behind.
  - Last Week covered only "Since the Week of Dec 28", with no account of the five weeks.

## 11. Collisions
1. **A repeat every 3 days vs. the weekly board:**
   - What I did: added an every-3-days repeat.
   - What I expected: every occurrence on the calendar.
   - What happened: the calendar and previews show about one or two per week and skip the rest (Dec 20 isn't circled on Dec 16, yet on Dec 20 the board says "Shift Today"). Two screens disagree.
   - Evidence: 17a vs 23b. High confidence.
2. **Skipping one occurrence vs. the repeat:**
   - What I did: tried to remove the Dec 23 shift ahead of time.
   - What I expected: some way to skip just that one.
   - What happened: no Skip; only trash (which risks the whole series), and the preview said "Not here yet".
   - Evidence: 25a, 26b, 31a. High confidence.
3. **Time away vs. dated repeats:**
   - What I did: didn't open the app for a while.
   - What I expected: missed occurrences treated the same way.
   - What happened: the first missed occurrence stays "late" for weeks (Jan 1 shift, Jan 5 meeting, Jan 30 filter), later ones vanish (Feb 2 meeting, Dec 26 and 29 shifts), and the next is tagged "Duplicate". The gear bag (Dec 22 late) and the shift (Dec 23 gone) were also treated differently over the same days.
   - Evidence: 42e, 44d, 44e, 44f. High confidence.
4. **Settings reminder vs. task alert:**
   - What I did: looked for how the Settings reminder and a task's own alert combine.
   - What happened: Settings offers only "1 Day Before at 9:00 AM" for dates, and a task's own alert replaces it ("A task's own alert takes its place"). My shift's "1 day before" became 7 AM the day before, and Custom pins one absolute date on a repeating task.
   - Evidence: 36b, 39a, 40a. High confidence.
5. **Two rows with the same name:**
   - What I did: on Dec 17, went to tick last night's gear bag.
   - What happened: two "Pack gear bag" rows (Sat upcoming, Wed late) made it easy to tick the wrong one; my test did.
   - Evidence: 21b, 21d. The wrong tap was my test's; the trap is real. Medium confidence.
6. **Smart Add vs. "last done":**
   - What I did: typed "every 90 days last done Nov 1".
   - What happened: it set the date to Nov 1, 2027 and offered to hide the task for months.
   - Evidence: 09c, 10d. High confidence.
