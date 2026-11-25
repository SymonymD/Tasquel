# Switcher study: Jamal (MyFitnessPal → Tasquel), daily nutrition numbers

All evidence (`<name>.png` and `<name>.txt`) is in `<scratchpad>/switcher-study-2026-11-24-goals/Jamal/shots/`. I made 33 runs and changed no app code.

## 1. First impressions (first minute)
The onboarding opens on "Welcome to Tasquel" / "Your weekly task planner that keeps you on track." I tapped **Skip** right away (`00-first-launch`). The main screen has five cards (Errands, Work, Fitness, Study, Appointments), a "Week of Nov 30" header, a strip of days with "1st" ringed, and each card reads "Completed: 0/0 · No tasks yet · Tap to add" (`01a-main-after-skip`).

My read as Jamal: "This is a to-do list sorted by week. MyFitnessPal opens on *today's diary*: calories goal minus food plus exercise equals remaining. Here there are no numbers, no 'Add Food' and no '+' anywhere." The one familiar thing was the date strip with today highlighted. Everything else felt foreign: it thinks in weeks instead of days, in category cards instead of meals, and in checkboxes instead of grams.

## 2. Per goal

**Goal 1, make a place for nutrition: done with minor trouble.**
- I looked for a "+" on the main screen and there wasn't one. Then I tapped **Edit**, which shows "Hold and drag a card to move it" and a **+** labelled "Add Category" (`01c-edit-tapped`).
- The sheet has "Create New Category" (`02a`). I typed "Nutrition", picked the **Food** icon from the icon menu (I had to scroll it, `05a`) and tapped "Add Category". The message read "Added Nutrition · add another, or tap ✓" (`05c`). Then ✓ and Done (`05d`).
- That's about 7 taps plus typing. Hiding "add" behind Edit cost me a try.

**Goal 2, add the six items in my own words: done, but with lots of trouble.**

Pressing Return turned each phrase into a plain **Checkbox, Carry Over** task, word for word (`08a`–`08e`, `08f-all-six`):

| What I typed | What the app made of it |
|---|---|
| "Protein 150 g a day" | Plain checkbox. No number, no unit, nothing daily. |
| "Calories under 2,300 a day" | Plain checkbox. "under" ignored. |
| "Water 3 liters a day" | Plain checkbox. |
| "5 servings of vegetables a day" | Plain checkbox. |
| "No soda this week" | Plain checkbox, Carry Over. |
| "Meal prep Sunday" | "Meal prep" on Sun, **One-Time**, with the note "Added Meal prep · one-time" and Undo (`08e`). Right day, but I want it every week, so I switched it to Repeating (`17a`). |

Turning the numbers into goals took this path:
1. The check/arrow pill, "Task options" (`08g`), shows TYPE: Checkbox / **Goal** / List and AFTER THIS WEEK: One-Time / Carry Over / Repeating. I picked Goal.
2. An inline row appeared: "Quantity ⌃", "Target", "Set" (`10a`). The unit menu offers only **Quantity / Time / Custom** (`11a`). Under Custom I typed the unit "g" ("Unit name, for example pages") and the target 150, then tapped Set (`12c`, `12d`).
3. The sliders button ("Edit goal") only said "Counts: Until Done … Repeating counts it week by week, or a day at a time." (`13a`). I went back to Task options, chose **Repeating** and reopened the editor. Now it showed "Per: Week | Day" (`14b`).
4. **Trap:** when I tapped **Day**, my 150 silently became **22** ("A Day 22", then "Today: 0 of 22 g" after Save). Calories went from 2300 to **329**, and water from 3 L to **1** (`15a`, `15cd`, `15ce`, `16d-water-a-editor`). I had to retype 150, 2300 and 3 (`16a-protein-b-retyped`). As Jamal: "I typed 150 *a day*, and the title even says 'a day'. Why is it 22?"
5. Water: I used unit L, target 3, Step 0.5, which shows "6 steps do a day" (`16d-water-b-retyped`). Vegetables: unit servings, target 5, step 1.
6. Final state: "Today: 0 of 150 g / 2,300 cal / 3 L / 5 servings", with weekday dots and "0/6 days" (`16f-veg-c-saved`, `16g`).

Each goal took about 15 taps. **"Under" can't be expressed anywhere.**

Later, after reading Help, I found the **Smart Add** sparkles button. It only appears once you type text (`240a-typed`), and out of MFP habit I had pressed Return every time. Results here, with the caveat that the simulator stand-in may understand less than Apple Intelligence on a phone:

| Phrase | Smart Add result |
|---|---|
| "Water 3 liters a day" | Good: repeating Per-Day goal of 3 liters (`241b`, `241c`) |
| "5 servings of vegetables a day" | Good: "Vegetables · repeating goal of 5 servings a day" |
| "Protein 150 g a day" | Carry-over checkbox, marked Duplicate. I saw this on screen; my test code later overwrote that screenshot. |
| "Protein 150 g a day daily" | Wrong: "repeating goal of **1** a day" (`25a-smart-0`) |
| "Log protein 150g every day" | Wrong: "goal of 1 a day" |
| "Calories under 2,300 a day" | Carry-over checkbox (`240b`) |
| "Max 2300 calories a day" | Carry-over checkbox |
| "No soda this week" | One-time |

