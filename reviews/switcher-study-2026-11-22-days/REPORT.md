# Switcher study: 2 people try Tasquel 1.2's days and dates

**Date:** Sunday, 2026-11-22 · **Build:** `release-1.2` at 778b1e8, plus the uncommitted 1.2 work: the week drop-down, a day being a date in its week, and the Weekly toggle.

**Aims:** see how people from Todoist and Apple Reminders get on with the week drop-down and the day and date features just built, and what 1.2 should still change.

## How it was run
- **The testers.** There were 2 AI testers, as asked. Each had a persona, an old app and about 10 goals aimed at the drop-down and at days and dates. Both re-run personas from the Nov 14 study (Marcus from Todoist, Jordan from Reminders), so the results can be compared.
- **The setup.**
  - Each tester had their own iPhone 17 Pro simulator (iOS 26) and fresh throwaway data.
  - Smart Add ran in rules-only mode, with a fake calendar and fake link names.
  - The simulator can't show notifications arriving or the on-device Smart Add model, so those were judged at their floor.
- **The day.** The app's today was Wednesday, Dec 2, 2026, chosen midweek so some days had passed and some were ahead. The clock hook brought the testers back on Monday Dec 7 (both), Dec 21 (Jordan) and Dec 28 (both).
- **What the testers saw.** They learned only from screenshots and the accessibility tree: no source, docs or tests.
- **What skewed it.** The Mac's load average was 100–290 (another session's simulator was also booted). Several tap and toast claims came from that.
- **How claims were checked.** Every bug claim was checked against the code, the screenshots, Jordan's saved data, or a re-run in a scratch UI test: `verification-notes.md`.

| Tester | Persona | Coming from | Tour / Help |
|---|---|---|---|
| Marcus | 30, product manager and freelancer | Todoist (5 years) | skipped the tour; never opened Help |
| Jordan | 38, parent of two | Apple Reminders | skimmed the tour; Help twice (about deleting) |

- **Full reports:** `personas/`.
- **Tests:** `tests/`.
- **Key screenshots:** `evidence/marcus/` and `evidence/jordan/`, each with its accessibility tree.

## The headline
**Neither would switch, and both would keep Tasquel for weekly routines and the Monday review. The day and date features worked as built in every flow they tried. What would send both back is one rule: a dated task that runs out unfinished disappears without a word.**

| Tester | Keeps it for | Keeps the old app for | What would send them back |
|---|---|---|---|
| Marcus | personal weekly routines (plants, errands) and the Monday review | work: deadlines, overdue, Upcoming | "the roadmap disappearing on Monday and the missed invoice going unflagged" |
| Jordan | the family's weekly routine and the yearly gift list | anything timed, and Scheduled across weeks | "the water bill vanishing unpaid with no warning" |

## The features under test
- **The week drop-down.**
  - Both found it on the first try from the day strip. Checking off there checked the card, and tapping a task showed it in its card. Jordan tapped the gift list under Carry Over, and the card opened with it highlighted.
  - Both wanted day headings and more than one week. Marcus said it "isn't Today"; Jordan said it's "weaker than Scheduled".
- **A day as a date in its week.**
  - Day tasks were listed under Dates as "Personal · tomorrow", "Work · Friday" and "Family · today", and both read them as due without comment.
  - A date in its own week showed as "Today" or "Fri · monthly". Nobody stumbled on it.
- **Tasks staying in place.** Jordan dragged a card into their own order, then gave the middle task a day. It held, also after a relaunch: "In Reminders, Scheduled would have re-sorted it by date, so this is better." Marcus's order also held when he moved the dentist to Friday and the roadmap to today.
- **Weekly.**
  - Both saw it light up as they picked Repeating, with "Comes back every Sunday, unchecked" and "every Tuesday".
  - Neither tapped Weekly itself. Both picked the mode first, then the day, and neither was confused.
  - Turning it off (back to the earlier mode) wasn't tried. `testDayRepeatsWeekly` covers it.
- **Every Month and Every Year.**
  - Jordan set the water bill, Ava's birthday and the gift list through the calendar's Repeat menu (8–9 taps each). Marcus set rent and his domain through Smart Add's offers.
  - All came back as built: the bill in the week of Jan 4 and the gift list in the week of Nov 22, 2027, unchecked.
- **Smart Add's day phrases.** These came out right: "Dentist Thursday" (One-Time, Thursday), "Call the bank tomorrow", "Send invoice every Friday" and "1:1 with Priya every Tuesday" (Repeating, the name cleaned up). "by Dec 11", "on the 1st of every month" and "every year on Jan 15" came as offers. Marcus typed past all three at Quick Add speed.

## What Tasquel gives them that their apps don't
1. **The Last Week sheet.** It was #1 for both.
   - Marcus: "a real weekly review I'd value."
   - Jordan: "It's the Sunday-night review I do by hand."
