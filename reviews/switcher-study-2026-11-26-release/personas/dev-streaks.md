## Switcher study: Dev (Streaks user, 2 years), Tasquel 1.2, simulator 181E6A21

I made about 22 runs in roughly 50 minutes and did not change any app code. All evidence is in `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-26-release/Dev/shots/` as `<name>.png` and `<name>.txt`, with smaller copies in `small/`. Smart Add here ran the simulator's simpler stand-in parser, so its results may differ on a phone with Apple Intelligence.

### 1. First impressions (00a, 00b)
- **The tour:** "Welcome to Tasquel. Your weekly task planner that keeps you on track." I tapped **Skip** straight away.
- **The home screen:** "Week of Dec 7", a day strip (7, 8 in blue, "9th" in green, 10–13 in grey), and five cards: Errands, Work, Fitness, Study, Appointments. Each card said "Completed: 0/0 · No tasks yet · Tap to add".
- **What I thought it was:** a weekly to-do board by category. Not a habit tracker. There's no grid of round buttons and no streak numbers. Everything is a "task" inside a "card", and it thinks in weeks, where Streaks thinks in days.
- **Familiar:** the day strip and the progress rings on the cards.
- **Foreign:** I had no idea where a daily habit would live.

### 2. Per goal

**Goal 1. Run 3 times a week: done with trouble (about 5 tries over 4 runs).**
- Steps:
  - I opened Fitness and tapped "Add Task", then typed "Run" and pressed Return (01d). A sparkles button showed up while I typed.
  - The row got a pair of icons, "Task options: Checkbox, Carry Over". Tapping them opens a popover (01h):
    - TYPE: Checkbox / Goal / List
    - AFTER THIS WEEK: One-Time / Carry Over / Repeating
    - DAY: Any M T W T F S S, plus a calendar
    - "Moves to next week if unfinished"
  - I picked Goal and Repeating ("Comes back every week, from zero", 01j). The row then showed "Quantity ⌃ | Target | Set" (01k). I typed 3 and tapped Set, which gave "0/3" with "−  +1  ⊕" (01o). Tapping +1 gave 1/3 (01p).
- The unit menu has Quantity / Time / Custom (01l).
- Nowhere to record the 5 km. Goal rows have no sub-task button, though checkbox rows have "Add sub-task".
- Misleading: "Goal" doesn't say "habit" anywhere, so I found it by guessing.

**Goal 2. Read 20 minutes a day: done easily, using Smart Add.**
- In Study I typed "Read 20 minutes a day" and tapped the sparkles button.
- It said "Added Read · repeating goal of 20m a day" with an Undo, and opened the editor already set up: Time 0h 20m, Per Day, Days Every Day, Aim Reach, "One step does a day: 20m" (02d).
- After Save Goal, the row showed "+20m". One tap made the card read "Read 20m / 20m today" (02f, 02h).
- Surprise: "0/5 days" on a Wednesday, with M and T faded. Days are only counted from the day you add the habit. Streaks would have shown me 7.

**Goal 3. Water, 8 glasses a day: done easily; making a card for it took some trouble.**
- I wanted a "Habits" card, the way Streaks keeps everything together. The path was Edit, then "Add Category", then "Create New Category", then typing "Habits", then "Add Category" (03c to 03e). It confirmed "Added Habits · add another, or tap ✓", and a "Just this week" switch was off.
- The keyboard's "done" only closed the keyboard. The sheet stayed up until I tapped ✓ (03f). That's partly my test code.
- I typed "Water 8 glasses a day" into Smart Add. It said "Added Water · repeating goal of 8 glasses a day", with a Custom unit "glasses" (03g).
- Three taps on +1 read "Today: 1 of 8 glasses", "2 of 8", "3 of 8" (03i-water-1 to 3). One tap per glass, just like Streaks.

**Goal 4. Meditate every day: done with trouble. The 7 AM nudge: not possible in Tasquel (I needed Help).**
- Smart Add turned "Meditate every day at 7 AM" into "Added Meditate at 7 AM · repeating goal of 7". That's a 7-per-week count with a bar showing "0/7" and no day dots, and "at 7 AM" stayed in the name (04b, 04c).
- I fixed it with Edit goal, then Per: Day. The target changed itself from 7 to 1 (04e, 04f), and Save Goal brought back the day dots and "Today: 0 of 1" (04g).
- I renamed it by tapping the title, which opens a "Task name" field (04h, 04i).
- Looking for the 7 AM nudge:
  1. Smart Add's "at 7 AM" only went into the name.
  2. The task options popover has no time.
  3. Holding the row did nothing (04j).
  4. Settings ▸ Reminders has only "Expiration Reminders": "A notification at 9 AM the day before a task's date, its last day" (04l).