So "g" isn't read as a unit, and "under"/"max" are ignored. I undid all of these (`25f`).

**Goal 3, log Tuesday through the day: done easily once set up.**
- For each meal I tapped the small **+** ("Type an amount"), typed the number and tapped ✓ (`17b-type-amount` shows the "Amount ___ g" field).
- Water: four taps on "+0.5". Vegetables: "+1" three times.
- End of day: "Today: 100 of 150 g", "2,150 of 2,300 cal", "2 of 3 L", "3 of 5 servings" (`18a`–`18p`, `18o`, `18p`).
- Each meal means **separate entries for protein and calories**. In MFP one food entry fills both.
- The big step buttons are "+150" and **"+2,300"**: one mis-tap logs a whole day's calories.

**Goal 4, Wednesday: protein, water and veg done; the soda was not possible.**
- Protein reached "Today: 160 g, done". Water 2.5 of 3 L. Veg "5 servings, done" (`20m`, `20o`).
- **Calories 2,600 shows "Today: 2,600 cal, done"**, with Wednesday's dot filled as a success (`20n`).
- The soda: there's no way to log that I broke "No soda this week".
  - Try 1: swipe left on the row. That **flipped to next week** ("Week of Dec 7", `19l`).
  - Try 2: long-press. Nothing happened (`20b`).
  - Try 3: tapping the title only renames it (`21c`).
  - Result: not possible.

**Goal 5, how a day over "under 2,300" looks: not possible in Tasquel, confirmed by Help.**
- Going over counts as hitting the goal ("2,600 cal, done", `1/6 days`). Staying under (Tuesday 2,150, Thursday 2,200) shows as unmet.
- Tapping a day's dot shows "Tuesday: 2,150 of 2,300 cal" with "Mark Tuesday Done" / "Clear Tuesday" (`21a`). That lets me fake an under-day as done, but there's no fix for an over-day.
- **Nothing like "remaining".** I have to do 2,300 − 1,450 in my head.
- **Help opened once (the only time),** after three failed tries: "under" in the phrase, the goal editor, and the unit menu. Path: Settings ▸ "How to Use Tasquel", tabs Q&A / Weeks / Cards / Tasks / Types / Modes (`22b-help-open`, `23-help-Types`).
- Did Help answer me? Yes, and the answer is no: "It checks itself off when you reach the target, and + keeps counting past it." It also explained the 150→22 trap ("Switching between Week and Day changes the target with it") and told me about the sparkles button.

**Goal 6, Thursday and Friday: done easily.**
- Thursday: protein 155 (done), water 3 L (done), calories 2,200 (shown as unmet), veg 4 (`26r`).
- Friday: the row says **"2/6 days"** for protein (Wed, Thu) and **"1/6 days"** for water (Thu), with filled day dots (`27j-friday-midday-top`).
- Clear at a glance. This is the best part of the app for me.

**Goal 7, the same 500 ml logged twice: done easily.**
- I tapped "−" ("Remove 0.5") once. It went 1.5 L → 1 L (`27h`, `27i`).

**Goal 8, protein to 160 from next week: done easily.**
- Tap ›, open the card, sliders, type 160, Save Goal (`28c`–`28e`).
- This week stayed at 150 (`28f`), and Monday shows "Today: 0 of 160 g" (`31d`).
- The title still says "Protein 150 g a day" (`28e`).

**Goal 9, Sunday and Monday look-back: done.**
- What I expected first: an MFP-style weekly nutrition view with a daily calorie bar chart, average protein and days over or under, then a fresh day on Monday.
- Sunday: the day-strip drop-down has a Goals tab, "4 goals not met yet", with "Protein … 2/6 days" etc. (`30a`).
- Monday: a "Last Week" sheet showed "1 done · 4 goals partway · 1 carried over", with "No soda this week" carried over (Go / Drop) (`30b`). The new week starts at 0 and protein is 160 (`31d`).
- Last week keeps its dots (`31f`).
- No averages, totals or charts. The closed card shows only "0/7 days" per goal, not today's grams (`31c`).

**Goal 10, taps to log 30 g protein: done.**
- From the main screen: open the card (1), + (2), "3" "0" (3–4), ✓ (5). That's **5 taps**, or 4 if the card is already open (`31e-logged-30g`: "Today: 30 of 160 g").
- MFP (from memory, may be out of date): about 6–8 taps plus search for a real food, or about 4 by barcode. But one MFP entry updates calories *and* protein. In Tasquel a meal is two entries, about 9 taps.

**End of day one** (`18o`, `18p`): four tidy goal rows with dots, plus two checkboxes. Clean, but no "remaining", and calories are judged backwards.

