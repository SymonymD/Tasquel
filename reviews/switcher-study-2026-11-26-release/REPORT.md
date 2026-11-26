# Switcher study: six people try Tasquel 1.2 over four weeks

**Date:** Wednesday, 2026-11-25 (night) · **Build:** `release-1.2` at cba15af, 1.2 (15), the build about to be submitted · **Aims:** how people coming from other apps get on with 1.2 on day one and over the weeks after; what Tasquel gives them that their apps don't; what to fix before Monday's submission, and what 1.3 should do.

## How it was run
- **The panel:** the six personas from the Nov 14 study again (`reviews/ux-switchers-2026-11-14/`), so the two can be compared. Each tester had about 10 goals taken from their old app and the days they'd come back on.
- **The setup:**
  - Each had their own iPhone 17 Pro simulator (iOS 26.3) and fresh data, with the fake calendar, fake link names and rules-only Smart Add (no Apple Intelligence in a simulator, so what Smart Add understood is a floor).
  - Last Week was allowed to open by itself (`-demoRollUp`).
- **The days:**
  - Day one was **Wednesday, Dec 9, 2026** (`-demoToday`), midweek on purpose.
  - Then each came back on later days: Thu Dec 10, Mon Dec 14, Wed Dec 16, Sat Dec 19, Tue Dec 22 (Christmas week), Tue Dec 29, Mon Jan 4.
- **What testers could see:** only screenshots and the accessibility tree, with no source, docs or tests.
- **Every bug claim** was checked against the code or the screenshots: `verification-notes.md`.

| Tester | Persona | Coming from | Tour / Help | Came back on |
|---|---|---|---|---|
| Marcus | product manager | Todoist (5 years) | skipped the tour; Help once | Thu Dec 10, Mon Dec 14, Wed Dec 16 |
| Sam | teacher, 45 | paper bullet-journal weekly planner | watched the tour; Help freely | Mon Dec 14, Mon Jan 4 (after winter break) |
| Riley | office manager, 34 | Apple Notes checklists | watched the tour; Help when stuck | Mon Dec 14, Tue Dec 29 |
| Dev | grad student, runner | Streaks | skipped the tour; Help once | Thu Dec 10, Fri Dec 11, Mon Dec 14 |
| Jordan | parent | Apple Reminders | skimmed the tour; Help twice | Mon Dec 14, Tue Dec 22 |
| Elena | freelance designer | Things 3 | watched the tour; Help once | Mon Dec 14, Sat Dec 19 |

Full reports: `personas/`. Tests: `tests/`. Key screenshots, each with its accessibility tree: `evidence/`.

## The headline
**Sam would switch, and Riley would for her bills. All six would keep Tasquel beside their app, and all six named the Monday "Last Week" review among the best of it.**

| Tester | Keeps it for | Keeps the old app for | What would send them back |
|---|---|---|---|
| Sam | everything weekly: "Monday's migration did what I spend Sunday nights doing" | nothing; notes and doodles stay on paper | after the holidays, December's loose ends "silently gone" |
| Riley | bills ("my one test"), to-dos | groceries | unticking 30 items one by one every week; "one more scare that a bill had stopped repeating" |
| Jordan | the family whiteboard: "kept everything put across three weeks" | anything with a time; the shared grocery list | no alert at a time; no sharing |
| Marcus | Personal, routines, the Monday review | work | can't move a task between cards; a deadline that runs out gets left behind |
| Dev | to-dos and weekly targets | daily habits | no streak, no 7 AM nudge, three steps per habit |
| Elena | Home and Health routines, "and how it looks" | client work | "the unfinished Acme project wasn't in next week's board" |

## What Tasquel gives them that their apps don't
Ranked by how many testers named it, and how high.

1. **The Last Week review** (Done, Carried Over with Go/Drop, Left Behind with Bring). All six; first for Marcus and Sam.
   - Marcus: "better than my manual Sunday review… the best moment of the study."
   - Sam: "This is the reason to switch."
   - Jordan: "good for a Monday reset."
