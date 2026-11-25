# Switcher study: 4 people try Tasquel 1.2's Week and Day goals on day one

**Date:** Monday night, 2026-11-23 · **Build:** `release-1.2` at 40bf47b plus the uncommitted work since, built that evening:
- Week | Day goals (dots, progress by day, the 5 | 7 Days toggle removed);
- the small + to type an amount;
- Smart Add opening a goal's settings;
- friendly Auto steps;
- the Repeat or One-Time question.

**Aims:**
- whether goals are now right for 1.2, after the user's call ("I want to get goals right for 1.2");
- a before and after against the 2026-11-22 goals study.

## How it was run
- **Four AI testers,** re-run from the 2026-11-22 goals study: the same people, old apps and goals. Three goals were changed slightly to bring in Week versus Day:
  - Dev's "49 pull-ups a week" and his make-up day;
  - Walt's "how many days";
  - Rosa's no-spend days.
- **Two at a time,** each on their own iPhone 17 Pro (iOS 26.3) with throwaway data.
- **Smart Add ran its rules only** (`-smartAddRules`). On a phone the model runs first.
- **Day one was Wednesday, Dec 2,** as last time. Testers came back on Thursday, Friday, Sunday and the next Monday.
- **Testers learned only from the screen** (screenshots and the accessibility tree).
- **Every claim was checked:** `verification-notes.md`.
- **Walt used the largest standard text size** (XXXL) from goal 4 on.

| Tester | Persona | Coming from | Tracks | Judges it by |
|---|---|---|---|---|
| Dev | 26, ecology PhD student, runner | Streaks, Strava | km, push-ups, gym, water, pull-ups | "Can I tell at a glance whether today's done and whether I'm on track?" |
| Walt | 67, retired electrician, after a heart stent | a paper chart on the fridge | 30 min walks, 8 glasses, pills morning and night, PT | "Is it as clear as my chart?" |
| Hannah | 38, copywriter, novelist | Notion | novel words, billable hours, deliverables | "Do the totals roll up without me doing the maths?" |
| Rosa | 45, office manager | Apple Reminders | $150 a week toward $3,000, pages, no-spend days | "Can I keep the trip fund right without a separate note?" |

## The headline
**Rosa would switch for money and reading, and all four would keep Tasquel for their weekly totals.**

**Week goals worked as intended for everyone:**
- Dev's 14 make-up pull-ups counted his way.
- Rosa's trip fund kept $150 into Monday.
- Hannah's novel carried its 2,750 words.

**Day goals' dots answered the question they were built for.** Walt: "Two days, Wednesday and Thursday."

**Day goals also brought four new problems:**
- the dots hide the numbers;
- a tap on a dot can erase a day;
- a day's step is the whole day (+8 glasses);
- one switch quietly changed Hannah's target.

| Tester | Keeps it for | Keeps the old app for | What would send them back |
|---|---|---|---|
| Dev | weekly totals in real units (16.5/25 km, 21/49 pull-ups) | streaks, logging from the grid | no streak; a card to open and dots to read to see whether today's done |
| Walt | counting good days ("2/5 days"), the fresh sheet every Monday | the numbers, blood pressure readings, big print | "no numbers on screen"; the walk that vanished when he poked it |
| Hannah | the novel's morning sessions (2 taps), the Goals drop-down | per-client hours, laptop planning | a type change that lost her numbers; no rollups across parts |
| Rosa | **switches** for the trip fund and book club | the Friday 9 AM alert, bills | a missed transfer (no alert); entering every dollar twice |

## Since the last study (2026-11-22)
- **Typed amounts work.** All six couldn't log one last time. All four did this time, with the small + (6.5 km, 1,250 words, $40, 20 + 15 minutes), and none needed Help to find it.
- **The editor overflow is gone.** Four testers had Save Goal cut off at the card's edge last time. None did this time, with "glasses", "dollars", "pages" or "words" as the unit.
- **A typed Step keeps the Target.** Dev (25 km in runs of 5), Rosa (70 pages by 10) and Hannah (20,000 by 750) all got both numbers kept.
- **Smart Add's goals are right far more often:**
  - Dev: 5 of 5 phrases with the right numbers and the right Week or Day.
  - Walt: 4 of 4.
  - Rosa: 4 of 5.
  - The editor opening after Smart Add let each of them check it.
