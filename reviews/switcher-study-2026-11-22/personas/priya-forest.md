# Priya (nursing student, Forest + Anki + paper planner): switcher study report

I ran for about 105 minutes instead of 60. The Mac's load average stayed between 400 and 700 the whole time, so each run took 3–5 minutes. Evidence is in `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-22/Priya/shots/`. Full-size `<name>.png` plus `<name>.txt` hierarchy for each step, and shrunk copies in `shots/small/`.

## 1. First impressions (first minute)
**Tour** (`01-tour-p1..p5`), skimmed in about 10 seconds:
- "Welcome to Tasquel / Your weekly task planner that keeps you on track."
- "Three Kinds of Task … work toward a goal like 50 push-ups … Or type it in your own words, like 'Gym 3x per week', and tap the sparkles."
- "You Decide What Happens Next."
- "Organized by Category."
- "Your Calendar, Alongside." I tapped "Let's Go!", not "Turn On Calendar Events", because I use a paper planner.

**Main screen** (`02a-main`): five cards (Errands, Work, Fitness, Study, Appointments), "Week of Nov 30", and a day strip "30 1 **2nd** 3 4 5 6".

What I thought: "This is a weekly to-do list, not a focus app. There's no Plant button, no timer, no tree. It's closer to my paper planner than to Forest."
- **Familiar:** the Study card, the week strip like a planner page, and "goal like 50 push-ups", which sounded like it could count pomodoros or Anki cards.
- **Foreign:** nothing to start a session with, and no hours or tag chart. I'd have to log after the fact.

## 2. Per goal

**Goal 1, a place for school: done with trouble (3 tries).**
- Try 1: Edit ▸ tap the Study card. Nothing (`03a-edit-tap-study-name`). Edit mode only shows delete, pin and "Hold and drag a card to move it".
- Try 2: long-press Study. Nothing (`03b-longpress-study`).
- Try 3: open Study. A pencil ("Edit Study") makes the name editable in place, with "Just this week" beside it (`04a-study-open`, `05b-typed-school`). I renamed it School and tapped the green check (`07a-renamed-school`).
- My first rename was lost because my test relaunched the app before I tapped the check (`06a`). That one is on me.

**Goal 2, the plan in my own words: done, with odd results.** Each line: type, tap sparkles ("Smart Add"), and the app answers "Added … · …".

| What I typed | What the app made | Evidence |
|---|---|---|
| "Pharmacology 6 hours this week" | "Added Pharmacology this week · one-time goal of 6h". "this week" stays in the name; 0m/6h with a **+52m** button | `07c-pharm-sparkled` |
| "Anki 150 cards a day" | "Added Anki · repeating goal of 1,050 cards". 0/1,050 with +150. That's smart: one tap a day | `08a-anki-sparkled` |
| "Read chapters 12 to 14 of Med-Surg" | "Added Read chapters 12 to 14 of Med-Surg · one-time". A plain checkbox with no count or list | `14b-medsurg` |
| "Pathophysiology exam Friday" | "Added Pathophysiology exam · one-time". Day Fri, shown "Fri" next to a little clock icon | `14c-exam` |
| "Care plan for clinical, due Monday" | "Added Care plan for clinical, due · one-time · here, as Monday had gone by", then a dialog "Added to next week / Monday had already gone by this week." [OK] [Back to This Week]. The name keeps a stray "due", and it vanishes from this week even though I need to work on it this week | `13d-careplan`, `09e` |

Two detours during this goal:
- **My test slips:** my code ran lines together and tapped "Undo Smart Add" by mistake (`08e`, `13b`). Not the app's fault.
- **A real lesson (swipe left):** I swiped left on a task to delete it. The whole page flipped to "Week of Dec 7" (`09a-swipe-left-task`). I didn't notice and added three tasks to next week (`09f`).

Deleting took 4 tries:
1. Swipe left: changed the week.
2. Long-press: nothing (`10c`).
3. The task's type/mode pill: only "TYPE / AFTER THIS WEEK / DAY … This week only", no delete (`11a0-options-0`).
4. The card's pencil: shows a trash can on each task (`12a-card-edit-mode`), with "Deleted '…'" and Undo after.

