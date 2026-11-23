# Switcher study report: Marcus (Todoist, 5 years) on Tasquel 1.1.1 (build 14), day one = Wed Dec 2, 2026

Evidence folder: `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-22/Marcus/shots/` (each `NN…png` comes with a `.txt` hierarchy dump). The Mac's load average was 200–600 the whole run, so some timing results are shaky; I flag them where it matters. The run took about 105 minutes, longer than the 60 planned.

## 1. First impressions (first minute)
- **Tour:** I tapped "Skip" on page 1 of 5 at once. I did catch the headline "Your weekly task planner that keeps you on track" and the line that each task "stays behind, carries over… or comes back every week" (00-first-launch).
- **What it looks like:** a board of category cards (Errands, Work, Fitness, Study, Appointments) under "Week of Nov 30", with day pills (30, 1, **2nd** in green). The bottom has a gear, ‹ calendar ›, and "Edit" (01a-home-after-skip).
- **My read:** "Todoist projects as tiles, but locked to one week." Familiar: projects equal cards, and checkboxes. Foreign:
  - no Inbox;
  - no global red "+" Quick Add;
  - no Today or Upcoming in a sidebar;
  - no priorities;
  - the week, not the day, is the unit.
- **Opening a card** shows "Completed: 0/0" and a "+ Add Task" row (01b-errands-open).

## 2. Per goal

**Goal 1: make a place for hobbies. Done with trouble.**
- There's no "+ project" on the home screen. Try 1, "Edit", turned the bottom bar into "+" ("Add Category") and "Done" (02a-edit-tapped). Then the "Add Category" sheet ▸ "Create New Category" (03a-add-category-sheet). The "Saved Categories" list has no ready-made Hobbies (04a).
- In the form: field "Category name", icon button "Icon: Folder", switch "Just this week" (05a-create-new-category). The icon menu has a "Music" icon (06b-icon-picker).
- After "Add Category" the sheet stays open with "Added Hobbies · add another, or tap Done" (07b-after-add). The Hobbies card shows a ♪ (08b-hobbies-open).
- Hiding "add a category" inside Edit mode isn't where a Todoist user looks.

**Goal 2: Quick Add the Todoist way. Done with trouble; the parsing is partial.**
- **Return adds the words as typed.** "Practice guitar 1 hour 30 minutes this week" + Return made a plain One-Time checkbox with that whole sentence as its name (10b-guitar-after-return). In Todoist, Enter parses. While I typed, a sparkle button labelled "Smart Add" appeared (10a-guitar-typed). Nothing says Return skips it.
- **What Smart Add made of each phrase:**

| Typed | Result | Evidence |
|---|---|---|
| "Practice guitar 1 hour 30 minutes this week" | "Practice guitar **this week**" · "one-time goal of 1h 30m", "0m / 1h 30m", step "+13m" (90 ÷ 7). "this week" stays in the name. | 11a |
| "Spanish on Duolingo 15 min every day" | "Spanish on Duolingo · repeating goal of 1h 45m", step +15m. Good. | 12a |
| "Learn 2 new songs" | "Learn 2 new songs · one-time" checkbox. Not a count of 2. | 12b |
| "Scales 10 min every weekday" | "Scales · repeating goal of 50m", step +10m, Days 5. Good. | 12c |
| "Book a guitar lesson by Friday" | "Book a guitar lesson · one-time", with a clock icon and "Fri". | 12d, 12e-hobbies-all |

- Caveat: the simulator uses the rules-only stand-in, not Apple Intelligence, so the songs result may differ on a phone.

**Cleanup (removing the literal duplicate): done with trouble, 3 tries.**
- Try 1, swiping left on the task, **changed the whole board to "Week of Dec 7"** (13a-swipe-left-literal).
- Try 2, long-press, did nothing (14b).
- Try 3, the card's pencil "Edit Hobbies", showed a clock, pin, trash and drag handle on each row (15a-edit-hobbies). Trash gave a toast: "Deleted 'Practice…inutes this week' Undo" (16a).