2. **Plain words about what happens next** (both): "Comes back every Sunday, unchecked", and "Added to next week / Tuesday had already gone by this week". Jordan called them "honest notes".
3. **Repeats and carry-overs that come back on their own** (both). Jordan liked Carry Over (#2) and the gift list coming back each year with its items unchecked (#3).
4. **Your own order survives giving a task a day,** and a check-off made in one place shows everywhere (Jordan #4; Marcus checked it).
5. **The week board of cards** with progress at a glance (Marcus), and calendar events beside tasks (Jordan).

**What this means for 1.2:**
- The role is the weekly routine plus the Monday review, and the new features support it.
- Both testers asked for Todoist's Upcoming and Reminders' overdue. Rather than copy those, the better move is to make the review the place where nothing gets lost.

## Since the last study (Nov 14, the same two personas)
| On Nov 14 | Now |
|---|---|
| A day already gone by made a new task "late at birth" (4 testers, both of them) | **Fixed.** It goes to next week with a notice, and both understood it. A new trap: the screen stays on next week (Jordan, below). |
| An "Until" date read as a deadline, and the date wasn't on the row (5 testers, both) | **Half fixed.** The date is on the row now ("Dec 11", "Today", "Fri · monthly"). It's still read as a deadline, and this time it cost both of them a task. |
| A swipe on a row flips the week (both) | **Unchanged.** Both swiped expecting a row action. |
| Smart Add left day words in the name, and Return doesn't parse (both) | **Better.** "Dentist Thursday" became "Dentist" on Thursday. Return still adds the words as typed (Marcus). |
| Monthly and yearly repeats were wanted (both) | **Built and working:** rent, the domain, the water bill, a birthday, the gift list. |
| A week review was wanted (Marcus) | **Built.** It's now both testers' #1 strength. |
| The One-Time default left unfinished tasks behind (Jordan, "scary") | **Fixed.** Carry Over is the default now, and Jordan ranks it #2. |
| The Today pill hid late tasks (both) | Replaced by Dates, with late tasks first. Neither had a late task midweek, so that order went untested. |

## Bugs found and confirmed
| # | Bug | New in 1.2? | Seen by | Where | Fix |
|---|---|---|---|---|---|
| 1 | The drop-down's Carry Over tab says "1 carrying over until done" over a task whose row says "until Fri, Dec 11" | yes | Marcus | `WeekPanel.swift:133` | "1 carrying over" (each row gives its own "until") |
| 2 | The mode picked for new tasks resets when the screen jumps to next week after "Added to next week": Repeating for Trash night, then Carry Over for the next task | no | Jordan | `TaskRowCard.swift:2762` (`chosenMode` is the add row's view state) | Keep it per card while the app is open, or leave it |

**Checked and not bugs:**
- **"A tap on the day chip does nothing"** (Jordan): not reproduced. A scratch UI test with Jordan's exact steps (next week, a relaunch, the card opened with no wait, one tap) opened the options both times.
- **"The checkbox tap opened the name"** (Marcus): the tap came as the card was opening, and a retry worked.
- **Undo notes fading** (both): the Mac's load. A quick Undo brought the task back in place both times.
- **Two "Back to This Week" buttons:** both do the same thing.
- **› not responding with the drop-down open:** the first tap outside closes it.
- **The logo doing nothing:** it goes to this week, which was already showing.
- **No Last Week sheet on Dec 21:** by design (see below).

## By design, but people tripped on it
| What happened | Rule | Testers |
|---|---|---|
| **A dated task that ran out unfinished vanished without a word.** Marcus's roadmap ("by Dec 11", moved to today) was gone on Monday. Jordan's unpaid water bill went after Dec 15, and the gift list after Dec 25 with 1 of 3 bought. None was in the Last Week sheet. | A date is a task's last day. The sheet's Left Behind lists only One-Time tasks with no date (`WeekOverview.swift:146`). | **2, a dealbreaker for both** |
| "Until … then it's gone", "Pick the task's last day" and Smart Add turning "by Dec 11" into that last day were read as "due" (Marcus) and "on" (Jordan) | the date's wording (`ExpiryPicker.swift:106`, `:317`; Help: "Is a date a deadline?") | 2 |
| Nothing beyond the week on screen: next week's Priya, the Dec 11 roadmap, rent, the domain, the bill, the birthday. Go to Week doesn't mark weeks that have tasks. | The drop-down shows one week. Coming Up was cut along with the sheet ("way too much", Nov 22). | 2 |
| A swipe on a row changes the week; deleting is under the card's pencil | the page swipes between weeks | 2 |
| After "Added to next week", the screen stays there, so the next task's W went to next Wednesday. It took 4 tries to undo: earlier dates are disabled there, so the task was re-added and the copy deleted. | The screen follows the task (`ContentView.swift:2224`). A date can't be before the week on screen (`ChecklistStore.swift:1541`). | 1 (Jordan) |
| Rent and the domain show the One-Time mode, though they repeat monthly and yearly | a task that repeats by its date is One-Time in each date's week | 1 (Marcus) |
| Return adds the words as typed; dates with "by", monthly and yearly come as offers | Smart Add is its own button, and dates are offered, not applied | 1 (Marcus) |
| Last Friday's missed weekly invoice wasn't flagged on Monday | repeating tasks come back unchecked | 1 (Marcus) |
| No Last Week sheet after skipping a week (Dec 14) | the sheet covers only the week just before (`WeekOverview.swift:128`) | 1 (Jordan) |
| The green part-ring on dated rows wasn't understood | it fills as the days to the date go by (explained in Help only) | 1 (Jordan) |

## Switching friction in onboarding and setup
- **Category setup took a round trip for both.**
  - Marcus: Edit mode has two "Add Category" buttons, the bar's and the sheet's.
  - Jordan: the sheet opens on saved categories, with no name field until "Create New Category".
- **Both looked for row gestures first.** Marcus tried a swipe and a long press; Jordan tried a swipe. Delete under the pencil was found on the second try.
- **Help.** Marcus never opened it. Jordan's two visits found "Deleting doesn't ask: tap Undo", once the note had gone.
- **The mental model.** Jordan arrived thinking "on what date", not "after this week". The AFTER THIS WEEK column made sense once used, but the date's "until" kept reading as "on".

## What they'd miss
| Capability | Dealbreaker for | Also wanted by | Count |
|---|---|---|---|
| Unfinished dated tasks that stay until done (overdue) | Marcus, Jordan | — | 2 |
| Upcoming / Scheduled beyond this week, by day | — (Marcus: "close to dealbreaker") | Marcus, Jordan | 2 |
| Move a task to any day or week in one step | — | Jordan, Marcus ("one-tap Reschedule") | 2 |
| Swipe actions on a row, and Recently Deleted | — | Jordan, Marcus | 2 |
| Quick Add that parses on Return | — | Marcus | 1 |
| Time-of-day alerts | — | Jordan | 1 |
| Inbox | — | Marcus | 1 |
| A shared family list | — | Jordan | 1 |

## Recommendations for 1.2
Ordered by testers affected, times how well it fits the app's role.

**A. Small changes that remove day-one distrust** (each touches one rule or one piece of text)
1. **Nothing dated leaves without a word.** In the Last Week sheet, list last week's unfinished tasks whose date ran out ("Ran out: Draft Q1 roadmap, Dec 2"), with Bring. For one that repeats, add when it's back ("Pay the water bill, Dec 15 · back Jan 15"). It's one condition in `weekRollUp`, and it answers both dealbreakers. (Marcus, Jordan)
2. **Roll up the latest saved week,** not only the one just before, so a skipped week still gets its review ("Since the week of Dec 7"). (Jordan)
3. **The Carry Over tab's caption:** "1 carrying over" (bug 1). (Marcus)
4. **Name a date's repeat with its mode.** The options say "One-Time, every month" for rent and "One-Time, every year" for the domain. (Marcus)
5. **Say which week the Day row means** when the screen isn't on this week ("Day · week of Dec 7"), so W after "Added to next week" isn't a surprise. (Jordan)

**B. Features that deepen the app's role**
1. **A small "Later" line under Dates.** Something like "Next week: 2 · Later: 3", which pages there. That gives the Upcoming both asked for without bringing back the full Coming Up list that was cut. (Marcus, Jordan)
2. **The date's wording.** "until … then it's gone" is read as a deadline by everyone who meets it: 5 testers on Nov 14, both here. Either word it as "last day", or add a separate due meaning that stays and turns red. This is a design decision. Recommendation 1 takes away most of the harm either way. (Marcus, Jordan)
3. **Move a task to another week,** including back to this one, from the date picker or the day chip. (Jordan; 2–4 testers on Nov 14)
4. **Return runs Smart Add** when the words hold a day or a date. (Marcus)
5. **Flag missed weekly repeats in the roll-up** ("Send invoice, not checked Fri Dec 4"). (Marcus)

**C. Big infrastructure: decide on strategy, not on this study.** Time-of-day alerts (Jordan), a shared family list (Jordan), an Inbox (Marcus). Each was named by one tester, and none is a dealbreaker.

## Limits of this study
- **Two testers only** (the user's ask), both re-runs of earlier personas. That's good for comparing, but too few to rank much, and there are no new kinds of users.
- **AI personas** following goal lists, not people. What they know of Todoist and Reminders comes from training and may be out of date (Jordan said so about Reminders' tap count).
- **Simulator only.**
  - Smart Add ran rules-only; the on-device model may read phrases differently.
  - Expiration Reminders weren't seen arriving.
  - Haptics and the day's pulse weren't judged.
- **The day.** Today was Wednesday, Dec 2, 2026, with visits to Mondays Dec 7, 21 and 28 through the clock hook. No task went late midweek, so the Dates tab's late-first order was never seen.
- **One device size** (iPhone 17 Pro).
- **Mac load.** The load average was 100–290, with another session's simulator booted. Several tap and toast claims were timing artifacts (see `verification-notes.md`).

## What happened next (2026-11-23)
The developer chose to fix both bugs and put all four recommendations in 1.2 (A1, A2, A4, A5 and B1, with B1 as the "Next week · Later" buttons). All were built the same morning, uncommitted on `release-1.2`; the details are in the 1.2 plan's scope log. Still open: the date's wording or a due meaning (B2), moving a task to another week (B3), Return running Smart Add (B4), and flagging missed repeats (B5).
