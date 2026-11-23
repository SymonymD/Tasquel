# Switcher study: 6 people try Tasquel 1.2 goals on day one

**Date:** Sunday, 2026-11-22 · **Build:** `release-1.2` at 778b1e8 plus the uncommitted work since (step 2's sync fix, step 3 links, the 2026-11-20 goal rules) · **Aims:** how people who track goals in other apps adapt to Tasquel's goals, what the goals give them that their apps don't, and what 1.2 should change.

## How it was run
- Six AI testers, each with a persona, an old app, and about 10 goals taken from how they track things there. **Focus: goals only.** Each tester's week leans on one kind of goal: fitness, studying, health habits, projects, saving money and reading, practice time.
- Each had their own simulator (iPhone 17 Pro, iOS 26.3), with throwaway data, so each run continued from the last.
- **Smart Add ran its rules only** (`-smartAddRules`), not Apple Intelligence. On a phone the model runs first, so some misreads below may not happen there. The rules are the floor: what anyone gets when the model is unavailable or unsure.
- **Day one was Wednesday, Dec 2,** set with the clock hook. It was picked midweek on purpose: the 11-14 study ran on a Saturday, and "this week's day has passed" dominated it. Testers came back on Thursday, Friday, Sunday and the next Monday.
- Testers learned only from screenshots and the accessibility tree: no source, docs or tests.
- **The Mac was overloaded:** load averages of 300–770, with up to seven simulators booted (four of them outside the study). Sessions took 95–130 minutes, not 60. One claim (Marcus's Undo) turned out to be this lag.
- Every bug claim was checked against the code or the screenshots: `verification-notes.md`.

| Tester | Persona | Coming from | Tracks | Tour / Help |
|---|---|---|---|---|
| Dev | 26, ecology PhD student, runner | Streaks (2 years), Strava | runs (km), gym sessions, push-ups, water | skips the tour; Help after 3 tries |
| Priya | 21, nursing student, pharmacy shifts | Forest + Anki (2 years) | study hours per subject, flashcards, coursework | skims; Help when stuck |
| Walt | 67, retired electrician, after a heart stent | a paper chart on the fridge | 30 min walks, 8 glasses, pills morning and night, PT 3×/week | reads every page; Help freely, does what it says |
| Hannah | 38, freelance copywriter, novelist | Notion (4 years) | novel word count, billable hours, client deliverables | reads the tour; Help freely |
| Rosa | 45, office manager, mom of two | Apple Reminders | $150 a week toward $3,000, pages for book club, no-spend days | skims; Help when stuck |
| Marcus | 29, product manager | Todoist (5 years) | guitar and Spanish practice minutes, songs learned | skips the tour; Help after 3 tries |

Dev and Marcus are re-runs of the 2026-11-14 testers (same people and old apps, new goals that are all about tracking amounts).

Full reports: `personas/`. Tests: `tests/`. Key screenshots, each with its accessibility tree: `evidence/`.

## The headline
**No one would switch, but all six would keep Tasquel for weekly totals beside their old app. And all six tried to log an exact amount (6.5 km, 25 minutes, $40, 1,250 words) and couldn't.**

| Tester | Keeps it for | Keeps the old app for | What would send them back |
|---|---|---|---|
| Dev | weekly mileage ("16.5/25 km") | daily habits, streaks, Strava | no streak; every real run means editing the goal; nothing says today is done |
| Priya | a weekly planner: hours targets, exams, Anki | the 25-min timer and the hours-per-subject chart | logging twice (Forest, then +25m); one-time tasks quietly staying behind |
| Walt | maybe the PT count and the week's sums | the fridge chart: which days, morning and night pills | "the doctor asks about days"; not knowing if he took tonight's pill |
| Hannah | the morning word counter, the weekly client checklist | laptop planning, billable-hours log, invoicing | no typed amounts; no laptop; a type change that wiped 1,250 words |
| Rosa | the trip-fund total and book-club pages | the Friday 9 AM transfer alert, bills, Siri | no time alerts; no typed amounts ("I'd drift back to my note") |
| Marcus | guitar and Spanish weekly minutes | everything else: Today view, Quick Add, reminders | another week of fiddling to log "25 minutes"; a goal vanishing on Monday |

## What Tasquel gives them that their apps don't
1. **Weekly goals that add themselves up, with units.** All six. "1h 20m / 2h" (Marcus: "exactly what I faked with '(30 min)', and the reason I'd keep the app"); "150/3,000 dollars" (Rosa: "this could replace my note"); "Goal bars with no formula" (Hannah); "It adds up the week for me" (Walt); "16.5/25 km… item 1 is the real draw" (Dev); "2h 30m / 5h" per subject (Priya).
2. **The week handles itself.** Five testers. Repeating goals come back at zero on Monday, carry-over goals come along with their progress, and finished one-offs drop off. Hannah: "The novel arrived on Monday with 2,750 words… Notion needs date filters and manual moving." Walt: "A fresh sheet every Monday with all my rows already on it." Rosa and Marcus predicted Monday exactly.
3. **Two taps to log, and past weeks kept.** Marcus and Hannah logged a session in 2 taps; Dev, Rosa, Walt and Marcus valued last week being there as it was. Smart Add's "15 min every day" → a 1h 45m weekly goal stepping by 15m (Marcus: "genuinely clever") and "every weekday" → Days 5 worked as hoped.

**What this means for 1.2:** the 11-14 study found Tasquel's role as a weekly routine layer next to a main app. This one narrows it: **the weekly total is the draw**, for every kind of goal tried. Nobody wanted it to become a habit app, a timer or Notion. They wanted the total to be easier to feed (an exact amount), easier to see (on closed cards, in a summary) and to say a little about the days inside the week.

## Since the last study
- **Dev hit the goal editor overflow again.** The 11-14 fix covered switching a goal to Custom with the editor open; it missed opening the editor on a goal that already has a custom unit, which is every Smart Add goal with a unit. Three more testers hit it this time (bug 1).
- **Dev's "Done, 8 of 7"** (a typed Step of 1 rewrote the target) is half-answered. Typing both Step and Target now keeps both, and the "Already … saving marks it done" warning works (Walt saw it). But a typed Step still rewrites a target Smart Add made, and it caught Dev and Walt on three goals (see "By design").
- **Marcus found Smart Add himself.** On 11-14 he never found it until Help; this time he saw the sparkles appear while typing and used it from the second try. Return adding the literal text still caught him and Dev.
- **The same asks came back:** row swipes flip the week (4 testers both times), history and streaks (4 then, 5 now), time of day and reminders (3 both times), goal amounts on closed cards (Dev then, 4 now), monthly repeats (on the 1.2 plan).
- **Carry Over and bring-back worked for everyone who used them** (Hannah, Marcus, Rosa). No one was hurt by "Until" dates this time; Hannah used one as a due date on purpose.

## Bugs found and confirmed
| # | Bug | New in 1.2? | Seen by | Where | Fix |
|---|---|---|---|---|---|
| 1 | **The goal editor runs off the card with a custom unit** ("gla", "wo…", Save Goal cut off at the right; frames end at x 430 on a 402 pt screen) | no (the 1.1 fix missed this path) | **Dev, Walt, Rosa, Hannah** | `TaskRowCard.swift:257` `unitNameFitsBesideTarget` says "fits" while the form isn't measured yet (`goalFormWidth == 0`), and the form is then measured (`:1527`) with the row already overflowing, so it keeps fitting | Measure the room the form is offered, not its content, and treat "not measured" as not fitting; extend `testEditGoalWithCustomUnitFits` to open the editor on a goal saved with a custom unit |
| 2 | **A goal's count wraps mid-number:** "3,500/20,0" then "00" | no (since 1.1.1) | Hannah | `TaskRowCard.swift:1361` `goalAmount`: the fraction has no `.fixedSize()`, so beside the bar and a unit ("words") it wraps instead of the bar giving way | `.fixedSize()` on the fraction |
| 3 | **Smart Add's rules misread goal phrases** (table below) | no | **all six** | `ParsedTask.swift` | per phrase, below |

What Smart Add's rules made (on a phone the model may do better; these are the rules' answers):

| Typed | Made | Tester | Cause | Fix |
|---|---|---|---|---|
| "No-spend days: 3 this week", "Billable hours 25 this week" | a goal of 3 "**this**"; "Billable hours week", 25 "this" | Rosa, Hannah | a word of 3+ letters ending in "s" is a plural unit (`:378`), and "this" ends in "s" | add "this" (and "his", "less", "plus") to `skip` (`:365`) |
| "Run 20 km a week", "Read 50 pages a week for book club" | one-time "Run **a week**", "Read **a week** for book club" | Dev, Rosa | "a week" after an amount isn't read (`:578`, `:718`) | an amount with "a/per/each week" or "weekly" is the week's total, repeating, and the phrase leaves the name |
| "Pharmacology 6 hours this week", "Practice guitar 1 hour 30 minutes this week" | "… **this week**" left in the name | Priya, Marcus | "this week" is removed only after a count (`:745`) | remove "this/a/per week" after an amount too |
| "Save $150 a week", "Trip fund $3,000 by June" | plain checkboxes | Rosa | "$150" isn't read (the number needs a space before it, `:370`); "by June" isn't a date | "$N" is an amount with the unit "$"; "by June" goes with the 1.2 far-off dates plan |
| "Push-ups 50 a day" | a checkbox | Dev | "50 a" isn't an amount (`:370`); "a day" counts need x/times (`:707`) | "<name> N a day" reads N a day, the name as the unit |
| "blood pressure pills morning and night" | a one-time checkbox | Walt | "twice a day", "every morning" are read; "morning and night" isn't (`:702`) | read it as twice a day |
| "Care plan for clinical, due Monday" | "… **due**" in the name, on next week's Monday | Priya | "due" isn't removed before a weekday (`:759`); a weekday is a do-day, while "due 12/7" is a deadline (`TypedDate.swift:82`) | remove "due"; and decide whether "due/by <weekday>" is a deadline like "due <date>" |
| "Learn 2 new songs" | a checkbox | Marcus | the unit must be the word right after the number | allow one word between ("2 new songs", "3 long runs") |

Smaller items, confirmed but cosmetic:
- **The floating bottom bar covers a goal editor opened near the bottom of the screen** (Save Goal half under it; the Goal Target field wholly under it, where Marcus's tap hit the bar). Fix: scroll the editor clear of the bar when it opens.
- **While typing a Step, the hint that explains it is under the keyboard** (Priya).
- **"Brought to this week" offers "Back to This Week" when the screen has already moved there** (Hannah; `ContentView.swift:2145`). Fix: only OK then.
- **"Added Doctor's Orders · add another, or tap Done" sits beside a ✓ button with no word** (Walt; `AddCategorySheet.swift:156`). Fix: "or tap ✓".

**Checked and not bugs:**
- "Undo Smart Add did nothing" (Marcus): the note had faded after its 8 s while the overloaded Mac took the screenshot; the tree shows it disabled.
- "Holding the bar added a step" (Dev): the press was on the seam between − and +.
- "Tapping the amount opened the task options" (Priya, Walt): the amount has no action, and the nearest button took the touch.
- "The day chip did nothing" (Walt, Marcus): the strip filters tasks that have a day, and theirs had none.
- "The emoji icon is a '?'" (Rosa, Hannah): the simulator has no emoji font. To check on a device.
- "A task jumped to the top after a relaunch" (Marcus): tasks with a day go first.

## By design, but people tripped on it
| What happened | Rule | Testers |
|---|---|---|
| **Typing a Step rewrote the week's target to one day's amount.** Walt's walk went 3h 30m → 35m and then marked itself done on Wednesday; water 56 → 7 for Dev and Walt. Each changed the step to log smaller pieces (+5m, one glass). Walt had read the Help page that explains it. | A target that is Step × Days (as Smart Add makes it) follows a typed Step (2026-11-20) | **Dev, Walt** (3 goals) |
| **Swiping a task row flipped to next week.** Rosa expected Delete and was scared; Priya added three tasks to next week without noticing. | swipes anywhere change the week | **Dev, Priya, Rosa, Marcus** |
| **Auto steps no one could add up:** +4m on a 25m goal, +13m for 1h 30m, +22 and +429 dollars, +2,858 words for a draft due Dec 31, +2 for 8 deliverables | Auto = Target ÷ 7, rounded up | **Priya, Rosa, Marcus, Hannah** |
| **Totals only inside open cards;** closed cards show "Completed 1/3" and dots | closed cards show names and done dots | **Priya, Rosa, Marcus, Hannah** |
| **"Completed: 0/5" on Sunday after a decent week** read as failure | Completed counts finished tasks; a part-done goal's dot is red | **Dev, Priya, Walt** |
| **Return added the sentence as a plain checkbox** | Return adds what's typed; the sparkles parse | Dev, Marcus |
| An unfinished one-time goal stayed behind on Monday without a word | One-Time | Priya, Marcus |
| Holding a task did nothing | a hold moves a closed card | Rosa, Marcus |
| "8 glasses a day" logs 8 a tap | a per-day goal's step is a day's amount | Dev |
| Change Type wiped the goal's words, unit and target, with no Undo | warned, then cleared | Hannah |
| Days 5/7 showed neither once a Step was typed; "my Mon–Fri looked forgotten" | Days takes part only with Auto, or while the Target follows the Step | Hannah |

## Switching friction in onboarding and setup
- **Logging odd amounts was everyone's day-one wall.** Each found the same workaround alone: change the Step, tap, change it back. Rosa counted 10 taps for one $25 entry, about 18 for both her goals. Help ▸ Types says "+ counts one step", which three testers read as confirming there is no other way.
- **Smart Add made the goal, and then the tester rebuilt it.** Rosa needed about 10 more runs to fix five Smart Add results; Hannah renamed "Billable hours week" and changed its unit to Time. The ones that worked first time were the ones written the app's way ("15 min every day", "8 deliverables", "Friday").
- **Setting a goal's unit meant finding Custom.** There's no money unit (Rosa typed "dollars"), and "hours" before the number wasn't read (Hannah).
- **Category setup was quick** for everyone (Edit ▸ + ▸ Create New Category), though Marcus looked for "+ project" on the home screen and Rosa's two new cards landed under five empty starter cards.
- **The tour taught the modes well.** Every tester who read it predicted Monday correctly; the hints "Comes back every week, from zero" and "Moves to next week if unfinished" were quoted approvingly by Rosa and Hannah.

## What they'd miss
| Capability | Dealbreaker for | Also wanted by | Count |
|---|---|---|---|
| **Typing an exact amount** (tap the count, or hold +) | Dev | Priya, Walt, Hannah (near), Rosa (near), Marcus (near) | **6** |
| **Days inside the week:** which days a goal was logged, today's share, a Today view | Walt (days), Marcus (Today view) | Dev ("today done"), Priya (Anki today), Hannah (per-day log) | **5** |
| **Streaks, a week summary, charts** | Dev (streak), Priya (hours per subject) | Marcus, Rosa (Monday recap), Hannah (This Week summary) | **5** |
| **Goal amounts on closed cards** | — | Priya, Rosa, Marcus, Hannah | 4 |
| **Row swipe actions** (delete, mode) | — | Rosa, Marcus (Dev, Priya tripped) | 2–4 |
| **Time of day and a reminder** | Rosa (Friday 9 AM), Walt (morning/night pills) | Marcus | 3 |
| A timer that logs | Priya | Dev | 2 |
| Sync, laptop or web | Hannah | Rosa | 2 |
| Monthly repeat (bills) | — | Rosa, Hannah | 2 (on the 1.2 plan) |
| A time log per client, for invoicing | Hannah (for billing) | — | 1 |
| A money unit; one entry counting toward two goals | — | Rosa | 1 |
| Notes on a day (a blood pressure reading) | — | Walt | 1 |
| Undo for Change Type | — | Hannah | 1 |
| Siri; Health/Strava import | — | Rosa; Dev | 1 each |

## Recommendations for 1.2
Ordered by testers affected × how well it fits the app's role.

**A. Small changes that remove day-one distrust** (each touches one rule or one piece of text)
1. **Fix the goal editor overflow** (bug 1). (Dev, Walt, Rosa, Hannah)
2. **Smart Add's rules for goals** (bug 3): "this" isn't a unit; "a/per week" after an amount makes it the week's repeating total; "this/a/per week" leaves the name; "$N"; "N a day" without a unit; "morning and night"; "due" before a weekday; one word between number and unit. (all six)
3. **One rule for Step: a typed Step never changes the Target.** Only Days (and Auto) recompute. This replaces the 2026-11-20 rule outright rather than adding a case to it; Smart Add's targets would then stay the week's. (Dev, Walt)
4. **Friendlier Auto steps:** round Target ÷ Days to a step people add up (5, 10, 15 min; 1, 2, 5, 10, 25, 50…), still reaching the target. (Priya, Rosa, Marcus, Hannah)
5. **The count never wraps** (bug 2), the editor scrolls clear of the bottom bar, the Step hint stays above the keyboard, "Back to This Week" only when it moves you, "or tap ✓". (Hannah, Marcus, Priya, Walt)
6. **Say what Return does when the text looks like a goal:** with a number or "every" typed, a one-line hint "✨ makes this a goal". (Dev, Marcus)

**B. Features that deepen the app's role**
1. **Type an amount:** tap a goal's count (or hold +) for a small field with the unit: "+ 6.5 km", "+ 25m", "+ $40". It's the one ask from all six, and the one Dev, Rosa, Hannah and Marcus named as what would send them back. (all six)
2. **Totals where you can see them:** a goal's amount on its closed card ("Trip fund 150/3,000") and the This Week sheet already on the 1.2 plan, with each goal's total. (Priya, Rosa, Marcus, Hannah)
3. **The days inside a goal:** a small per-day strip under a goal (which days got some, Wed 40 · Thu 20 · Fri 20), and today's share for a daily goal ("today 3/8"). It answers Walt's dealbreaker and Dev's 11-14 ask, without becoming a habit app. (Walt, Dev, Priya, Marcus, Hannah)
4. **A Monday recap:** "2 of 4 goals met · 1 stayed behind · Bring it", the week review from 11-14; streaks ("3 weeks in a row") can grow out of it later. (Dev, Priya, Marcus, Rosa, Hannah)
5. **Row swipes as task actions** (Delete, Carry Over), changing weeks from the header and the arrows only. A design question: it was 4 testers on 11-14 too. (Dev, Priya, Rosa, Marcus)
6. **Time of day and a reminder on a task** ("Friday 9:00"); the notification plumbing exists. Morning and night pills would be two such tasks. (Rosa, Walt, Marcus)
7. Smaller: Undo after Change Type (Hannah); a money unit (Rosa); the Days choice shown greyed when it isn't used (Hannah).

**C. Big infrastructure: decide on strategy, not on this study.** Sync and a laptop or web version (Hannah's dealbreaker), a timer that logs (Priya's), a per-client time log and export (Hannah's billing), Siri and Health/Strava import. Each is a dealbreaker for one, but each pulls Tasquel toward being a different app; the totals above serve all six.

## Limits of this study
- The testers are AI personas following goal lists, not people. Their knowledge of their old apps comes from training and may be out of date; Dev and Priya said so where unsure.
- **Smart Add was the rules alone.** On a phone, Apple Intelligence goes first and may get the misread phrases right; the rules don't correct it either way. Notifications, haptics and emoji fonts can't be judged in the simulator.
- **The day was Wednesday, Dec 2, 2026** (clock hook), with the week starting Monday. Testers came back Thursday, Friday, Sunday and the next Monday, so this covers one week, not one day; it still can't show what a month of use is like.
- **The Mac was very busy** (load 300–770): sessions took about twice as long, quick fades (Undo) were missed, and timings are rough.
- One device size (iPhone 17 Pro). Goals only: other features came up only along the way.
- The build was 1.2 work in progress: the About screen still says 1.1.1 (14).
