# Switcher study: 6 new people try Tasquel 1.2's goals with new kinds of goal

**Date:** Tuesday, 2026-11-24 · **Build:** `release-1.2` at 40bf47b plus the uncommitted work since. That includes the 11-23/24 goal work:
- Week | Day goals and their dots;
- the "Today:" line and the day dialog;
- a first week counted from the day a goal is set up;
- Last Week's Goals group;
- "Counts: Until Done" for carry-over goals;
- the small + for typed amounts;
- Smart Add opening a goal's settings.

**Aims:** after two goals studies with fitness, study, health, projects, money and practice, try goals people keep in other ways:
- learning streaks;
- numbers a smartwatch already counts;
- hours per client with a cap;
- nutrition limits and units;
- a job hunt's counts with the names behind them;
- a family chore chart.

## How it was run
- **Six new AI testers,** each with a persona, an old app and about 10 goals from how they keep track there.
- **Two at a time** (another session's simulator was running), each on their own iPhone 17 Pro (iOS 26.3) with throwaway data.
- **Smart Add ran its rules only** (`-smartAddRules`). The phrases testers flagged were probed in a test afterwards: `verification-notes.md`.
- **Day one was Tuesday, Dec 1** (the last two studies used Wednesday). Testers came back through Monday, Dec 7; Grace also came back on Saturday.
- **Testers learned only from the screen.** Every claim was checked: `verification-notes.md`.

| Tester | Persona | Coming from | Goals | Judges it by |
|---|---|---|---|---|
| Sofia | 31, physical therapist, learning Portuguese | Duolingo (412-day streak), Anki | 15 min daily, 100 cards a day, podcast Mon/Wed/Fri, 40 words a week | "Will it keep me showing up every day?" |
| Ken | 52, accountant | Apple Watch, Fitness rings | exercise 30 min a day, 10,000 steps, strength 3×, sleep 7h, weigh-ins | "Does it fill in from my Watch?" |
| Amara | 34, freelance designer | Toggl Track | hours per client per week, admin "no more than" 4h, deep work 3h a day, 6h by a date | "Where did my hours go, per client?" |
| Jamal | 41, PE teacher | MyFitnessPal | protein 150 g a day, calories *under* 2,300, water 3 L, veg, no soda | "My daily numbers without a food database?" |
| Lena | 27, job hunting | a Google Sheet | 10 applications a week (which ones), 5 messages a day on weekdays, coffee chats, follow-ups | "Does it keep me honest like my sheet?" |
| Grace | 44, school bus driver, mom of two | a sticker chart on the fridge | each kid's chores, piano 4 days, reading, 10 stickers for $5 | "Can the kids and I see who did what?" |

## The headline
**No one would switch from their old app, but each would keep Tasquel as the weekly board beside it.** The specialist app keeps doing the specialist job: Toggl's timer, MyFitnessPal's food database, the Watch's counting, Duolingo's streak, the sheet's rows, the fridge the kids walk past. Tasquel keeps the week's goals and the to-dos around them.

**The new goals mostly worked:**
- Week and Day were right for nearly every phrase Smart Add read.
- Typed amounts and the "Today:" lines made sense to all six.
- Five testers used a day's dot to see or fix a day.
- Changing a target for next week only (Ken, Jamal, Amara) worked.

**Three gaps came up again and again:**
- Last Week leading with "0 done";
- a swipe on a row changing the week;
- goals that aren't a "reach this many": limits, named days, totals across goals.

| Tester | Keeps it for | Keeps the old app for | What sends them back |
|---|---|---|---|
| Sofia | planning the Portuguese week (podcast, words, the call) | the daily habit: streak, 8 PM reminder | a silent evening, "0 done" on Monday, no streak |
| Ken | strength 1/3, the doctor's weekly targets in one card | steps, exercise, sleep (the Watch counts them) | ~20 taps a day of numbers the Watch has |
| Amara | a retainer board: "Northwind 10h 45m / 15h" on the closed card | timing, billing, reports | typing every hour twice; no timer, no totals |
| Jamal | water, vegetables, meal prep, the soda challenge | food, calories, macros | a calorie limit that calls 2,600 "done" |
| Lena | the pace: weekly counts, green when hit, follow-ups that carry | the pipeline (company, role, date, status) | the count and the names drifting apart |
| Grace | her own record of reading and piano minutes | the fridge chart the kids see | counting stickers by hand on Saturday |

## What Tasquel gives them that their apps don't
1. **The week as the unit, with goals beside to-dos.** All six:
   - Ken: "my doctor speaks in weeks";
   - Lena: "the automatic weekly reset plus the Last Week review";
   - Sofia: "all my Portuguese in one place";
   - Jamal: habits next to numbers.
2. **A glanceable board.** Amara: the closed card ("genuinely glanceable"). Lena: the Goals drop-down as her header row, green when hit.
3. **Day dots, with a day's amount a tap away.** Five testers: "Thursday: 3 of 5", "Tuesday: 2h 15m of 3h", Grace's "Clear Friday" ("easier than peeling a sticker").
4. **Changing next week without touching this one.** Ken, Jamal and Amara (Amara's "next week only" also changed the weeks after).

## Bugs found and confirmed
| # | Bug | Seen by | Where | Fix |
|---|---|---|---|---|
| 1 | **A number the rules can't read becomes a Day goal of 1:** "Log protein 150g every day" → 1 a day; "5 LinkedIn messages a day on weekdays" → 1 a day on 5 days | Jamal, Lena | `TaskTextHints.refine`: `dayCount` makes a Day goal of 1 when the words have no amount it read | Don't make a count of 1 when the words hold a number it didn't read |
| 2 | **Units not read:** "150 g", "150g", "coffee chats", "LinkedIn messages" ("grams", "calories" work) | Jamal, Lena | `unitAmount` | Read g, kg, ml, L, cal, kcal, lb, oz; a word before a plural noun |
| 3 | **Names lose what's counted or keep stray marks:** "Apply to" (10 jobs a week), "Close my exercise ring ( )", "Ella for allowance" | Lena, Ken, Grace | `title(_:without:unit:)`, `cleanTitle` | Empty brackets go; a name ending in to/for/on/of keeps its unit ("Apply to jobs") |
| 4 | **Week → Day made 3 L a week 1 L a day** (0.43 rounded up to a whole number) | Jamal | `ChecklistTask.target(_:from:to:days:kind:)` | Whole numbers only for shares of 10 or more; else to 2 places |
| 5 | **The Auto step hint states false arithmetic:** "Target ÷ 7 days = 3h a step" for 15h | Amara, Jamal (and Walt, 11-23) | `goalStepHint` | "15h ÷ 7 days, rounded: 3h a step" |
| 6 | **VoiceOver hears a closed card as "0 of 5 tasks complete",** not its goal amounts | Amara | `CategoryCard.swift:334` | Add each goal's amount to the card's value |

## By design, but it tripped people
| Rule | Testers | What happened |
|---|---|---|
| **Last Week leads with "0 done"** when goals were only partway | **Amara, Ken, Sofia, Grace** (and Walt, 11-23) | "after an 18-hour week"; "stung"; "the kids did a lot". The Goals group under it was liked. |
| **A swipe on a task row changes the week** | **Ken, Jamal, Lena** (fourth study running) | expecting Delete; Ken's next two Smart Adds went into next week |
| **A Day goal's days are a count, not named days** | **Sofia** (M/W/F), **Amara, Lena** (Mon–Fri) | Tuesday asked "Today: 0 of 1" for a Mon/Wed/Fri podcast |
| **Goals only "reach"; nothing caps** | **Amara** (admin ≤ 4h), **Jamal** (calories < 2,300: "dealbreaker") | 2,600 calories "done"; the admin cap she kept under was Left Behind |
| **Small counts step by 2** (10 a week ÷ 7, made friendly) | **Lena** (jobs), **Grace** (stickers) | both typed Step 1 |
| **A past day's dot only marks done or clears** | **Ken** (11,300 steps became 10,000; Thursday's 6,000 lost) | no amount for a past day |
| **Type an amount on a time goal starts in minutes** | **Amara** (and Hannah, 11-23) | "2" meaning hours would log 2 minutes |
| **"Completed: 0/5" on a fully done day** | Sofia, Jamal | the card counts tasks finished for the week |
| **A goal made with the options' Set row is Per Week** | Jamal | switching to Day divided his 150 a day by 7 |
| **Changing a goal in a later week changes the weeks after it** | Amara | "12 hours next week only" |

## What they'd miss (ranked across the panel)
1. **Automatic numbers:** Health for Ken (dealbreaker), a timer for Amara (dealbreaker), Duolingo logging itself for Sofia.
2. **Limits** ("under", "no more than"): Jamal (dealbreaker), Amara.
3. **Streaks and a reminder at a time:** Sofia (both dealbreakers).
4. **Totals across goals:** Amara's week per client, Grace's stickers per kid, Lena's count tied to the names.
5. **A shared or visible board:** Grace's fridge (dealbreaker), the kids marking their own.
6. **A record behind the count:** Lena's application rows, Ken's weight log, Jamal's meals.

## Recommendations
**For 1.2, small:**
1. Fix bugs 1–6.
2. **Last Week leads with what got done.** "4 goals partway: 15 of 24 days hit" before "0 done", and the Done group points to Goals when it's empty but goals moved.
3. **A past day takes an amount.** The day dialog gets "Type an Amount" for that day, beside Mark Done and Clear.
4. **Hours first** in Type an amount when the goal's step is an hour or more.

**For 1.2 or 1.3 (your call):**
5. **Named days for Day goals** (Mon–Fri, Mon/Wed/Fri): the Days row picks days, and Smart Add keeps the ones it reads.
6. **A swipe on a task row doesn't change the week** (or offers Delete). This is the fourth study running.
7. **Limit goals:** "under", "no more than", "max". Green while under, never "done" for going over, and kept-under counts as met in Last Week.
8. **Small counts step by 1** (Week goals of 14 or fewer things).

**For 1.3 and later:**
- totals per card (hours per client, stickers per kid);
- Health (planned);
- a timer;
- streaks and reminders at a time;
- a log behind a count;
- measurements (weight, blood pressure);
- a kid-safe or shared view.

## Limits
- The testers are AI personas following goal lists, not people. What they know of their old apps comes from training and may be out of date (several said so).
- Smart Add ran its rules only. Apple Intelligence on a phone may read some phrases differently ("150 g", "coffee chats").
- Day one was Tuesday, Dec 1, and testers came back through Monday, Dec 7: one week change.
- One device size, default text size.
- The Mac was loaded (load averages 250–550 at times).

## What happened next
**The user's choices (2026-11-24, morning):**
- Fix all six bugs.
- Make all four small changes: Last Week leads with progress, a past day takes an amount, hours first, small counts step by 1.
- Add **named days** and **limit goals** in 1.2.
- **Leave the row swipe** as it is (it still changes the week).

**Built that morning:**
- Bug 3 was fixed for names ending in "to/for/of" ("Apply to jobs") and empty brackets. "Ella for allowance" was left as it is: the general rule would also have made Rosa's "Read 50 pages a week for book club" into "Read pages for book club".
- The editor got an **Aim** row (Reach | Stay Under).
- The Days menu got **Weekdays**, **Weekends** and **Pick Days…**, which shows letter toggles.
- A day's dot offers **Type an Amount for <day>**.

All 541 unit tests pass, including the new ones.