2. **Smart Add from one sentence.** Five testers:
   - Dev: "Gym Mon, Wed, Fri" set up a whole habit, "faster than Streaks' setup";
   - Jordan and Sam: "Groceries: …" became a list;
   - Marcus: the note after each add "says what it understood";
   - Elena: Set Date tidies the name.
3. **Unfinished things stay put** (Carry Over by default). Four testers:
   - Jordan: "the family stuff stayed put… this is real value";
   - Sam: lists "carry only what's left";
   - Marcus: each task's fate at the week's end, made explicit;
   - Riley.
4. **Bills that stay until they're paid:** "late" in orange, and next month's already coming. First for Riley and second for Sam (rent). Riley: "This is the reason to keep the app."
5. **Goals that count** (Gym 0/3, "Read 20m a day", "30m over"). Marcus and Dev.
6. **Links that become named buttons** (Elena, Marcus, Riley), and **the looks** (first for Elena: Seasonal, dark mode, the holiday logo).

**What this means for 1.2 and 1.3:** the review turned Tasquel from "a weekly layer beside my app" (Nov 14) into a reason to switch for Sam, and for bills for Riley. Tasquel's weak point is now time:
- deadlines that leave at the week's end;
- no time of day;
- no history past a week.

Those are 1.3's questions. For Monday, the job is the handful of small bugs below, most in what's new in 1.2.

## Since the last study (Nov 14, on 1.1)
What sent each one back then, and now:

| Tester | Nov 14 | Now |
|---|---|---|
| Riley | a bill vanishing the day after its date | **fixed:** bills stay late until paid, now her reason to switch. Groceries: still no Uncheck All (recommendation A7 on Nov 14, not built) |
| Jordan | a task gone on Monday because it was One-Time | **fixed:** Carry Over is the default, and everything stayed put for three weeks. Still: times and alerts, sharing |
| Marcus | a task typed on a weekend was "late" at birth | **fixed:** a day gone by goes to next week, with a note (though the screen jumping there surprised him). Now: moving a task between cards (planned for 1.3), and deadlines that run out |
| Elena | a deadline that deletes a project | **better, not solved:** it stays "ran out" until the week ends and Last Week offers Bring, but it still leaves. Still her dealbreaker |
| Dev | no per-day counts, no streak, no morning nudge | **per-day counts fixed:** Day goals from one sentence. Streaks and the nudge are still missing, so he keeps Streaks for habits |
| Sam | ideas had nowhere to go; the monthly page and rent | **fixed enough:** rent repeats monthly and goes late; Help's Someday card. **Now: "Yes, I'd switch"** |

On Nov 14, things worked as designed but still tripped people; here's how those fared:
- **A row swipe flipping the week:** 4 testers → 1 (Jordan, swiping right).
- **Day words left in the name:** 5 → 3, now only when a time follows the day.
- **A date read as a deadline and then gone:** 5 → 4. The date is on the row now, "ran out" shows, and Last Week offers Bring, but a deadline still leaves at the week's end.

From Nov 14's B list:
- **Built:** the week review (B1), monthly repeats (B6) and per-day goals (B4). All three were among this study's strengths.
- **Still missing and named again:** streaks (B2), Move to… (B3), time reminders (B5), search (B7), notes (B8).