**Goal 3, one tap = one pomodoro: done easily once found.**
- The sliders icon opened the goal editor: "Target [Time] 6 h 0 m / Step [0] h [0] m / Days 5 7 / Target ÷ 7 days = 52m a step" (`14e-pharm-goal-editor`).
- I typed 25 in Step minutes. The hint changed to "**15 steps reach the Target**", but the number pad covered it on screen; I only read it in the hierarchy (`15a-step-25-typed`).
- The button became "+25m" (`15b`).
- Does it make sense? 6h ÷ 25m = 14.4, so 15 is right, but it means 6h15m. I'd rather see "15 pomodoros (6h 15m)". The word pomodoro never appears.

**Goal 4, log Wednesday: done easily.**
- +25m ×3 showed "1h 15m / 6h", and +150 showed "150/1,050" (`15d-logged-pharm-anki`).
- For chapters I used the "+" ("Add sub-task") and added Chapter 12, 13 and 14, then ticked 12. It turns green, strikes through and moves to the bottom (`16b`, `16c`). The parent stays unchecked, which is fine.

**Goal 5, 6h to 5h: done easily.**
- I changed Target hours to 5. Hiding the keyboard closed the editor and saved it; I never pressed "Save Goal" (`16d-target-5h-typed`).
- After relaunch (`17a-relaunch-check`), only the target changed: still 1h 15m, still +25m, still One-Time, Anki untouched.

**Goal 6, a pomodoro was really patho: done with trouble. The exam can't hold time.**
- "−" took it back to 50m / 5h (`17b-pharm-minus-one`).
- The exam is a checkbox, so I added a task: "Patho study 25 min" became "Added Patho study · one-time goal of 25m", with a **+4m** button (`18a`, `18b`). It read my 25 minutes as a target, not as time done.
- Tapping the progress ring did nothing (`20a`). Tapping "0m / 25m" opened the options popover (`20b`).
- Fix: in its editor I set the step to 25, then tapped +25m to get "25m / 25m" (`20c0`, `20c`). That's 5+ taps for one mistake.

**Goal 7, Thursday and Friday: done easily. The glance view is partial.**
- Thursday: +25m ×4 = "2h 30m / 5h", Anki 300/1,050 (`19c`).
- Friday: exam ticked (shows "Today", struck through), Anki 450/1,050, Chapter 13 ticked (`20e-friday-logged`).
- Glance: closed cards show "School · Completed: 2/5" with green or red dots per task (`20f-friday-overview`). There are no numbers, so I can't see 2h30 of 5h or 450 cards without opening the card. Anki shows red all week even when today's 150 is done.

**Goal 8, timer and hours per subject: not possible in Tasquel. Help was opened and didn't answer.**
- I looked at the row icons. The only clock is the exam's date marker; I hoped it was a timer. Then I looked in Settings (`21b-settings`, `21b1..5`).
- **Help, open #1:** Settings ▸ Help ▸ "How to Use Tasquel" (`22a-help`). The tabs are Q&A, Weeks, Cards, Tasks, Types, Modes, Dates. Nothing about timing or totals.
- Settings ▸ Feature Ideas lists "Stats & Charts — See how your weeks, goals and habits went" as "aren't in Tasquel yet".
- The nearest thing to Forest's weekly chart is each time goal's bar, plus ‹ for last week's view-only totals.

**Goal 9, next Monday: results different from what I expected.**

| Item | What I expected | What happened (`22c`, `22d-monday-school`, `22e-last-week-school`) |
|---|---|---|
| Pharmacology | Back at 0 for the new week, with last week's total kept | Gone from this week; last week reads "2h 30m / 5h", view only |
| Chapter 14 | Carried over | Whole task stayed behind; nothing in this week |
| Care plan | On my list | "Today" in green. Good, but it was invisible all of last week |
| Exam | Gone | Gone |
| Anki | Back at 0 | Back at 0/1,050. Correct |

Help later explained this ("A One-Time task stays behind in its week … Make it Carry Over …" and "Can I bring back a task from a past week? Yes …"). Smart Add had made everything one-time, though, and I skimmed the tour.

**Goal 10, speed: 2 taps** from opening the app to one pomodoro logged: tap the School card, then +25m. It's 1 tap if the card was left open. That's on par with Forest's Plant button, but it logs after the fact instead of timing.

**End of day one** (`18b-patho-row`): one School card holding pharm hours, Anki, the exam and chapters. Tidy, and better than my planner for the week's targets.

## 3. Translation table