- **Help, opened once:** Settings ▸ "How to Use Tasquel" ▸ Q&A (04n, 04o-help-1 to 6). The only reminder it mentions is "A reminder comes at 9 AM the day before". So it answered only indirectly: there's no time-of-day reminder.
- Feature Ideas lists Sync, "Stats & Charts" and Locked Categories, but no reminders (04m).

**Goal 5. Gym Monday, Wednesday, Friday: done easily.**
- Smart Add turned "Gym Mon, Wed, Fri" (the very example Help gives) into "Added Gym · repeating goal of 1 a day on Mon, Wed, Fri" with Days "Mon, Wed, Fri" (05b, 05c).
- On Wednesday it read "0/2 days", because Monday was already past when I added it.

**Goal 6. Screen time under 2 hours: done easily; logging took a little trouble.**
- Smart Add turned "Screen time under 2 hours a day" into "Added Screen time · repeating goal of at most 2h a day", with Aim set to Stay Under, showing "Today: 0m of 2h max · 2h left" (06a).
- To log 1h 30m I tapped ⊕ ("Type an amount"). It shows "[0] h [0] m ✓", and the **minutes** box gets the cursor first (06c). A quick typer entering "130" would log 130 minutes.
- Result: "Today: 1h 30m of 2h max · 30m left", 1/5 days (06e). My first try tapped the wrong row's ⊕; that was my test code.

**Goal 7. Mistakes: done easily, first try.**
- An extra glass and undoing it: +1 gave "Today: 4 of 8 glasses", then − gave 3 of 8 (07a, 07b).
- Logging Tuesday's reading: I tapped the T dot in Read's row. The line changed to "Tuesday: nothing yet" (07d), and +20m made it "Tuesday: 20m, done" and "2/5 days" (07e). The chosen day went back to today on the next launch (09c).

**Goal 8. At a glance: done with trouble.**
- The closed cards show only today: "Run 1/3", "Gym 0/1 today", "Read 20m / 20m today", "Water 3/8 today", "Meditate 0/1 today", and "… 1h 30m / 2h max today" (08b).
- Tapping the day strip opens a drop-down. Its Goals tab says "6 goals not met yet" and lists every goal with today's amount (08g). That's the closest thing to a Streaks screen.
- Which days I hit each habit is only visible in the M–S dots inside each open card. "Open all cards" plus scrolling shows them all (08c to 08e), but there's no single habit-by-day grid.

**Goal 9. Thursday, Friday, then Monday's review: done.**
- Thursday and Friday logging all worked (09d, 09f, 09g, 09k to 09o). Gym on Friday went to "1/2 days". Screen time at 2h 30m showed "Today: 2h 30m · 30m over" with an orange dot for Friday.
- On Monday a "Last Week" sheet opened by itself (09r to 09t):
  - "Last Week · Week of Dec 7" and "6 goals partway · 10 of 22 days hit"
  - Tabs: Done / Goals / Carried Over / Left Behind
  - Run "1 of 3", Gym "1 of 2 days", Read "4 of 5 days", Water "2 of 5 days", Meditate "2 of 5 days", Screen time "over · 1 of 5 days"
  - "How far each goal got last week."
- Everything started over: Run 0/3, Gym 0/3 days, the four daily habits at 0/7 days (09v, 09w).
- The sheet came only on the first open. On the next launch it was gone, but it's still reachable from the drop-down's "Last Week" button (12d, 12e).

**Goal 10. Streaks or history: no streak (not possible in Tasquel); one week of history at a time.**
- The ‹ arrow shows "Week of Dec 7", marked "view only" and "This week is over", with each habit's dots filled on the days I hit it (10b, 10c).
- Two weeks back it says "No Categories / Nothing was planned this week." (10e).
- "Stats & Charts: See how your weeks, goals and habits went" is listed under Feature Ideas, so it isn't in the app yet.

**Goal 11. To-dos: done easily.**
- I typed two lines in Fitness, pressing Return after each. They became checkboxes that carry over.
- Checking off "Sign up for the 10K" struck it through, and the card went to "Completed: 1/4" (11d). The closed card lists the to-dos under the goals (12a).

### 3. Over the weeks, and collisions
- **Thursday:** I expected the daily habits to reset and Run to stay at 1/3, and that's what happened (09a).
- **Monday:** I expected a summary, and the Last Week sheet was a good one. Everything reset as weekly.

The collisions and disagreements I found:
- **C1. Similar wording, different habits.**
  - "Read 20 minutes a day" became a per-day goal with day dots.
  - "Meditate every day at 7 AM" became 7 a week, with no dots and "at 7 AM" left in the name (02d vs 04b).
  - This is sure in the simulator; the stand-in parser may differ on a phone.
- **C2. Logging a day before the habit existed breaks the count.**
  - Read was added Wednesday, so its window was Wed–Sun, 5 days. Logging Tuesday counted anyway.
  - Last Week said "Read 4 of 5 days", but only 3 of those 5 days were hit, and the total "10 of 22 days hit" includes Tuesday (07e, 09t, 10c).
  - Fairly sure it's the app.
