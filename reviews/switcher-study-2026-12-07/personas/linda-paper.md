LINDA (68, retired school secretary, Frank's caregiver; paper wall calendar, fridge sticky notes, AM/PM pill organizer; text size Accessibility L)
Evidence folder: /private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Linda/shots/ (file names below are in that folder; each .png has a matching .txt tree)
Test file: /private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Linda/project/TasquelUITests/SwitcherTests.swift (test00 to test25)

Notes on how this run was done:
- The harness put the project's CLAUDE.md, which describes the app, into my context before I started. I opened no app source, tests or docs. I decided each step from screenshots and the accessibility tree. Judge the "found it" results with that in mind.
- The Mac's load average was 220–440 the whole time, so runs were slow. The session took about 90 minutes.
- Three slips came from my test code, not from the app. Each is marked where it comes up.

## 1. First impressions (the first minute)
- The tour's words: "Welcome to Tasquel. Your weekly task planner that keeps you on track." Five pages: Three Kinds of Task; You Decide What Happens Next; Organized by Category; Your Calendar, Alongside (01-tour-*).
- At my text size every page's text runs past the bottom, so each page has to be scrolled (01-tour-1a, 01-tour-2a).
- Not one word of the tour is about times or reminders, the one thing my daughter said the new version does.
- The main screen (02a-home) is "Week of Dec 7" with little day bubbles (7, 8, 9th…13) and cards: Errands, Work, Fitness, Study, Appointments.
- What felt familiar: the cards are like sticky notes on the fridge.
- What felt foreign: there's no month to glance at like the wall calendar, and nothing on screen says "8 o'clock". It looked like a to-do list for one week, not a calendar.

## 2. Per goal

**Goal 1. Tour, then places for Frank, House, Church: done easily.**
- Steps: Next ×4, then "Let's Go!". Then Edit, which brings out a "+" beside Done; it reads "Add Category" to VoiceOver.
- In the "Add Category" sheet: "Create New Category", then "Category name", the icon menu, "Just this week" (left off), then "Add Category".
- The sheet says "Added House · add another, or tap ✓". I could add all three in one go (05-*-added).
- Icons offered: Folder, Star, Heart, Home, Shopping, Work, Exercise, Reading, Art, Music, and "Choose Emoji…". I picked Heart for Frank and Home for House. There's no church icon, so Church got the Star (05-icon-menu-Frank).
- The menu lists words only, five at a time at my size.
- My test's "Done" hit the keyboard's done key, not the sheet's ✓ (test code).

**Goal 2. Frank's routine with reminders at the time: done with trouble. "Every day" is not possible as I meant it.**
- **Try 1, Smart Add (the tour told me to tap the sparkles):** I typed "Morning pills 8 AM every day" (07a).
  - At my size the field is narrow and wraps to "pills 8 / AM / every / day".
  - The result: "Added Morning pills · repeating goal of 1 a day". It opened a goal editor with "Per Week|Day", "Days Every Day", "Aim Reach|Stay Under", "Step Auto", "1 a step", "Save Goal" (08a).
  - The row then showed letter dots M T W T F S S, "Today: 0 of 1", "0/5 days" and the buttons −, +1, + (09a).
  - As Linda: "A goal? Stay under? I just want a box to tick." It did keep "8:00 AM 🔔".
- **Fixing it:** the icons at the row's end, then Checkbox. The app asked "Change to Checkbox? This clears the goal target and progress.", I tapped "Change Type", and it kept "8:00 AM 🔔" (10b, 11b).
- **Evening pills, Blood pressure, Weigh Frank:** each through the type/mode popup: Repeating, then "Time", then the wheels.
  - The "Alert" menu offers: None, At the time, 5 min before, 15 min before, 30 min before, 1 hour before (12-3, 16d). Then "Set" and "Add Task".
  - The only words about repeating are "Comes back every week, unchecked". For Weigh Frank on M they read "Comes back every Monday, unchecked". Nothing says "every day".
  - Weigh Frank with M picked on a Wednesday: a pop-up said "Added to next week. Monday had already gone by this week." and the screen jumped to Week of Dec 14 (14wt-5-added). Sensible, but a surprise.
- **How each reminder shows:** a grey line under the name, "8:00 AM 🔔" or "7:30 AM 🔔"; Weigh Frank shows "📅 Mon 7:30 AM 🔔" (13-6-card, 14z-card-top).
  - A newer task goes above an older one, so "Evening pills" sits above "Morning pills", the reverse of the day's order.
  - A closed card shows names only, no times (25k-final-home).
- **Can I read it all? Mostly not.**
  - The time wheels stay small.
  - The Time page's "Remove time" breaks one letter per line ("Ti / m / e"), and Cancel shows as "Can…" (11c).
  - The popup chips are cut off: "7:3…", "Wee…" (14wt-4-after-set) and "10:3…" (16f).
  - These segmented controls are tiny and don't grow with my text: Week|Day, Reach|Stay Under, Sunday|Monday (08a, 17c-settings-1).

**Goal 3. Cardiology appointment and bake sale: done with trouble.**
- **The appointment:** Smart Add on "Cardiology appointment Thursday December 17 at 10:30" kept "10:30 AM 🔔". It offered "📅 Until Thu, Dec 17?" with "Set Date" and ✕ (15d).
  - "Until" is the wrong word for an appointment; it's *on* the 17th.
  - Set Date gave "Moved to next week. A one-time task goes into the week of its date." and tidied the name to "Cardiology appointment" (16a).
  - I set 1 hour before, and the Time page said "Alert at 9:30 AM" (16e). The options hint said "Until Thu, Dec 17, then it's left behind" (16f).
  - The row shows only "📅 Thu 10:30 AM 🔔". The "1 hour before" isn't visible anywhere on it (16g).
- **The bake sale:** "Bake sale Saturday December 19, bring 3 dozen cookies" stayed a plain checkbox; it wasn't turned into a goal of 3. "Until Sat, Dec 19?", then Set Date, gave "Bake sale, bring 3 dozen cookies · Sat" (17a, 17b).
  - It landed in Frank's card. My test typed into the first open "Add Task", which was Frank's; I had meant Church (test code). Goal 5 dealt with it.

**Goal 4. Remind again later, and tick off from the reminder: needed Help, found on the fifth Help tab.**
- **On the task:** only "8:00 AM 🔔". Nothing says what the bell will let me do.
- **Settings ▸ Reminders** (17c-settings-2) answered half. Its footer, word for word: "Time Alerts: a notification at a task's time, or the minutes before it its alert says, on its day or date, or every day until it's done; Mark Done on a checkbox's checks it off. Expiration Reminders: a notification at 9:00 AM the day before a task's date…". Its grammar lost me. It says nothing about snoozing.
- **Help, opened from Settings ▸ "How to Use Tasquel":**
  - Q&A: no. Its "Is a date a deadline?" says "A reminder comes at 9 AM the day before", which isn't about snoozing (18-help-QandA-*).
  - Weeks and Cards: no.
  - Tasks: no, after 16+ screens at my size (20-help-Tasks-*).
  - Dates ▸ "A Time and an Alert": yes (20-help-Dates-3, 20-help-Dates-4). Word for word: "Tap the notification to go to the task, or press and hold it: Mark Done checks a checkbox off, and Remind Me in 1 Hour or Remind Me Tomorrow brings the alert back then, if it isn't done. Once the moment has come, the bell jingles until the task is done." The same section says "a task with no day or date gets one every day until it's done."
- **What I'd expect on the lock screen:** pressing the 8 o'clock pills alert would give Mark Done, Remind Me in 1 Hour and Remind Me Tomorrow. "In 1 hour" is fine. I'd want "in 15 minutes" too, because I'm usually just finishing Frank's breakfast.
- I'd never have looked under "Dates" for a pill reminder. The grey Help text on light grey was tiring to read.

**Goal 5 (Thursday). Tick the morning things; move the bake sale; tell done from still to come: done easily, the move with trouble.**
- The ticked rows get a green dot and are struck through: "Blood pressure" and "Morning pills". "Evening pills 8:00 PM 🔔" stays open, and the card says "Completed: 2/3" (21c-ticked-top). So yes, I can tell, as long as I read the times.
- **Moving the bake sale:** next week, the row's icons, then "Move". The card list opens with "Church", the card I wanted, cut off under the menu's top edge (21g-move-picker).
  - My test's scroll gesture in the menu let go on "Work", and it said "Moved 'Bake sale, bring 3 dozen…' to Work · Undo" (21i). That was most likely my test's drag, not the app.
  - Second try: "Moved 'Bake sale, bring 3 dozen cookies' to Church" (23b, 23c).

**Goal 6. Find the appointment by typing: done with trouble (found).**
- I tapped the day bubbles (the chevron suggested something drops down). That opened a panel with tiny group words, "Dates Goals Once Carry Later", that I can't read at my size, and "Nothing due this week" (23d-dropdown).
- The magnifier, then "cardio", gave "1 found · Cardiology appointment · ♡ Frank · Next week" (23f).
- Tapping the result took me to Week of Dec 14. Frank's card stayed closed, and it was scrolled half off the top. I had to spot "• Cardiology appointment 📅" in the closed card's list myself (23g).

**Goal 7 (Monday Dec 14). What came along: done easily.**
- A "Last Week" sheet opened by itself: "Week of Dec 7 · 2 done". Under Done: Frank, Blood pressure, Morning pills (24a-launch).
- Frank's card: "Weigh Frank · 📅 Today 7:30 AM 🔔"; Blood pressure, Evening pills and Morning pills all unchecked with their times; "Cardiology appointment · Thu 10:30 AM 🔔" (24c, 24d).
- So yes: the weigh-in is there for today, and the pills are fresh for the new week.

**Goal 8. January appointment with a reminder the day before, and the refill: done with trouble. The day-before reminder per task isn't possible.**
- **The appointment:** Smart Add on "Frank's doctor appointment Tuesday January 12 at 9 AM" offered "Until Tue, Jan 12?". Set Date gave "Moved to the week of Jan 11, 2027" and the row "📅 Tue 9:00 AM 🔔" (24e, 24f, 24i).
  - The Alert menu tops out at "1 hour before" (24h).
  - The only day-before reminder is the general Settings ▸ "Expiration Reminders · Remind 1 Day Before · At 9:00 AM", which covers every dated task. I couldn't tell for sure it covers this appointment.
- **The refill:** Smart Add on "Refill Frank's prescription by January 8" offered "Due Fri, Jan 8?" and said "· carry over". Set Date gave "Refill Frank's prescription · 📅 Jan 8 · in 4 weeks" with the orange carry-over arrow (24j, 24l). That looked right: in front of me every week until then.

**Goal 9 (Jan 11, back after four weeks). Expectations: the pills and BP waiting, nothing doubled, and the refill shouting "overdue" at the top.**
- What I found is in section 10 below.

**Goal 10. A home-screen picture I can spot: done easily.**
- Settings ▸ "App Icon" has a sideways strip: Match Theme, Tasquel, Retro, Notepad, Goal, Light. Two show at a time at my size, and the names are readable.
- One swipe flew straight to the last pair, Goal and Light (25h).
- Picking Notepad brought iOS's own "You have changed the icon for 'Tasquel'. OK" (25j). My test tapped an off-screen Notepad, which a person would have swiped back to.
- Afterwards the picked icon was out of view, so nothing on screen showed which one I'd chosen.
- The footer, "Match Theme: Retro's icon with the Retro theme, Tasquel's otherwise. iOS confirms each icon change.", means nothing to me.

## 3. Translation table
| Paper / fridge | In Tasquel |
|---|---|
| Wall calendar month at a glance | Missing. One week ("Week of Dec 7") and day bubbles. |
| Writing an appointment in a date square | Smart Add, then "Until Thu, Dec 17?" and Set Date; it moves to that week. |
| Sticky note per topic on the fridge | Category cards (Frank, House, Church). |
| AM/PM pill organizer, refilled daily | Two Repeating checkboxes, but they reset weekly, not daily. Missing. |
| Crossing off | Tick: green dot, struck through. |
| Kitchen timer or alarm | Time and Alert (bell). Snooze and Mark Done are only in Help. |
| "Day before" reminder note | Only the general Settings Expiration Reminders, 9:00 AM the day before. |
| Moving a sticky note | Move (to another card). |
| Flipping pages to find something | Search in the week's drop-down. |
| Writing down Frank's BP numbers | Missing. |
| "Bring 3 dozen cookies" scribbled on the note | Kept in the task's name; there's a "+" for sub-tasks. |
| Overdue things in red on the fridge | Missing. Once its date passes, a task leaves the card ("ran out"). |

## 4. What I'd miss from paper, ranked
1. *Dealbreaker:* the daily pill box resets every morning. In Tasquel, a tick on Thursday stays until Monday (23h), so Friday's reminders stop (see section 11).
2. *Dealbreaker:* an overdue note stays on the fridge until done. The refill silently left the card after Jan 8 (25c–25f).
3. *Annoying:* seeing the whole month: the December appointment, the bake sale and January at once.
4. *Annoying:* reading it all at my size (the small controls, chips and wheels listed in goal 2).
5. *Annoying:* a reminder the day before a particular appointment.
6. *Nice to have:* a place to jot Frank's BP and weight numbers.
7. *Nice to have:* the morning things listed before the evening things.

## 5. What Tasquel gives me that paper doesn't, ranked
1. Alerts at a time, with "Remind Me in 1 Hour" and "Mark Done" from the alert, if they work as Help says. This is the one big thing paper can't do, and the reason I'd try it.
2. Repeating things come back each week without rewriting them. Weigh Frank shows "Today" on Mondays.
3. Writing a date in plain words puts the appointment in the right week by itself.
4. Search found the appointment by "cardio".
5. "Last Week" tells me what was missed while I was away. It was confusing, though (section 10).
6. A home-screen picture I can pick. That's small.

## 6. Ideas for the next update
- **A real "Every Day" for a checkbox** that unticks each morning and alerts every day, shown as one line with an AM and PM tick. Ties to item 1 in section 4 and the Friday collision (23h). Smart Add already reads "every day" as daily, but as a goal, which scared me off (08a).
- **Keep overdue things on the card,** at the top, in red: "Refill… · overdue since Jan 8", instead of only in Last Week's "Left" group. Ties to item 2 (25a, 25c).
- **A per-task "1 day before" and "morning of" alert.** Ties to goal 8 and item 5 (24h).
- **Make segmented controls, chips, time wheels and the drop-down's group names grow with my text size,** and keep "Remove time" and "Cancel" whole. Ties to item 4 (11c, 14wt-4, 23d, 24a).
- **Say on the Time page what the alert will let me do:** "From the alert: Mark Done, Remind Me in 1 Hour, Remind Me Tomorrow". Ties to goal 4, where I had to open five Help tabs.
- **For a task with a time, say "On Thu, Dec 17 at 10:30", not "Until … then it's left behind"**, and don't call a past appointment "ran out". Ties to goals 3 and 9.
- **Order a card's tasks by time of day,** or show a "Today" list by time, and show times on closed cards. Ties to item 7 (13-6, 25k).
- **A search result should open the card and light the task.** Ties to goal 6 (23g).

## 7. Anything that looked broken or wrong
1. **The keyboard came back and covered "Add Task"** after I opened the Alert menu on the Time page for a new task. "Add Task" sat under the keyboard and couldn't be tapped (12-3-alert-menu, 12-4-after-set). The same steps without opening the Alert menu were fine (13-4). Medium confidence it's the app; seen once.
2. **A search result didn't open its card** and left it half off-screen (23g). Medium confidence; the Mac was heavily loaded.
3. **The "Move" card list opens with its first card, "Church", hidden under the menu's top edge** (21g-move-picker; the tree has Church at y 235–315 inside a list starting at y 285). Medium-high confidence. The wrong move to Work was my test's drag (low confidence it's the app).
4. **"Remove time" wraps one letter per line and Cancel shows "Can…"** at Accessibility L (11c, 16e). High confidence.
5. **Settings footer grammar:** "or the minutes before it its alert says". High confidence.
6. **The bar's "+" (Add Category) was never hittable to XCUITest,** even on screen; a tap at its coordinates worked (03a, 05 runs). Low confidence. It may be the glass bar or test tooling, but VoiceOver touch users might meet it too.
7. **"What's New in 1.2" and "Version, 1.2 · Build 16"** in Settings, though I was told this is the new version (17c-settings-4, -7). Low importance; possibly just a pre-release build.

## 8. Verdict
- Not yet. I'd try it next week only for the time alerts, with the wall calendar and pill box still in charge.
- What sends me back: on Friday morning the app said Frank's blood pressure and morning pills were already done (they were Thursday's). By Help's own words, no reminder would come that day.
- And the refill quietly dropped off his card while I was away.
- A caregiver can't have either of those. If pills reset every day and overdue things stayed in red at the top, I'd switch.

## 9. Test file
/private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Linda/project/TasquelUITests/SwitcherTests.swift

## 10. Over the weeks
**Thursday, Dec 10.**
- Expected: pills and BP to tick; the evening ones still open.
- Found: exactly that, "Completed: 2/3" (21c, 21d).

**Friday, Dec 11** (an extra visit I added).
- Expected: a fresh day, nothing ticked.
- Found: "Blood pressure" still struck through ("Mark Blood pressure incomplete" in the tree), and the card still "2 of 3 complete", so Morning pills was ticked too (23h-friday-frank).

**Monday, Dec 14.**
- Expected: a new week, pills unticked, the weigh-in today.
- Found: just that, plus a "Last Week" sheet: "2 done · Blood pressure, Morning pills" (24a-launch, 24c, 24d).
- That sheet doesn't mention that Evening pills were never ticked all week, or that the morning things were ticked on one day only.

**Monday, Jan 11, back after four weeks.**
- "Last Week": "Since the Week of Dec 14 · 0 done · 3 left behind". Under Left, each with "Bring": "Refill Frank's prescription · ran out Jan 8", "Cardiology appointment · ran out Dec 17" and, under Church, "Bake sale, bring 3 dozen cookies · ran out Dec 19". Footnote: "Not done last week, and not in this one: One-Time tasks, and tasks whose date ran out. Bring one to this week, carrying over until it's done." (25a-launch, 25a-rollup-scrolled)
- The group words (Done, Goals, Carried, Left) are tiny.
- Frank's card: "Frank's doctor appointment · Tue 9:00 AM 🔔", "Weigh Frank · Today 7:30 AM 🔔", and Blood pressure, Evening pills and Morning pills each once, unchecked. Nothing doubled, nothing missing from the routine (25c, 25d, 25e).
- The refill is gone from the card. The drop-down lists only "2 due this week: Weigh Frank · today; Frank's doctor appointment · tomorrow" (25f).
- Nothing says the pills went four weeks unticked (fine, Frank had them, but I'd never know).
- The December appointment and bake sale reading "ran out" makes it sound as if I missed them.
- What the app did while I was away: it kept the routine going week to week, dropped the three dated things into "Left behind", and quietly took the overdue refill off the card.

## 11. Collisions
1. **Ticking a pill stops its reminders for the rest of the week.**
   - What I did: ticked Morning pills and BP on Thursday (21c).
   - What I expected: a fresh box on Friday, with Friday's 7:30 and 8:00 alerts.
   - What happened: both still ticked on Friday (23h). Help says a task with no day "gets one every day until it's done" (20-help-Dates-3). So a weekly Repeating checkbox, once ticked, alerts no more until Monday. "Mark Done" from the notification would do the same.
   - Confidence: high on what the screen shows; the missing alert is inferred from Help's rule, since alerts can't arrive here.
2. **Smart Add's "every day" versus a checkbox.**
   - What I did: "every day" became a daily goal (dots, 1 a day) (09a), which would have tracked each day. Changing it to a checkbox, to make it understandable, cleared that ("This clears the goal target and progress.").
   - Result: the easy-to-read form loses the daily part, and the daily form is unreadable to me (10b).
   - Confidence: high.
3. **A deadline plus time away.**
   - What I did: set "Refill … by January 8", a carry-over deadline (24l).
   - What I expected: an overdue line on the card after Jan 8.
   - What happened: after Jan 8 it left Frank's card and the week's "Dates" list, appearing only under Last Week's Left (25a, 25f).
   - Confidence: high.
4. **The app's words disagree about what a date means.**
   - The same appointment is "Until Thu, Dec 17?" (15d), "…then it's left behind" (16f) and "ran out Dec 17" (25a). An appointment is on a day, not until it.
   - Confidence: high.
5. **The search panel and the cards disagree.**
   - The drop-down says "Tap a task to see it in its card" (25f), but the search result's card stayed closed (23g).
   - Confidence: medium.
6. **Picking a day that had passed moved the whole screen.**
   - What I did: gave Weigh Frank Monday, on a Wednesday.
   - What happened: it went to next week and the screen went with it (14wt-5-added). Everything I did next was on Week of Dec 14 until I noticed the green house and "Back to This Week".
   - Confidence: high; it's by design and the pop-up explains it, but it's easy to lose your place.
7. **The Alert menu and the keyboard.**
   - What I did: opened the Alert menu while setting a new task's time.
   - What happened: the keyboard came back and hid "Add Task" (12-4-after-set).
   - Confidence: medium; seen once.
8. **The Move menu's first choice is hidden; dragging inside it picked another card.**
   - What happened: the first choice was hidden, and a drag inside the menu chose "Work" (21g, 21i).
   - Confidence: medium on the hidden first item; the wrong pick was most likely my test's gesture.