## 3. Translation table
| MyFitnessPal | Tasquel |
|---|---|
| Diary for today | Nutrition card; each goal shows "Today: x of y" |
| Daily calorie goal | Per-Day goal with a custom unit "cal". It's a minimum, not a limit. |
| "Remaining" | missing |
| Protein macro (g) | Per-Day goal with custom unit "g" |
| Water tracker | Per-Day goal in L, step 0.5. Works well. |
| Food database | missing |
| Barcode scanner | missing |
| Quick Add | "Type an amount" (+), one goal at a time |
| One food fills every macro | missing (enter each goal separately) |
| Meals (Breakfast/Lunch/…) | missing (no history of what was eaten) |
| Weekly nutrition report / charts | Day dots, "2/6 days", Monday "Last Week" roll-up. No averages. |
| Weekly weigh-in / weight graph | not tried; nothing seen for numbers over time |
| Exercise calories | missing |
| Edit or delete an entry | "−" step, or tap a day's dot to Clear it (no per-entry list) |
| Streaks | Day dots per goal (partly) |

## 4. What I'd miss from MyFitnessPal (ranked)
1. Food database and barcode: *dealbreaker*.
2. A calorie **limit** with "remaining". Over shows as "done": *dealbreaker*.
3. One entry fills calories and protein together: *annoying*.
4. Meals and a list of what I ate (to fix one entry): *annoying*.
5. Weekly averages and charts: *annoying*.
6. Exercise calories added back (half-marathon training): *annoying*.
7. Copy yesterday's meal: *nice to have*.

## 5. What Tasquel gives me that MyFitnessPal doesn't (ranked)
1. Habits and to-dos next to the numbers: Meal prep Sunday (repeating) and the soda challenge. MFP has no checklist. Moderate value.
2. Per-goal day dots and "2/6 days". At a glance I see which days I hit protein or water. Moderate.
3. The Monday "Last Week" roll-up. Small but nice.
4. Setting next week's target ahead without touching this week. Small.
5. Simple water and veg counters with no food searching. Small (MFP already has water).

Honestly, for nutrition that's little.

## 6. Ideas for the next update
- **A "limit" goal ("At most / Under").** Green while under, red when over, and never "done" for going over. Show "X left". (Ties to 4.2 and goals 4 and 5.)
- **"X to go / X left" under every daily goal,** and today's amount on the closed card instead of only "0/7 days". (Ties to 4.2 and `31c`.)
- **Return should read numbers, units and "a day".** At least offer "Make this a daily goal of 150 g?". Read "g", "cal", "under" and "max". (Ties to goal 2.)
- **Keep the number I typed when switching Week↔Day,** or ask "150 a day, or 22 a day?". Default to Per Day when the title says "a day" or "daily", and put Per in the inline Set row. (Ties to the 150→22 trap.)
- **A "meal" entry that adds to several goals at once** (calories + protein in one sheet). (Ties to 4.3 and goal 10.)
- **Recent-amount chips** (35, 45, 500 ml) in place of the full-day "+150" / "+2,300" step. (Ties to goal 3 and the mis-tap risk.)
- **A swipe on a task row shouldn't flip the week.** (Ties to goal 4.)
- **A "slip" tap for "no X" challenges.** (Ties to the soda in goal 4.)
- **Weekly averages in the roll-up** ("avg 120 g protein/day"). (Ties to goal 9 and 4.5.)

## 7. Things that looked broken or wrong
- **Going over a calorie target counts as success:** "Today: 2,600 cal, done", day filled, "1/6 days" (`20n`, `20o`). It's the app, with high certainty, and Help says it's by design. For a limit it's backwards.
- **Switching Per Week→Day divided my typed target by 7:** 150→22, 2300→329, 3 L→**1**. That last one is 0.43 rounded to 1, an odd value for liters (`15a`, `15cd`, `16d-water-a-editor`). It's the app, with high certainty. Help documents it, but it's a trap because the inline Set row only ever makes a weekly target.
- **Swiping left on a task row changed the week to Dec 7** (`19l`). It's the app, fairly sure. It was a normal XCUITest swipe on the row's text.
- **The step label says "Target ÷ 7 days = 25 a step"** when 150 ÷ 7 is about 21 (`14b`). Help explains it as rounding to an easy step, but the "=" reads as wrong math. Low severity.
- **The title doesn't follow the target:** "Protein 150 g a day" shows a 160 g goal (`28e`). Low severity, expected for free text.
- **The card header never counts goals:** "Completed: 1/6" on Sunday, even though protein was hit on two days (`30a`). Low severity, confusing.
- **Long-press on a task row did nothing visible** (`20b`). Unsure; the press may not have registered.
- **Not app bugs:** iOS's slide-to-type keyboard tip ("Continue") covered the screen once (`03b`). My test code opened Settings once by mistake (`10b`) and overwrote the first Smart Add protein screenshot.

## 8. Verdict
I wouldn't switch. I'd keep MFP for food, calories and macros. I might keep Tasquel for water, veg, meal prep and the soda challenge, because the day dots are nice. After a week I'd probably have dropped the calorie and protein goals: typing every meal twice with no food lookup, and a calorie limit that calls 2,600 "done", would send me back.

## 9. Test file
`<scratchpad>/switcher-study-2026-11-24-goals/Jamal/project/TasquelUITests/SwitcherTests.swift` (tests test00–test31; the helper scripts `run.sh` and `look.sh` are in the `Jamal` folder).