**Goal 3: log Wednesday's practice. Needed Help.**
- **Spanish and Scales:** one tap each on "+15m" / "+10m" matched the 15 and 10 minutes.
- **Guitar 25 + 15:** the step is +13m, so the only option was 13, 26, 39…
  - Try 1: tapping the "0m / 1h 30m" total did nothing (18a).
  - Try 2: long-pressing "+13m" just added 13 (18b).
  - Try 3: dragging along the bar did nothing (19a).
  - The sliders icon ("Edit goal") opens Target / Step / Days and "Target ÷ 7 days = 13m a step". It sets the goal; it doesn't log time (17a). The floating bottom bar also covers part of "Save Goal" there.
- **Help #1** (Settings ▸ Help ▸ "How to Use Tasquel" ▸ Types): "Tap + under the bar to count one step… To change the target or the step, tap the sliders." It answered, but the answer is that you can't type an amount.
- **Workaround:** set the step to 5 min (24a), then tap 5 times for 25 and 3 more for 15 (8 taps).
- **End of Wednesday:** guitar "40m / 1h 30m", Spanish "15m / 1h 45m", Scales "10m / 50m" (24d-wednesday-logged).

**Goal 4: teacher changes. Done with some trouble.**
- **Guitar:** Target 2h 0m, Step 20m. The hint read "Target ÷ Step = 6 steps", and the logged 40m was kept: "40m / 2h", "+20m" (25b, 25c).
- **Scales:** tapping "7 days" changed the target by itself from 50m to "1h 10m" ("Step × 7 days = Target") (25e, 25f). That's what I'd want.
- **What else changed:** guitar was still "One-Time" although it's now "2 hours a week". I made it Repeating in the type/mode popup (TYPE: Checkbox/Goal/List; AFTER THIS WEEK: One-Time/Carry Over/Repeating; DAY: Any, M–S) (26a).
- I renamed it to "Practice guitar" by tapping the name (29a).
- I also turned songs into a Goal: "Goal unit: Quantity", Target 2, then "Set" → "0/2", "+1" (27c, 28a). The inline "Target" field sat under the bottom bar, so my first tap landed on the bar.

**Goal 5: a Today view. Not found; not in Tasquel.**
- Try 1: tapping the day pills did nothing (29b).
- Try 2: the logo ("This Week") did nothing on the current week (30a).
- Try 3: the calendar opened "Go to Week", a week picker (31a).
- **Help #2** (Weeks and Cards tabs) mentions only day pills with rings ("days with a day task a green one"). It didn't answer.
- Try 4: "Open all cards" just expands every card, empty ones too (33a).
- Practice totals show only inside the opened Hobbies card. Closed cards list task names with dots and no minutes (29b, 39c).

**Goal 6: fix the "Learn 20 new songs" typo. Done with trouble.**
- Smart Add made it "Learn 20 new songs · one-time" (34a).
- Tapping "Undo" on the note did **not** remove it: the count stayed "0 of 6 complete" and the task survived a relaunch (34b, 35a). See section 7.
- Fixed it with card edit ▸ trash, back to "0 of 5 complete" (37a, 37b).

**Goal 7: Thursday and Friday. Done easily.**
- Each day: one tap on +20m, +15m and +10m.
- Friday: "+1" on songs → "1/2", and the lesson ticked (shown with "Today"). "Completed: 1/5" (38c, 39b).
- After Friday: guitar 1h 20m / 2h, Spanish 45m / 1h 45m, Scales 30m / 1h 10m.

**Goal 8: Sunday review. Done, but there's no reward.**
- None of the three time goals was hit (67%, 43%, 43%). Songs 1/2, lesson done (40b-sunday-hobbies).
- There's no week summary, streak or Karma. Long-pressing the logo did nothing (40c).
- Settings lists "Stats & Charts" under "Feature Ideas… They aren't in Tasquel yet" (21b).