## Bugs found and confirmed
| # | Bug | New in 1.2? | Seen by | Where | Fix |
|---|---|---|---|---|---|
| 1 | **After a break, Last Week reviews only the latest saved week.** Sam came back on Jan 4 to "Week of Dec 21", because he'd once paged ahead to it. What ran out in the week he last used (Dec 14: permission slips, the dentist) was never listed: "Nothing left behind". Riley's Dec 29 review skipped a week the same way | **yes** | Sam, Riley | `WeekOverview.swift:231` (`weekRollUp`: the latest saved week before this one) | Review every week since the last review (`lastRollUpWeek`), headed "Since Dec 14" |
| 2 | **A late monthly bill's screens say it's ending.** Its options read "Carries over until Tue, Dec 15", and its date "Until Tue, Dec 15, then it's left behind · Repeat: Never". VoiceOver says "ran out on Friday, January 1". The card, Later and Help say it stays until paid and repeats (it does). Riley: "I thought my monthly bill had been switched off" | **yes** (cba15af) | Marcus, Riley, Sam | `TaskOptionsPicker.swift:226`, `ExpiryPicker.swift:355`, `TaskRowCard.swift:1462` | For a late bill: "Late since Tue, Dec 15 · carries over until it's done"; VoiceOver "late, due …" |
| 3 | **A ran-out task in a past week can't be brought back from there,** though the past week's note says "tap its mode button" and Help says "Yes… pick Carry Over". Picking it says "Its date has gone by… so it stays in that week". Last Week's Bring brings the same task (without its date) | **yes** | Sam | `ChecklistStore.swift:2635` (`bringIntoCurrentWeek`) | One rule: from a past week, Carry Over or Repeating brings it without its date, as Bring does |
| 4 | **A time after a day keeps the day in the name:** "Prep sprint demo Monday 10am", "Staff meeting Friday 3:30pm", "Dentist Thursday 3 PM" (while "Call mom Sunday" becomes "Call mom") | no | Marcus, Sam, Jordan | `ParsedTask.swift:1039` (a day goes only at the very end) | Let the ending day take a time after it. The time stays in the name, since there's no time field: "Prep sprint demo 10am" |
| 5 | **A time is read as a count:** "Meditate every day at 7 AM" became 7 a week, with no day dots, not 1 a day | **yes** (1.2's goal rules) | Dev | `ParsedTask.swift:713` (times aren't taken out of the amounts; the "7" blocks "every day") | Take times ("7 AM", "7:30", "at 7") out of the amounts, as label numbers are |
| 6 | **Closed cards and the Goals tab miss two states:** a limit gone over shows "2h 30m / 2h max today" in grey (the open card says "30m over", in orange), and a rest day says "Gym 0/1 today" | **yes** (cba15af) | Dev | `Models.swift:449` (`goalTodayFraction`) | "2h 30m / 2h max · 30m over" in orange; "rest day" (or "next Fri") off the plan |
| 7 | **A repeating list's checks follow two rules.** A later week already saved keeps its own checks, while a new week copies last week's: Riley's Dec 28 came back unticked, Dec 21 ticked. The words disagree too: the tour and Help Q&A say "comes back unchecked"; the hint and Help Modes say "checks kept" | no (1.1) | Riley | `ChecklistStore.swift` (`followingRepeating` syncs names, not checks; `resetRecurringTask`), tour, `HelpSheet.swift:22` | An untouched later copy takes its source's checks; one wording everywhere |

Smaller items, confirmed but cosmetic:
- **Long goal names vanish:** on a closed card, "Screen time" shrinks to "…" beside a long amount (Dev, `08b`).
- **"Expiration" is left in three places:** the edit-mode calendar's VoiceOver label, Settings ▸ Expiration Reminders and Help's "Dates and Expiration". VoiceOver also says "expires in 9 days" where the app says "date" (Marcus, Elena).
- **"6/5 days" is possible:** a day logged before a habit was set up counts toward days met, but not toward days needed (Dev).
- **Seen once:** after closing all the cards, the board stayed scrolled past its end, with the top cards above the screen (Dev, `11e`). Try it on the phone.

**Checked and not bugs:**
- **No notification permission prompt:** throwaway test data never asks; a phone asks when the first date is set.
- **"Close Work", "Close all cards" and a pin under the bottom bar:** the tests didn't scroll first.
- **The Duplicate mark can't be tapped:** it's a link in the name's text, and the test looked for a button.
- **Seasonal says Fall in December:** the season follows the real clock (Nov 25–26), not the test's clock.
- **Two "Done" buttons in Last Week:** the ✓ is "Close" to VoiceOver.
- **"Cleanup erased done history":** the task was deleted in the same week it was done.

