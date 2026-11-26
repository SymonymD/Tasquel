# Switcher study: 4 people try Tasquel 1.2, looking for collisions between features

**Date:** Wednesday, 2026-11-25 · **Build:** `release-1.2` at c3c9eb5 (version 1.2, build 15).

**Aim:** find where 1.2's new features collide with each other and with 1.1's: one thing a tester does quietly changes, hides or undoes another, or two screens disagree.
- **1.2:** links, Week | Day goals (dots, picked day, limits, planned days, typed amounts), the week's drop-down, Last Week, date repeats (Every 2 Weeks, Month, Year), Carry Over by default, swipe to delete, Smart Add's dates.
- **1.1:** days, dates, pins, duplicates, folding lists, Just this week cards, edit mode, past weeks, week start, Seasonal and Retro.

## How it was run
- **Four AI testers,** each with a persona, an old app and ten goals. Every goal set at least two features against each other.
- **Two at a time** (another session's simulator was running), each on their own iPhone 17 Pro (iOS 26.3) with throwaway data. Walt ran at XXXL text.
- **Smart Add ran its rules only** (`-smartAddRules`). The phrases testers questioned were checked in a unit test afterwards.
- **Day one was Wednesday, Dec 2.** Testers came back on later days: Dana through Dec 7, Walt through Dec 8, Nadia through Dec 6 (after switching to Sunday weeks), Rosa through Jan 12.
- **Testers learned only from the screen.** Every claim was checked against the code and the screenshots: `verification-notes.md`.

| Tester | Persona | Coming from | Tour / Help | Judges it by |
|---|---|---|---|---|
| Dana | 34, nonprofit operations lead | Todoist, 6 years (Quick Add, Today, Upcoming) | skips; Help after 3 tries | "Can I throw everything at it and trust it?" |
| Walt | 67, retired electrician after a stent, XXXL text | a paper chart on the fridge | watches; Help when confused | "As clear as my chart, and does it stay put?" |
| Rosa | 45, office manager saving for a trip | Apple Reminders (monthly bills, lists) | skims; Help when stuck | "Bills, budget and lists straight without double-checking?" |
| Nadia | 29, ER nurse and student | a paper bullet journal (future log, habit grid, migration) | reads; Help freely | "The ritual without the re-copying?" |

Full reports: `personas/`. Briefs: `briefs/`. Tests: `tests/`. Key screenshots with their trees: `evidence/`.

## The headline
**Each would keep Tasquel for part of their life, and Nadia would switch outright. Where it lost them was at the seams: a date offer gone before they used it, and a task or card missing from where they last saw it.**

| Tester | Keeps it for | Keeps the old way for | What would send them back |
|---|---|---|---|
| Nadia | weekly spread, habits, migration (Last Week's Go/Drop) | nothing, if the future log worked | a dated entry leaving her future log; a limit called "over" |
| Rosa | the trip fund and dining budget ("Reminders can't do it") | bills | a bill that "ran out"; January looking empty |
| Walt | groceries, appointments | the pill chart | a dose logged on the wrong day or all at once; the week sliding under his thumb |
| Dana | weekly home routines, maybe | everything with a date | a task's date lost; a task gone from Last Week |

## What Tasquel gives them that their apps don't
1. **Last Week, with Go, Drop and Bring.** All four ranked it first or near it. Nadia: "migration without the re-copying… the thing I came for". Walt: "answers where did last week go". Dana: "a real weekly review ritual, once it's reliable".
2. **Goals with amounts and limits.** Rosa's trip fund 150/3,000 that carries and the dining "kept under"; Nadia's habits ("Today isn't one of its days"); Walt's "20m of 30m".
3. **Carry over without asking.** Walt's groceries, Dana's dated tasks, Nadia's migration.
4. **One line becomes a list.** Rosa's 10-item grocery line, Dana's pasted links.

## Since the last study
- **Swipe to delete worked for all four.** Each deleted with a swipe left and brought something back with Undo. In the last four studies, a swipe on a row changed the week instead.
- **The other way still changes the week.** Dana swiped right on a task (Todoist's "complete") and went to Thanksgiving week; Walt's thumb slip on the cards (not a row) changed the week twice.
- **Last Week leads with progress now:** "3 goals partway · 1 of 17 days hit" (Walt), "1 goal met · 1 goal partway" (Rosa). No one read it as a slap this time.
- **Smart Add's date question is still missed.** The 11-15 change keeps it until the next add; all four testers typed their lines one after another and lost every question but the last.

## Collisions found and confirmed
| # | What collides | New in 1.2? | Seen by | Where | Fix |
|---|---|---|---|---|---|
| 1 | **Last Week × same names:** an unfinished One-Time "Budget review · Thu" missing from Left Behind, because a carried "Budget review" was in this week's card | Yes | Dana | `WeekOverview.swift:160-167` (`namesHere`) | Compare names only with tasks added by hand this week (no `carriedFrom` / `repeatsFrom`) |
| 2 | **A card added this week is missing from a later week saved early** (Kids School gone from Dec 14 on: Car and Cookies, dated there, had saved that week) | No (1.1.1 too), but 1.2's dates and repeats save later weeks more often | Rosa | `ChecklistStore.swift:1067` (final sync: `addsCategories: isFuture`) | The final sync adds the week before's cards too (not dismissed or Just this week ones) |
| 3 | **Looking ahead hides a repeating date's next one** until this one's date has gone by: from Dec 15, January's Bills was empty; on Jan 12 the bill was there | Yes | Rosa | `placeNextDates` (`ChecklistStore.swift:1343`); `previewWeek` doesn't foresee it | Previews add the next copy where `placeNextDates` will put it, without saving those weeks (that would feed #2) |
| 4 | **Planned days × first week:** "Blood pressure Mon and Thu" and "No sugar Mon–Fri", set up Wednesday, need 2 and 5 days that week though 1 and 3 are left | Yes | Walt, Nadia | `Models.swift:479-483` (`goalDaysNeeded`) | In the set-up week, count only planned days from the set-up day on |
| 5 | **Week start × first week:** after Monday → Sunday, a goal set up Wednesday lights Tuesday, dims Sunday and Monday, and keeps 5 days (Wed–Sat is 4) | Yes | Nadia | `goalDaysAvailable` is a count read as an offset (`TaskRowCard.swift:1520`) | Save the set-up day, not a count (fixes #4 too) |
| 6 | **A limit with nothing logged is "over"** in Last Week ("Screen time, over · 0 of 5 days") | Yes | Nadia | `LastWeekSheet.swift:120` | "over" only when a day or the week went past the most; else "kept under on 0 of 5 days" |
| 7 | **"monthly" and "every month" make different kinds:** "Car payment on the 20th monthly" One-Time (then into the 20th's week), "every month" Carry Over | Yes | Rosa | `ParsedTask.swift:733` ("monthly" is a schedule cue) | With a date that repeats, neither word says a mode |
| 8 | **A mode change doesn't move a dated task:** Dentist Dec 22 made One-Time stayed in this week, then a week-start change moved it to Dec 20's week without a word | No | Nadia | `updateTaskMode` (`ChecklistStore.swift:2279`) never calls `moveToItsDatesWeek` | One-Time on a task dated after its week moves it, with the usual "Moved to the week of …" |
| 9 | **A date that repeats can't wrap:** "Dec 22 · in 3 weeks · every 2 weeks" pushes the options pill off the card, at the default text size too | Yes | Dana, Walt | `TaskRowCard.swift:1098-1100` (non-breaking spaces) | Let it break before each "·" |
| 10 | **XXXL: a Day goal's row is wider than the card:** "0/5 day", the editor's "Delete Ta", "Canc", Pick Days' letters cut | Yes | Walt | `goalAmountPlacement` (`TaskRowCard.swift:1495`) estimates the dots too narrow | Measure the dots as the steps are; add an XXXL UI check |

**Smaller, confirmed:**
- At XXXL the type/mode popover truncates ("Check…", "One-Ti…") and its Done sits behind the bar (Walt).
- "Church potluck Sunday, bring deviled eggs" reads Sunday but keeps it in the name (Walt).
- "Trip fund $3,000 by June, save $150 a week" keeps "by June, save $150 a week" in the name; the step stays Auto (Rosa).

**Checked and not bugs:**
- Walt's picked day "sticking after reopening": at XXXL the card's Close button was off screen, so his test never closed it.
- Dana's "Nothing due this week": none of her dates fell in Nov 30–Dec 6.
- Dana's "editing rewrote last week": the edit was made in that week.
- Dana's duplicate mark "moving": both copies were marked from the start; one was scrolled off.
- Nadia's dates "not read by Return": each did ask; the next line wiped the question (see below).
- Nadia's tap that went to next week: her test tapped behind the bar.

## By design, but people tripped on it
| What happened | Rule | Testers |
|---|---|---|
| **A date typed into a task was lost:** "Set Date?" gone when the next line was added; the task kept no date (and stayed out of Dates) | The date question lasts until it's answered or the next task is added | **All four** (Walt's cardiologist, Dana's rent, Rosa's electric bill, Nadia's birthday, dentist and conference) |
| **Three kinds of "monthly":** a Repeating task with Every Month showed in every week ("Comes back every week"), One-Time sat in its date's week only, Carry Over a week ahead | A date's repeat sits on top of the mode | Dana, Rosa |
| **A missed repeating date "ran out":** an unpaid bill to Left Behind, an appointment "ran out Wed" | A dated task past its date runs out; the repeat makes the next one | Rosa ("dealbreaker"), Walt |
| **Last Week shows once,** and the way back (the drop-down's Last Week) wasn't found without Help or a second try | First open of a new week only | Walt, Dana, Rosa |
| **Past weeks don't take a late tick,** and their checkboxes look live and say nothing | Past weeks are view only | Walt, Dana, Nadia |
| **One tap logs a whole day:** "+2" pills, "+8" water, "+2h" of a 2h limit | Auto step = a Day goal's day | Walt ("dealbreaker for pills"), Nadia |
| **The closed card says "0/5 days" with today partly done** | Day goals count days met; today's amount is only in the open card | Walt ("it didn't save") |
| **A sideways swipe changes the week:** right on a task row (Dana, expecting complete), a thumb slip on the cards (Walt) | The user's choice, 2026-11-25 | Dana, Walt |
| **Pins follow the card's order, not the order tapped** | Pinned tasks and cards keep their places | Dana, Rosa |
| **Set Date on a far date made it One-Time and moved it, and the screen,** a moment after the note said "carry over" | A date alone, weeks off, is when to do it | Rosa |
| **A week-start change moved a dated task to another week without a word** | One-time tasks keep their real date | Nadia |
| **Checked grocery items didn't carry; collections are asked about every week** | A carried list leaves checked items; every unfinished task rolls up | Rosa, Nadia |

## What they'd miss
1. **A list of what's coming** (Todoist's Upcoming, the future log, Reminders' Scheduled): Dana and Nadia (dealbreakers), Rosa, Walt (dates on the front of the card). Collision #3 makes looking ahead by week worse.
2. **A bill that stays until it's paid:** Rosa (dealbreaker).
3. **Dates applied as typed:** Dana (dealbreaker); see the Set Date row above.
4. **A sheet that stays put, one tick per pill:** Walt (dealbreakers).
5. **Fixing last week:** Walt, Dana, Nadia.
6. Skip one repeat (Dana); an alert at a time (Rosa); a month habit grid (Nadia); reordering list items (Nadia); printing a week for the doctor (Walt).

## Recommendations
**For 1.2, small:**
1. Fix collisions 1–10.
2. **Keep Smart Add's date question on the task, not in the note:** a "Set Date?" chip on the task's row that stays until it's tapped or dismissed. All four testers lost a date to the fading note.
3. **A word when something moves out of sight:** a week-start change or a mode change that moves a task to another week says so ("Call grandma moved to the week of Dec 6 · Show").
4. **A tap on a past week's checkbox says why nothing happens:** "Past weeks are view only: check it off this week."

**For 1.2 or 1.3 (your call):**
5. **Coming Up:** dated tasks waiting in later weeks, with their next dates, in the drop-down. It's in the 1.2 plan (step 4) and isn't built yet; three testers went looking for it.
6. **Bills:** a date that repeats never runs out unfinished; it carries over, unpaid, and its next one still comes.
7. **A limit's step is smaller than the limit,** and a Day goal of a few things steps by 1 ("+1" pill, not "+2").
8. **The closed card shows today's amount** for Day goals ("Pills 1 of 2 today").

**For 1.3 and later:**
- skip one repeat;
- late ticks on last week for a day or two;
- a month view of a habit;
- reordering list items;
- an alert at a time;
- a printable or shareable week.

## Limits
- The testers are AI personas following goal lists, not people. What they know of their old apps comes from training and may be out of date.
- Smart Add ran its rules only; Apple Intelligence on a phone may read some phrases differently.
- Day one was Wednesday, Dec 2; testers came back through Dec 6–8, and Rosa through Jan 12. Days in between were skipped, which is where collision #2 and Rosa's ran-out bill showed.
- One device size; one tester at XXXL.
- The Mac was loaded (load averages 100–300).