**Goal 9: next Monday. Partly as expected.**
- **My prediction:** the repeating goals reset; the songs carry over as overdue the way Todoist does; the lesson is gone.
- **Actual** (41b-monday-hobbies): "0 of 3 complete". Guitar "0m / 2h", Spanish "0m / 1h 45m", Scales "0m / 1h 10m". The lesson is gone.
- **The songs goal (1/2) stayed behind** in last week with no notice. On Monday nothing tells you something was left behind.
- I found it in last week's view. Its options read "AFTER THAT WEEK… Carry Over or Repeating brings it into this week" (43b). Carry Over brought it back **at 1/2**, with the note "'Learn 2 new songs' is here from the week of Nov 30, carrying over" (44c).

**Goal 10: speed. Done easily.**
- Opening the app to logging 15 min of Spanish took **2 taps**: open the Hobbies card (cards always open closed), then "+15m". No scrolling was needed (42a).
- Completing a recurring task in Todoist is 1 tap from Today. Todoist can't log an amount at all, so this is a fair trade. If the card remembered being open, it would be 1 tap.

## 3. Translation table

| Todoist | Tasquel |
|---|---|
| Inbox | missing (every task goes in a card) |
| Projects | categories (cards), via Edit ▸ + ▸ Create New Category |
| Quick Add, natural language | Smart Add (sparkles) inside an open card; Return adds the literal text |
| #Project in Quick Add | missing |
| Priorities p1–p4 | missing ("Pin to the top" in card edit mode is the nearest) |
| "by Friday" / due dates | Day chip (clock icon + "Fri"); "by Dec 12" makes a Carry Over task, per Help |
| "every day" / "every weekday" | Repeating mode + Goal with Days 7 / 5; counted per week, not per day |
| "every!" (from completion) | missing |
| "at 7pm" times / reminders | missing (only a 9 AM reminder the day before a date) |
| Today view | missing |
| Upcoming | partial: ‹ › weeks and "Go to Week"; you can fill future weeks |
| Filters / labels | missing |
| Karma / streaks | missing (Stats & Charts is only a Feature Idea) |
| Sub-tasks | "+" Add sub-task |
| Swipe to schedule / delete | missing: swiping changes the week; delete is in card edit ▸ trash, with Undo |
| Overdue rolls forward | One-Time stays behind; Carry Over mode; bring back from a past week |
| "(30 min)" written in task names | real time goals with a target, a step, a bar and a weekly total |
| Completed history | past weeks, view only |

## 4. What I'd miss from Todoist (ranked)
1. **A Today view across projects.** *Dealbreaker* for moving everything over; fine for practice alone.
2. **Logging an exact amount** ("25 min"). *Annoying*, close to a dealbreaker for the one job I came for. The 5-min step workaround is clumsy.
3. **Return doesn't parse.** Smart Add is a separate small tap and the literal fallback is silent. *Annoying.*
4. **Swipe actions on rows** (my swipe flipped the week). *Annoying.*
5. **Global Quick Add with #project** from anywhere. *Annoying.*
6. **Times and reminders** ("every day at 7pm" for evening practice). *Annoying.*
7. **Unfinished tasks following me forward by default.** The songs vanished on Monday without a word. *Annoying.*
8. **Karma / streaks.** *Nice to have.*
9. **Priorities, labels, filters.** *Nice to have* for this use.

## 5. What Tasquel gives me that Todoist doesn't (ranked)
1. **Weekly time goals with live totals** ("1h 20m / 2h") and a progress bar. This is exactly what I faked with "(30 min)", and it's the reason I'd keep the app.
2. **Smart Add turns "15 min every day" into a 1h 45m weekly goal** with a 15-min step, and "every weekday" into 5 days. That is genuinely clever.
3. **A clean reset every Monday** for repeating goals, with past weeks kept as read-only history.
4. **Goal maths that follows edits** (Days 5→7 updated the target), and progress kept when I changed the target or step.
5. **Calm, small UI** with completion rings. Little to learn once found.
6. On-device, and nothing sent ("nothing is sent anywhere"). Modest value to me.