| Forest / Anki / planner | Tasquel |
|---|---|
| 25-min focus session (plant a tree) | missing; "+25m" step logs after the fact |
| 5-min break | missing |
| Tag (Pharm, Med-Surg) | a task in a category card (School) |
| Weekly hours-per-tag chart | per-task bar "2h 30m / 5h"; past weeks via ‹; chart missing ("Stats & Charts" idea) |
| Daily total / timeline | missing |
| Trees, coins, forest | missing (rings and green checks only) |
| Deep Focus / phone lock | missing |
| Anki "150 due today" | repeating goal 1,050/week with +150; no today count |
| Planner exam date | task with a day ("Fri" → "Today"), 9 AM reminder the day before |
| Planner "due Monday" | the weekday becomes the day it lives on, not a deadline |
| Session history | past weeks, view only |

## 4. What I'd miss, ranked
1. A session timer that counts down 25 minutes and logs it. *Dealbreaker.*
2. The weekly hours-per-subject chart. *Dealbreaker for keeping Tasquel alone; I'd keep Forest.*
3. Seeing progress without opening cards (hours, cards today). *Annoying.*
4. A daily view for Anki ("150 today, done"). *Annoying.*
5. The tree/forest reward. *Nice to have.*

## 5. What Tasquel gives me that Forest/Anki don't, ranked
1. Weekly time targets per subject with a progress bar ("2h 30m / 5h"). I'm not sure Forest has targets per tag.
2. Exams and due dates next to study time, with reminders. This replaces part of my paper planner.
3. A repeating Anki counter that resets weekly.
4. Chapters as sub-tasks.
5. Typing in my own words (when it parses right).

Honestly: useful as a planner, but it doesn't replace the thing I open Forest for.

## 6. Ideas for the next update
- A ▶ 25:00 timer on time goals that adds the step when it ends. (4.1, goal 8)
- Weekly totals per task/category, with past weeks (Stats & Charts). (4.2, goal 8)
- Closed cards show numbers ("2h30/5h", "450/1,050"), not just dots. (4.3, goal 7)
- "a day" goals show today's share ("150 today ✓") alongside the week. (4.4, goal 7)
- Smart Add fixes:
  - strip "this week" from names;
  - "chapters 12 to 14" makes 3 sub-tasks or a 3-count goal;
  - "due Monday" becomes Carry Over with that date, visible now (Help says "due 12/12" does this);
  - "25 min" on a study task means time done, or ask. (goal 2, goal 6)
- Show "15 × 25m = 6h 15m" above the keypad. Let the unit be "pomodoros". (goal 3)
- A swipe left on a task row should delete it, or at least not flip the week. Also put Delete in the task's pill. (goal 2)
- "Move 25m to…" on a time goal. (goal 6)
- Suggest Carry Over for coursework when added with Smart Add. (goal 9)

## 7. Anything that looked broken or wrong
- **Swipe left on a task row flips to next week** (`09a`). The only cues are "Week of Dec 7" and a green house button, so I kept adding to the wrong week. High confidence this is the app; it's a design trap rather than a crash.
- **Smart Add (rules stand-in; may differ with Apple Intelligence):** "Pharmacology this week" keeps "this week" (`07c`); "Care plan for clinical, due" keeps a stray "due" and is one-time, not Carry Over (`13d`); "Patho study 25 min" became a 25m target with a +4m step (`18b`). High confidence these are the app's parsing.
- **"15 steps reach the Target" is under the number pad** while typing (`15a`; hierarchy y=568, keyboard top 583). Medium confidence.
- **Hiding the keyboard closed and saved the goal editor without "Save Goal"** (`16d`). Low-to-medium; may be intended.
- **The goal progress ring isn't tappable** (`20a`). Design.
- **Smart Add button slow to appear:** under this load it sometimes took more than 2 seconds, which caused my run-together lines. Low confidence it's the app; it's mostly the load.
- **Rename lost on relaunch mid-edit** (`05b` → `06a`). Low; my test ended before I tapped the check.

## 8. Verdict
I wouldn't switch from Forest. I might keep Tasquel next to it as a weekly planner for hours targets, exams and Anki, replacing paper. After a week, logging twice (Forest timer, then +25m here) would get old. Two things would send me back: no timer and no weekly hours chart. One-time tasks quietly staying behind on Monday (chapter 14) would make me distrust it.

## 9. Test file
`/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-22/Priya/project/TasquelUITests/SwitcherTests.swift` (test00–test22). No app code was changed.