## By design, but people tripped on it
| What happened | Rule | Testers |
|---|---|---|
| A deadline ("by Friday", a picked date) "ran out" and is left behind at the week's end; Things and Todoist keep it overdue until done. Elena: "the more important deadline is the one that disappears" | a date runs out; only a day and an Every Month date stay late (the conflicts study, 2026-11-25) | **4** (Marcus, Sam, Jordan, Elena) |
| A written date is only offered ("Due Sat, Dec 26? Set Date"), while the "Added …" note above it looks final | written dates are offered, then Set Date | **3** (Jordan, Sam, Elena) |
| Set Date on a date weeks off made the task One-Time and moved the screen to that week; a day gone by did the same | a date weeks off is when to do it; the screen follows | **3** (Marcus twice, Sam, Jordan) |
| Return added "Gym 3x this week" and "Groceries: milk, eggs…" as typed. Gym then got Carry Over and brought 1/3 into the next week | Return reads a line only when it holds a day or a date; the sparkles read everything | 2 (Marcus, Sam) |
| A day word ("tomorrow", "Thursday") made the task One-Time, and it was left behind | a day says One-Time | 2 (Elena, Jordan) |
| The add row said "Add List" after making a list | the next task takes the last type picked | 2 (Riley, Elena) |
| Picking a day took the deadline away; "next week" was a last day, not a start; a carried list dropped its done steps | a day and a date are one choice; "next week" is a date; Carry Over brings what's unchecked (Sam liked this one) | Elena |
| A missed repeating task (the trash) isn't mentioned in Last Week | Left Behind is One-Time tasks and ran-out dates | Jordan |
| A right swipe on a task went to the week before | a swipe left is the line's, a swipe right the week's | Jordan |
| Red dots before tasks on closed cards read as "late" | red is "not done" | Jordan |
| "Every 2 weeks, Carry Over" was left behind when its day ran out; changing a mode changed Last Week's counts | only monthly dates stay; Last Week is worked out live | Marcus |
| The goal's ring isn't a button; a limit day with nothing logged isn't "kept"; minutes come first when typing 1h 30m | +1 logs; a limit needs a log; hours first only for hour steps | Dev |
| Pasting three lines left the last in the field | the text after the last line break is still being typed | Riley |
| Add Category's ✓ also ended Edit | Edit ends once a card is added | Sam |