## 6. Ideas for the next update (design suggestions)
- **Type an amount** (tied to 4.2, goal 3): tap the "40m / 2h" total, or long-press +, to open a small "Log…" sheet with quick chips (+5, +10, +15, +25) and a field.
- **Smart Add on Return, or a hint** (4.3, goal 2): when the text has numbers or "every…", make Return run Smart Add, or show "Tap ✨ to make this a goal".
- **Better Smart Add output** (goal 2):
  - strip "this week" from the name;
  - treat "X a week" as Repeating;
  - make "Learn 2 new songs" a Quantity goal of 2;
  - round a step like 13m to 15m.
- **A Today strip** (4.1, goal 5): one view across cards with today's share of each goal ("Guitar: 20m today, 40m left this week") and the tasks set for today.
- **A Sunday wrap-up** (4.8, goal 8): "1 of 4 goals hit; guitar 67%", plus a "weeks in a row" streak per goal. A per-day log under a goal (Wed 40, Thu 20, Fri 20) would make the totals trustworthy.
- **A Monday notice** (4.7, goal 9): "1 task stayed behind in last week · Bring it". Or offer Carry Over for an unfinished one-time goal.
- **Row swipe = task actions** (4.4, cleanup and goal 6): delete or mode on a row swipe; change weeks from the header only.
- **Add Category outside Edit mode** (goal 1), e.g. a "+ New category" tile at the end of the board.
- **Remember open cards between launches** (goal 10).

## 7. Anything that looked broken or wrong
1. **"Undo Smart Add" didn't remove the task.** Medium confidence it's the app.
   - Try 1: "Learn 20 new songs" was still there after the tap and after a relaunch (34b, 35a).
   - Try 2, at a human pace ("Restring the guitar"): the button already reported "Disabled" when I first queried it and stayed that way. The tap then hung until the 5-minute test limit, and the task was still there next launch (36a, 37a start count "0 of 7").
   - The Mac was very loaded, so the note may simply time out quickly. Either way the Undo window is too short or broken.
2. **The floating bottom bar covers controls near the bottom of a card:**
   - "Save Goal" / "Delete Task" in the goal editor (17a);
   - the songs "Target" field at y≈805, where my tap hit the bar (failed first run of test28).
   - Fairly sure it's the app's layout. A person would scroll, but would mis-tap first.
3. **Swiping left on a task row changes the week** (13a). Probably by design, but a trap for anyone used to swipe actions. Sure.
4. **Smart Add naming is inconsistent:** "this week" kept in "Practice guitar this week", while "15 min every day" was stripped from Spanish (11a, 12a). Sure. This is with the simulator's stand-in parser.
5. **Task order changed between launches:** "Book a guitar lesson" jumped from last to first after a relaunch (12e vs 14b). Minor; probably sorting by date, but not explained.
6. **Not app bugs:** the keyboard "Done" key was hit instead of the sheet's checkmark (07c), and the test32 failure on the Modes tab came from my test code.

## 8. Verdict
I wouldn't switch from Todoist. It would have to replace my Today view, and it has none. But I'd keep Tasquel next week for guitar and Spanish: the weekly time totals are exactly what Todoist never gave me, and logging takes 2 taps.

After a week I'd probably still use it, if I stopped expecting exact entries and set every goal's step to something I can add up (5 or 10 min). What would send me back:
- another week of fiddling to log "25 minutes";
- an unfinished goal silently disappearing on Monday;
- having to keep two apps without a Today view that pulls them together.

## 9. Test file
`/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-22/Marcus/project/TasquelUITests/SwitcherTests.swift` (tests test00 to test44). Run helper: `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-22/Marcus/run.sh`. No app code was changed.