- **Walt's "the doctor asks about days"** is answered for Day goals: "2/5 days", with the days filled. **Dev's "nothing says today is done"** is half answered: Day goals show today's dot, Week goals still show nothing about today.
- **Hannah lost a goal's numbers to a type change again** (it was 1,250 words last time). There's a warning now, but still no way back.
- **Last Week exists now,** and Rosa and Hannah used Bring. But for Dev and Walt it said nothing, or "0 done", after a week of effort, because goals that weren't met don't appear in it (finding 4 below).

## What Tasquel gives them that their apps don't
1. **Weekly totals, made up on any day.** All four. Dev: "the one thing I'd stay for". Rosa: "This replaces my note." Hannah: the 2-tap "+750".
2. **The week handles itself.** Three of four. Walt: "a fresh sheet every Monday with my rows already on it, and the doctor's change carried forward." Rosa's fund carried over; Hannah's novel carried with its date.
3. **The Goals drop-down as a dashboard.** Hannah: "that's the dashboard I'd build in Notion"; Dev: "the closest thing to a summary".
4. **Counting good days.** Walt: his daughter's question took two seconds.

## Bugs found and confirmed
| # | Bug | New tonight? | Seen by | Where | Fix |
|---|---|---|---|---|---|
| 1 | **Week ▸ Day ▸ 5 Days ▸ Week turned 25h into 17h 55m, silently.** 5 Days kept 3h 35m a day (25 ÷ 7) | yes | Hannah | `TaskRowCard.switchGoalPeriod`: the day's amount is divided by the days set at the switch; changing Days leaves it; back to Week multiplies by the new days | While the day's amount is the one the switch made, changing Days divides the week's total again (25h ÷ 5 = 5h); back to Week gives 25h |
| 2 | **A goal's unit runs off the card** ("150/3,000 dollar·s") | yes, since the small + | Rosa | the steps row is wider; the row overflows instead of the unit going under (`goalAmount`'s `ViewThatFits` sees only its own proposal) | Let the amount stack, number over unit, when the row needs the room |
| 3 | **At XXXL text a Day goal's "1/7 days" runs off the screen** | yes | Walt | the dots row plus the sliders and a fixed count; it goes under only at accessibility sizes | Put a Day goal's count under the dots wherever the row doesn't fit |
| 4 | **"…150 dollars a day on 1 days", "0/1 days"**; one named day ("every Friday") made a Day goal on 1 day | yes | Rosa | `describe`, `goalFraction`; `dailyAmount` with one day | "1 day"; one day is a Week goal of that amount |
| 5 | **"49 pull-ups a week" kept its whole name** | no (old) | Dev | `ParsedTask.title(_:without:unit:)`: nothing left but the amount, so the fallback is all the words | An empty name takes the unit ("Pull-ups") |
| 6 | **Smart Add's "Added… Undo" note sits half under the bottom bar** after a goal opens its settings | yes | Walt | `keepGoalEditorInView` scrolls to the editor's end only | Scroll to the add row's note too |
| 7 | **Two "Done" in the Last Week sheet** (the ✓ and the Done group) | no | Rosa | `LastWeekSheet` | Name the group "Done" by its label only, or the ✓ "Close" for VoiceOver |
| 8 | **Smart Add misread "Novel draft 20,000 words by Dec 31, 500 words per session"**: a Week goal of 500, "Novel draft 20,000 words , per session Dec 31" | no | Hannah | the rules took the second amount and left a comma | The rules stand-in; on a phone the model runs first. Low priority |

