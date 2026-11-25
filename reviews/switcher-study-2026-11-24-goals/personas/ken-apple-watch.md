# Switcher study: Ken (Apple Watch + Fitness app), Tasquel 1.2 dev build, goals run

I made no changes to the app's code. The Mac's load average sat at 250 to 550 for the whole session. That made runs slow but none hung. Screenshots and hierarchies are in `<scratchpad>/switcher-study-2026-11-24-goals/Ken/shots/` (each `<name>.png` has a `<name>.txt`).

## 1. First impressions (first minute)
I read all 5 tour pages (01-tour-1…5):
- "Welcome to Tasquel / Your weekly task planner that keeps you on track."
- "Three Kinds of Task … work toward a goal like 50 push-ups … Or type it in your own words, like 'Gym 3x per week', and tap the sparkles".
- "You Decide What Happens Next".
- "Organized by Category".
- "Your Calendar, Alongside". I skipped "Turn On Calendar Events" and tapped "Let's Go!".

The main screen (02a-main) shows "Week of Nov 30", a strip of days "30 **1st** 2 3 4 5 6", and five empty cards: Errands, Work, Fitness, Study, Appointments.

**Ken:** "It's a to-do list sorted by week, not a tracker. The 50 push-ups example and the Fitness card gave me hope. My Watch is daily rings that fill on their own; this is a weekly checklist I fill myself. Weekly targets do suit my doctor's 'strength 3 times a week', which my rings don't do. Familiar: rings and progress circles. Foreign: everything is typed, and the unit is the week, not the day."

## 2. Per goal

**Goal 1: a place for the targets. Done easily.**
- Fitness doesn't fit sleep and weigh-ins, so I made a new card.
- Steps: Edit → + ("Add Category") → "Create New Category" → typed "Health" in "Category name" → changed the folder icon to "Heart" → "Add Category".
- It confirmed "Added Health · add another, or tap ✓".
- Evidence: 02c-edit, 03a-add-category, 03b-typed-health, 03d-icon-picker, 03e-heart-picked, 03g-main-with-health.

**Goal 2: the five targets. Done with trouble.** Each was typed in the Health card's "Add Task" field, then I tapped the sparkles button ("Smart Add"). For each, what the app made of it:

- **"Close my exercise ring every day (30 min)"** (04d, 04e)
  - Note: "Added Close my exercise ring ( ) · repeating goal of 30m a day".
  - Title: **"Close my exercise ring ( )"**, with empty brackets left over.
  - Settings: A Day = Time 0h 30m; Per = Day; Days = Every Day; Step empty, "One step does a day: 30m".
  - Shows "Today: 0m of 30m" and "0/6 days". It was set up on Tuesday, so it only asks for 6 days, not 7.
  - One tap: **+30m**, the whole day. Counts each day, as dots.
  - I fixed the title by tapping it and deleting the brackets (08c-renamed).
- **"10,000 steps a day"** (05-p2-smart)
  - Note: "Added Steps · repeating goal of 10,000 steps a day".
  - Settings: Custom 10000; Unit "steps"; Per Day; Every Day; Step "Auto", "One step does a day: 10,000".
  - One tap: **+10,000**. Counts each day, as dots.
- **"Strength training 3 times a week"** (05-p3-smart)
  - Note: "Added Strength training · repeating goal of 3".
  - Settings: Quantity 3; Per Week; "Target ÷ 7 days = 1 a step".
  - One tap: **+1**. Counts the week, as a bar "0/3".
- **"Sleep 7 hours a night"** (10-p4-smart, also 07-p4-smart)
  - Note: "Added Sleep · repeating goal of 7h a day".
  - Settings: Time 7h 0m; Per Day; Every Day; "One step does a day: 7h".
  - One tap: **+7h**. Counts each day, as dots.
- **"Weigh in every Monday"** (10-p5-smart, 07-p5-smart)
  - A dialog: "Added to next week / Monday had already gone by this week." with [OK] [Back to This Week].
  - Note: "Added Weigh in · repeating · here, as Monday had gone by".
  - It's a repeating checkbox for "Mon", with nowhere to put a number.