- **C3. Three places disagree about going over the screen-time limit on Friday.**
  - The card says "30m over" with an orange dot (09o).
  - The Goals list says "2h 30m / 2h max today" with a partly green ring and no "over" (09q, crop in `small/09q-crop.png`).
  - The closed card shows "… 2h 30m / 2h max today" in grey (`small/09p-crop2.png`).
  - Fairly sure it's the app.
- **C4. A rest day still asks for the gym.** On Thursday the Fitness card said "Gym 0/1 today", although Gym is Mon/Wed/Fri and the row's Thursday dot is faded (09a). Fairly sure it's the app.
- **C5. A screen-time day left blank counts as a miss.** I never logged Thursday, and the week reads "over · 1 of 5 days". Wednesday also counted as a hit at 1h 30m while the day was still going. This is a design question more than a bug.
- **C6. The goal's ring isn't tappable.** Tapping the ring next to Meditate did nothing; the value stayed "0 of 7 days" (11a). That's sure. For a Streaks user, it's the first thing you'd tap.

### 4. Translation table

| Streaks | Tasquel |
|---|---|
| Grid of habit buttons | A card I made ("Habits") with goal rows. No grid. |
| Tap the round button | "+1" or "+20m" under the row. The ring does nothing. |
| Counted habit (8 glasses) | Goal, Custom unit "glasses", 8, Per Day |
| Timed habit (read 20 min) | Goal, Time 20m, Per Day |
| X times a week (run) | Goal, Quantity 3, Per Week |
| Set days (gym) | Per Day, Days: Mon, Wed, Fri |
| Negative habit | Aim: Stay Under, shows "30m over" |
| Undo a tap | − |
| Log yesterday | Tap that day's dot, then + |
| Streak count | Missing |
| History | This week's dots, past weeks view only, and Last Week's "x of y days" |
| 7 AM reminder | Missing; only 9 AM the day before a dated task |
| Note on a log (5 km) | Missing |
| Health / Watch / widgets | Not seen. I think Streaks has all three, but I'm not certain. |
| To-dos | Built in: checkbox tasks that carry over |

### 5. What I'd miss from Streaks, ranked
1. Streak counts, or any history longer than a week. *Dealbreaker.*
2. The 7 AM reminder. *Annoying.*
3. One tap per habit on one screen. Here it's open the card, scroll, then +1. *Annoying.*
4. Logging from Apple Health or a Watch. *Nice to have* (I'm unsure of Streaks' current support).
5. A note like distance on a run. *Nice to have.*

### 6. What Tasquel gives me that Streaks doesn't
1. To-dos and habits in one place, with unfinished to-dos carrying over. This is the real win.
2. Smart Add sets up a whole habit from one sentence ("Gym Mon, Wed, Fri"), faster than Streaks' setup.
3. Weekly targets feel natural, and the Last Week review is clear.
4. Typed amounts ("1h 30m") and "30m over" for a limit.
5. Easy fixes: the − button and tapping a past day's dot.

For pure habit tracking it's no better than Streaks.

### 7. Ideas for the next update
1. A streak, or "weeks in a row", on each goal and in Last Week (miss 1, goal 10).
2. A reminder time per task, and Smart Add's "at 7 AM" should set it instead of staying in the name (miss 2, C1).
3. Make the ring a +1 step, in the card and in the Goals list (C6, goal 8).
4. A habit-by-day grid in the Goals tab or in Last Week (goal 8).
5. Smart Add should read "every day" as per day (C1).
6. Either count the earlier day you log, or don't let it be logged (C2).
7. Show "over" everywhere for limits, and keep the habit's name on the closed card (C3, item 8 below).
8. Say "rest day" or "next: Fri" on days a habit doesn't run (C4).

### 8. Anything else that looked broken or wrong
- **The name disappears on the closed card.** "Screen time" shows as "…" or "Scre…" while the amount stays (08b, 09a, 12a). Sure it's the app.
- **The minutes box gets focus first** when typing an amount (06c). It's a design choice, but it invites mistakes.
- **Cards seemed to vanish once.** After closing a scrolled Fitness card, only Appointments and Habits showed at the top with blank space below (11e). It didn't happen again in 12c. Low confidence.
- The "slide to type" keyboard tip is iOS, not the app.

### 9. Verdict
I wouldn't fully switch. I'd keep Tasquel for to-dos and weekly goals like the runs, and keep Streaks for my daily habits. After a week I'd probably be using Tasquel only for to-dos. What sends me back is having no streak, no 7 AM nudge, and three steps per habit instead of one.

### 10. Test file
`/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-26-release/Dev/project/TasquelUITests/SwitcherTests.swift`