## Switching friction in onboarding and setup
- **Cards:**
  - Five testers built their own (Marcus, Sam, Riley, Jordan, Elena, and Dev's "Habits").
  - The Add Category sheet now stays open for several, which was fixed since Nov 14.
  - Deleting the five starters one at a time, each with a confirm, was still the slow part. Jordan: the starters "don't match my life" (no Family, Home or Groceries).
- **Return vs the sparkles is still invisible.** Marcus never tried the sparkles. Sam learned only later that they split a list. Riley found List from the tour.
- **Pin is the flag, but it's hidden:** Marcus and Jordan found it only in the card's pencil mode, after trying the task options, a long press and swipes.
- **Help answered almost every time it was opened** (seven visits, six testers). Marcus got no answer (moving a task isn't possible). Riley and Elena found it dense.

## What they'd miss
| Capability | Dealbreaker for | Also wanted by | Count |
|---|---|---|---|
| Deadlines that stay until done | Elena | Marcus (close to it), Sam, Jordan | 4 |
| A time of day, and an alert at a time (and how early) | Jordan | Dev, Marcus | 3 |
| A Today view | — | Marcus, Jordan, Elena | 3 |
| Notes on a task / free text | — | Elena, Riley, Sam | 3 |
| Streaks, history past a week | Dev | Marcus | 2 |
| Sharing a list | Jordan (groceries) | Riley (sync to the Mac) | 2 |
| Flags or priorities | — | Marcus, Jordan | 2 |
| Search | — | Riley, Elena | 2 |
| Moving a task to another card | Marcus | — | 1 (planned for 1.3) |
| Uncheck All on a list | Riley (groceries) | — | 1 |
| A start date apart from the deadline; a Someday out of sight | — | Elena | 1 |
| One-tap habits on one screen | — | Dev | 1 |

## Recommendations
Ordered by testers affected × how well it fits Tasquel's role.

**Before Monday's submission: the confirmed bugs.** Each is one rule or one piece of text; 1–6 are in what's new in 1.2.
1. Last Week covers every week since the last review (bug 1). (Sam, Riley)
2. A late bill says "late since …, carries over until it's done" in its options, its date and VoiceOver (bug 2). (Marcus, Riley, Sam)
3. From a past week, Carry Over brings a ran-out task without its date, as Bring does (bug 3). (Sam)
4. Times in the words: the day goes from the name, and a time isn't a count (bugs 4 and 5). (Marcus, Sam, Jordan, Dev)
5. Closed cards: "over" for limits, "rest day", and the name keeps a few letters (bug 6 and the cosmetic). (Dev)
6. "Date" for "expiration" in the last three places. (Marcus, Elena)
7. A repeating list's checks: one rule and one wording (bug 7). It isn't new, so it could wait for 1.3. (Riley)

**A. Small changes that remove distrust** (1.2 if there's room, else 1.3)
1. **Uncheck All on a list.** It keeps "checks are kept" and answers Riley's dealbreaker; on the Nov 14 list too. (Riley)
2. **The "Added" note says when a date is only offered:** "· date below". (Jordan, Sam, Elena)
3. **A task that goes to another week leaves the screen where it is:** "Added to the week of Dec 14 · Go". (Marcus, Sam, Jordan)
4. **Return reads counts and "Name: a, b" lists,** as it reads days and dates. (Marcus, Sam)
5. **Pin in the task's options popover,** where people look first. (Jordan, Marcus)
6. **Last Week mentions missed repeats:** "Missed: Take out the trash (Tue)". (Jordan)

**B. Features for 1.3**
1. **Deadlines that stay until done.** For example, "by"/"due" words or a "Keep until done" choice make a date stay late, as a bill does. Four testers. It reverses the conflicts study's rule, so it's your call.
2. **A time of day, with an alert at that time.** The notification plumbing exists. (Jordan, Dev, Marcus)
3. **A Today tab in the drop-down:** today's tasks and late ones, across cards. (Marcus, Jordan, Elena)
4. **Streaks:** "3 weeks in a row" on goals and in Last Week; the Stats & Charts idea. (Dev, Marcus)
5. **Moving a task to another card** (already planned). (Marcus)
6. **Notes on a task.** (Elena, Riley, Sam)

**C. Big infrastructure: decide on strategy, not on this study.** Sharing and sync (Jordan, Riley), Siri (Jordan), project pages, tags and search (Elena, Marcus). Each pulls Tasquel toward a general to-do app.

## Limits of this study
- **The testers aren't people.** They're AI personas following goal lists, and their knowledge of their old apps comes from training and may be out of date.
- **The panel was a re-run.** The same six as Nov 14, with goals written to check what they hit then. That's good for comparing, but it leans toward the places that were weak.
- **No least-technical tester on this panel.** Walt and Ruth covered that in the Nov 22–25 studies.
- **Simulator gaps:**
  - rules-only Smart Add, so the phone's Apple Intelligence may read more;
  - no notifications (throwaway data never asks);
  - no haptics;
  - one device size (iPhone 17 Pro).
- **Clocks:**
  - The app's clock was moved with `-demoToday` (Dec 9 to Jan 4), but the Seasonal look follows the Mac's real date (Nov 25–26).
  - Last Week opened by itself only because `-demoRollUp` allowed it, as it would with real data.
- **Load:** two testers ran at a time, with another simulator booted (load average 200–330), so each session took 50–65 minutes. A few "ignored taps" were timing or the bottom bar.