Trouble along the way:
- **Sleep phrase.** My first try went in as a plain checkbox. That was my test's fault: it tapped "Undo Smart Add" instead of the sparkles.
- **Swipe to delete moved the week.** To delete that checkbox I swiped left on the row, as in Mail or Reminders. That **moved the app to "Week of Dec 7"** (07a-sleep-swiped). My next two Smart Adds then quietly went into next week. The only cue was the field's placeholder, "Add Task · Next Week" (07-p4-smart, 07-p5-smart).
- **Finding delete.**
  - Long-press did nothing (08d).
  - The card's pencil showed a trash button per task, which worked (09a, 09b).
- **Duplicates.** Adding Sleep and Weigh in again this week left next week with two Weigh ins, both tagged "Duplicate" (10-p5-smart, 17e-next-week-after-2). I deleted one on Monday (21d).

**Goal 3: connect to the Watch or Health. Not possible in Tasquel.**
- **What I expected:** a "Connect to Apple Health" switch in Settings, or a "Source: Health" choice where the goal's unit is set.
- **Try 1:** the goal's unit menu offers only "Quantity / Time / Custom" (11b-unit-menu).
- **Try 2:** Settings has Appearance, Week, Reminders, Categories, Calendar, Help, Feature Ideas, Support, About. Nothing about Health (11c-settings-1…4). Health isn't among the Feature Ideas either.
- **Try 3, Help ▸ "How to Use Tasquel" ▸ Q&A** (opening Help #1): nothing on Health or the Watch. The closest line is "Your tasks stay on this device: Tasquel doesn't share or sync them" (12a-help-1…).
- Help didn't answer this.

**Goal 4: Tuesday's numbers. Done easily, after Help.**
- Help #2: the Types tab, "Goal" paragraph (13a-help-types). It answered: "For an exact amount… tap the small + beside the step… type it and tap ✓". It's one paragraph of about 300 words, though.
- Exercise: + → minutes field already focused → "34" → ✓. Result "Today: 34m, done", 1/6 days.
- Steps: + → "8240" → ✓. Result "Today: 8,240 of 10,000 steps".
- Sleep: + → tap the hours field "6" → tap the minutes field "30" → ✓. Result "Today: 6h 30m of 7h".
- Evidence: 13b-ring-b-typed, 14a-ring-c-added, 14b-steps-c-added, 14c-sleep-b-typed, 14d-health-today-1/2.

**Goal 5: Wednesday and Thursday. Done with trouble.**
- **Wednesday:** 41 min typed, and Strength +1 → 1/3.
- **Wednesday's sleep didn't go in.** My test tapped a + that was half under the bottom bar.
  - On Thursday I tapped Wednesday's dot: "Wednesday: nothing yet" [Mark Wednesday Done].
  - That records the 7h target, not my 7h10. There's no way to type an amount for a past day.
- **Steps:** I deliberately typed Wednesday's 11,300 on Thursday morning, to set up goal 8. It landed on Thursday.
- **Thursday:** 20 min, 6,000 steps, and sleep with one tap on "+7h" → "Today: 7h, done".
- Evidence: 15c…15f (Wednesday), 15h…15m (Thursday), 16a-sleep-wed-dot, 16b-sleep-wed-marked.

**Goal 6: Friday summary. Done with trouble.**
- The closed card reads "Close my exerc… 2/6 days · Steps 1/6 days · Strength training 1/3 · Sleep 2/6 days" (16c-fri-main).
- Tapping the day strip opens a drop-down. Its Goals tab says "4 goals not met yet", with the same counts (17a).
- **On track?** The app never says, so I did the sums myself. With Friday to Sunday left:
  - the ring can reach 5/6 at best;
  - steps 4/6 at best;
  - sleep 5/6 at best;
  - strength needs 2 more in 3 days, which is still doable.
  - So: no, except strength.
- **Days at 10,000 steps:** the app says **1**. But at that point the filled dot was Thursday, the wrong day, because of the mistake (16d-fri-health-1).

**Goal 7: next week 12,000 steps and strength ×4. Done easily.**
- › next week → the Steps sliders → Target 12000 → Save Goal. Then Strength 3 → 4.
- No question asked. This week stayed at 10,000 and 1/3; next week shows 12,000 and 0/4.
- Evidence: 17b, 17c-steps12k-a/b/c, 17d-strength4-*, 17e-next-week-after-1/2, 17f-this-week-check-1.

**Goal 8: move Wednesday's steps off Thursday. Done with trouble, and only partly fixed.**
- **Try 1:** Thursday's dot shows "Thursday: 17,300 of 10,000 steps" with only [Clear Thursday] (18a).
- **Try 2:** Wednesday's dot shows "Wednesday: nothing yet" with only [Mark Wednesday Done].
- **Try 3:** + types an amount for today only.
- I cleared Thursday and marked Wednesday done (19b, 19d). The result:
  - Wednesday now says "10,000 of 10,000 steps", not 11,300 (19e).
  - Thursday's real 6,000 is gone.
- The count of days met is right; the numbers are wrong.

**Goal 9: Monday, 214 lb, last week and the new week. Done with trouble.**
- **What I expected first:** the Fitness app's Monday summary, with totals, averages and how many days I closed each ring.
- **The first open** showed a "Last Week" sheet: "0 done · 4 goals partway". Its Goals tab lists Close my exercise ring "2 of 6 days", Steps "1 of 6 days", Strength training "1 of 3", Sleep "2 of 6 days" (20a-mon-first-open, -2).
- **The sheet appears once only.** It comes back from the drop-down's "Last Week" (23c). There:
  - Done tab: "Nothing checked off last week";
  - Carried Over and Left Behind: "Nothing carried over" and "Nothing left behind".
- **No totals, no averages.** "0 done" reads like I failed, even though I met some days.
- **‹ last week** shows the dots and bars but no numbers (23e).
- **The new week** is right: "Today: 0 of 12,000 steps", Strength "0/4" (21c).
- **Weight:** the "+" beside Weigh in is "Add sub-task". I typed "214 lb" as a sub-task and ticked Weigh in (22a, 22c, 23a). Problems:
  - The weight is a checkbox item, not a number.
  - **The week after shows Weigh in with "214 lb" again** (23f-week-after).
  - There's no history.

**Goal 10: would I keep typing what the Watch knows? Counted.**
- Logging a day's steps:
  - tap the closed Health card (1);
  - the + beside "+10,000" (1);
  - "8240" (4);
  - ✓ (1).
  - That's **7 taps**, or 8 for a five-digit number like 11,300.
- If I only care that I made it: 2 taps (open the card, "+10,000"). But then the number is wrong.
- All four daily numbers come to about 20 taps a day:
  - ring 4;
  - steps 7;
  - sleep 7 (+, hours field, digit, minutes field, 2 digits, ✓);
  - strength 1.
- The Watch needs 0.
- **Ken:** "No. Not every day, for numbers my wrist already has."

**End of the first day** (14d-health-today-1/2, plus the closed card in 15a-wed-launch): one tidy Health card with "Today: 34m, done", "Today: 8,240 of 10,000 steps", "0/3" and "Today: 6h 30m of 7h". It's clear and calm. I'd look at it again tomorrow mainly for the strength count.

## 3. Translation table

| Apple Watch / Fitness | Tasquel |
|---|---|
| Exercise ring (30 min, fills itself) | Time goal Per Day, 30m; day dots; "Today: 34m, done"; typed by hand |
| Move ring (600 cal) | Not tried; would be a Custom goal typed by hand |
| Stand ring | Missing |
| Steps, counted automatically | Custom goal, unit "steps", Per Day; typed by hand |
| Sleep, tracked automatically | Time goal 7h a day; typed by hand; no "last night" idea |
| Workouts logged by the Watch | "+1" on a Per Week quantity goal, bar 0/3 |
| Connect to Health | Missing |
| Monday weekly summary | "Last Week" sheet on the first open: days met per goal, no totals or averages |
| Awards and badges | Missing (a task checks itself off; the card's ring fills) |
| Trends and history | ‹ past weeks, view only, dots without numbers; "Stats & Charts" is only listed as a Feature Idea |
| Weight in Health, with a chart | A sub-task "214 lb" under a repeating checkbox; comes back next week; no history |
| Changing a goal from a date on | Edit next week's goal; this week stays as it was (works well) |
| Fixing a wrong day | A day's dot: "Mark … Done" (records the target) or "Clear …" only |
| Ring reminders ("you can still close it") | Missing; reminders are only for tasks with a date |

## 4. What I'd miss from the Watch and Fitness, ranked
1. **Automatic steps, exercise and sleep.** *Dealbreaker.*
2. **Real numbers per day, including fixing a past day.** The 11,300 became 10,000 and the 6,000 was thrown away. *Annoying.* As an accountant, this bothers me.
3. **A weekly summary with totals, averages and an "on track" hint.** *Annoying.*
4. **A weight log with a trend.** *Annoying.*
5. **Awards and the "close your ring" nudge.** *Nice to have.*
6. **The Move and Stand rings.** *Nice to have.*

(My knowledge of the Fitness app may be out of date. For example, I'm not sure whether watchOS now offers a weekly workout-count goal.)

## 5. What Tasquel gives me that the Watch and Fitness don't, ranked
1. **Weekly targets as first-class goals.** "Strength 3 times a week" as 1/3, and changing it next week without touching this week. I'd value this most, because my doctor speaks in weeks.
2. **All the doctor's targets in one card**, including sleep and the weigh-in, which my rings don't hold.
3. **Smart Add understood plain English** for all five phrases (with the stand-in parser here).
4. **Health next to the rest of my week** (errands, appointments). Little value for me so far.

Honestly, it's modest: items 1 and 2 are the only real draws.

## 6. Ideas for the next update
1. **Optional read-only Apple Health import** for steps, exercise minutes, sleep and weight, filling a goal's days. Ties to item 4.1 and goals 3 and 10. This alone would make me stay.
2. **Let a past day's dot take a typed amount**, plus "Move to another day". Ties to item 4.2 and goals 5 and 8.
3. **A day picker on "Type an amount"**, defaulting to today, so "last night" or "yesterday's steps" can go on the right day. Ties to goal 5.
4. **Totals and an on-track hint in the Last Week sheet and the Goals drop-down**, for example "Steps: avg 8,500 · 1 of 6 days" and "needs 2 more in 3 days". Count met days as wins rather than "0 done". Ties to items 4.3 and goals 6 and 9.
5. **A Measurement task type**, such as "Weigh in: 214 lb", that shows last time's value and a trend and doesn't copy the old value forward. Ties to item 4.4 and goal 9.
6. **Swiping on a task row shouldn't change the week**, or should offer Delete as Mail and Reminders do. Ties to the goal 2 mis-swipe.

## 7. Things that looked broken or wrong
- **Leftover "( )" in the title.** "Close my exercise ring ( )" was made from "…every day (30 min)" (04e-phrase1-sparkles). Very likely the app: I checked the typed text in 04d. But this was the simulator's stand-in parser, so a phone with Apple Intelligence may differ.
- **Left swipe on a row switches to next week** (07a-sleep-swiped). The following Smart Adds went into next week, with only the placeholder "Add Task · Next Week" to warn me (07-p4-smart, 07-p5-smart). This caused the duplicate Weigh in. Fairly sure it's the app's design: the gesture was a plain swipe on the row's text, as a person would make.
- **A past day can only be marked done or cleared.** "Mark Wednesday Done" records the target (10,000 / 7h), not the real amount, and "Clear Thursday" deletes the 6,000 (19a, 19e, 16a). Sure; this is how the app works.
- **"214 lb" comes back the following week** as a sub-task of the repeating weigh-in (23f-week-after). Sure; it's how sub-tasks repeat, but wrong for a measurement.
- **The Last Week sheet says "0 done" and "Nothing checked off last week"** even though I met targets on several days (20a, 23d-lastweek-Done). It's misleading in tone, not a bug.
- **Not app bugs, from my test code:**
  - the "no Smart Add" on the sleep phrase in run 06 (my matcher tapped "Undo Smart Add");
  - Wednesday's sleep + not registering (a tap partly under the bottom bar);
  - Help's "Done" not tapping (Settings' own Done sits behind it).

## 8. Verdict
- **Would I switch?** No. I'd keep the Watch for anything it counts.
- **Would I still use it after a week?** Maybe, for strength sessions and the weigh-in. I wouldn't type steps, exercise and sleep every day.
- **What would send me back:** typing about 20 taps a day of numbers my Watch already has, and fixing a wrong day that loses the real figures.
- **What would win me over:** a Health import that fills the dots. With it, the weekly view and the "from next week" goal changes would make Tasquel my doctor's-orders dashboard.

## 9. Test file
`<scratchpad>/switcher-study-2026-11-24-goals/Ken/project/TasquelUITests/SwitcherTests.swift` (tests test00 to test23)