## By design, but it tripped people
| Rule | Testers | What happened |
|---|---|---|
| **The dots show no numbers, and a tap on a day sets it done or empty** | **Dev, Walt** | Dev tapped water's "6 of 8" Friday to read it: done. Walt tapped his 35-minute walk to see it: erased, no Undo. Walt: "I have to trust little blue rings." |
| **A Day goal's Auto step is its whole day** (built tonight) | **Dev, Walt** | Water +8, pills +2. Both typed Step 1 or typed amounts. Fine for 10 minutes or 50 push-ups. |
| **Last Week lists goals only once they're met** | **Dev, Walt** | Dev's week of six missed goals made no Last Week at all. Walt's said "0 done · Nothing checked off last week": "felt like a slap". |
| **A Day goal needs its days out of the whole week, from Monday** | **Dev, Walt** | Started on a Wednesday, "2/7 days" counted Monday and Tuesday as missed. |
| **A carry-over goal is a total until done, but the editor says "Per Week"** | **Hannah, Rosa** | The novel (20,000 by Dec 31) and the trip fund ($3,000 by June): "Target ÷ 7 days = 500 a step", and "not met yet" every week. Both asked for a "Total, by a date". |
| Changing a goal's type clears it (warned) | Hannah (second study) | 20,000, the unit, the step and 1,250 words gone; rebuilt from memory. |
| Type an amount on a time goal starts in minutes | Hannah | She logs hours. |
| A swipe on a task row changes the week | Dev (third study running) | — |

## What they'd miss (ranked across the panel)
1. **Time of day and alerts:** Rosa's Friday 9 AM transfer. *Dealbreaker* for bills (third study running).
2. **Numbers you can see:** Walt's "20 + 15", 5 glasses. *Dealbreaker* for Walt. Dev wants a "today" line.
3. **Streaks:** Dev. *Dealbreaker.*
4. **A note or reading by day:** Walt's blood pressure. *Dealbreaker* (the doctor asks for it).
5. **Rollups across goals:** Hannah's per-client hours, Rosa's one deposit counting toward two goals. *Dealbreaker* for Hannah's client work.
6. **Logging from a closed card:** Dev. *Annoying.*

## Recommendations
**For 1.2, small:**
1. Fix bugs 1–7.
2. **Show the numbers for Day goals.** Today's amount goes beside the dots ("5/8 today"). A tap on a day that already has some asks first, or offers Undo.
3. **A Day goal's Auto step:** the whole day for time, 1 for counted things up to 12 a day (glasses, pills), the whole day above that. Your call: it's a second rule.
4. **Last Week lists goals not met,** with how far they got ("Walk · 2 of 5 days", "Run · 16.5 of 25 km"), so a week of effort is never "0 done".
5. **A goal's first week counts from the day it was made:** made on Wednesday, it needs at most the days left.
6. **A carry-over goal reads as a total.** "Until Done" in place of Week | Day, and no "÷ 7 days" in its hint.
7. **Type an amount starts in hours** when the goal's step is an hour or more.

**For 1.3:**
- streaks;
- alerts at a time;
- a reading or note by day;
- one amount counting toward two goals;
- a list's progress on the closed card;
- keeping a goal's numbers through a type change;
- "by June" read as a date.

## Limits
- The testers are AI personas following goal lists, not people. What they know of their old apps comes from training and may be out of date.
- Smart Add ran its rules only. Apple Intelligence on a phone may read some phrases differently, especially Hannah's novel and Rosa's trip fund.
- Day one was Wednesday, Dec 2. Testers came back through Monday, Dec 7, so only one week change was seen.
- One device size. Walt's run covers the largest standard text size, not the accessibility sizes.
- The Mac was loaded (load average near 300 at times). Rosa's Undo that faded before her tap was probably that.

## What happened next
**The user's choices (2026-11-24, just after midnight):**
- Fix all seven bugs now.
- Make four of the recommendations in 1.2:
  - the numbers for Day goals, with a dot tap that asks;
  - Last Week listing every goal;
  - a Day goal's first week counted from when it was set up;
  - carry-over goals reading as a total.
- **Keep a Day goal's Auto step as the whole day** (recommendation 3 declined). A Step of 1 is typed for glasses.
- Recommendation 7 (Type an amount starting in hours) wasn't asked about, and stays as it is.

All of it was built that night, with 536 unit tests and the goal UI tests passing.
