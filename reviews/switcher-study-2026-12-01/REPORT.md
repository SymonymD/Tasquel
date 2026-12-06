# Switcher study: 6 people try Tasquel 1.3 (so far) over their first weeks

**Date:** Tuesday, 2026-12-01 · **Build:** `release-1.3` at 99bf6da (1.3 steps 1 and 2: the Xcode 27 switch and the fixes) · **Aims:** how people coming from other apps get on, what Tasquel gives them that their apps don't, and what 1.3 should add beyond the fixes. The candidates were Move to…, Uncheck All, reminder options, Search, an app icon picker and asking for ratings.

**Status (2026-12-01, evening):**
- **Fixed:** all 11 confirmed bugs, uncommitted on `release-1.3`.
- **Unit tests:** 649 of 649 pass.
- **UI tests:** 150 of 155 pass. Two of the failures are flaky and passed on a re-run. Three fail the same way on 99bf6da too.
- **New tests:** `SwitcherStudy1201Tests`, `SwitcherStudy1201UITests` and `SmartAddUITests.testReturnKeepsAmountsInTheName`.
- **The recommendations:** waiting for your decision.

## How it was run
- **The panel:** six AI testers, each with a persona, an old app and ten goals drawn from it.
  - Four are new: Google Keep, paper, TickTick and Notion.
  - Two are re-runs from the Nov 26 study: Todoist and Apple Reminders.
- **The setup:** each tester had their own iPhone 17 Pro simulator (iOS 27.2) and their own throwaway data, which carried over from run to run.
  - The stand-ins were `-smartAddRules`, `-fakeCalendar`, `-fakeLinkNames` and `-demoRollUp`.
  - Linda ran at Accessibility L text.
- **The clock:** day one was Wednesday, Jan 13, 2027 (midweek, as in earlier studies). Testers then came back on later days with the same data (table below).
- **How they learned the app:** only from screenshots and the accessibility tree, with no source, docs or tests.
- **Load:** testers ran two at a time. The Mac's load average was 100–880, so sessions took 65–80 minutes.
- **Checking:** every bug claim was checked against the code or the screenshots, in `verification-notes.md`. Claims there are cited by ID: P = Priya, L = Linda, T = Tom, Z = Zoe, M = Marcus, J = Jordan.

| Tester | Persona | Coming from | Tour / Help | Came back on |
|---|---|---|---|---|
| Priya | 41, home bakery: orders, restock, a market stall | Google Keep (6 years) | skims; Help after 3 tries | Thu 14, Sat 16, Mon 18 |
| Linda | 68, retired; looks after her husband Frank's pills and appointments; large text | a paper wall calendar and sticky notes | watches every page; Help freely | Mon 18; Mon Feb 22 after 5 weeks away |
| Tom | 33, ER nurse on rotating shifts, a dog | TickTick (3 years) | skips; Help freely | Fri 15, Mon 18, Sun 24 |
| Zoe | 21, biology senior and barista; themed home screen | Notion | skims; Help after 3 tries | Sun 17, Mon 18, Fri 29 |
| Marcus | 29, product manager *(re-run)* | Todoist (5 years) | skips; Help after 3 tries | Thu 14, Mon 18, Wed 20 |
| Jordan | 41, parent of two *(re-run)* | Apple Reminders | skims; Help after a try or two | Mon 18; Mon Feb 1 after skipping a week |

**Where things are:**
- full reports in `personas/`;
- tests in `tests/`;
- key screenshots, each with its accessibility tree, in `evidence/`.

## The headline
**Nobody switches, and all six would keep Tasquel next to their old app for the weekly things: routines, repeating lists and the Monday review.** What sends them back:
- **No reminder at a time.** It was a dealbreaker for four of the six.
- **No search, and no way to move a task to another card.** Each was missed by five of the six.

All three are in the 1.3 plan. The study says they are 1.3: all three were named more often than anything else.

| Tester | Keeps Tasquel for | Keeps the old app for | What would send them back |
|---|---|---|---|
| Priya | the restock and packing lists ("Monday resets them for me") | orders | "one more order turned into a goal, or a customer call where I can't type her name to find her" |
| Linda | Frank's daily checklist next to the pill box | the wall calendar for appointments | "missing a time again, another silent jump to next week, or squinting at a cut-off date picker" |
| Tom | a weekly board, mainly for the Monday review | anything on time (Biscuit's 7 PM meds) | "no 7 PM alert for his meds … that alone sends me back" |
| Zoe | the weekly stuff: shifts, problem sets, the Sunday Reset | notes and the semester view | "the first time I can't find something… or another reset that comes back already checked" |
| Marcus | personal routines and bills | work, meetings | "the first time a task lands in the wrong card and I have to retype it, the first meeting I can't get a nudge for" |
| Jordan | weekly chores and the Monday review | appointments and the shared grocery list | "the first missed appointment" |

## What Tasquel gives them that their apps don't
Ranked by how many testers named it, and how high.
1. **The Last Week review**, with Done, Carried and Left, and Bring, Go and Drop. All six named it; it was first for Tom, Marcus and Jordan.
   - Marcus: "better than my manual Todoist ritual".
   - Tom: "the clearest moment of the trial".
   - Linda: "Paper just sits there".
2. **What happens to each task at the week's end** (One-Time, Carry Over, Repeating), so nothing rots and routines come back by themselves. All six.
   - Priya: "Lists that reset themselves each week… the chore Keep makes me do every week. Big."
   - Tom: "a past shift stays behind, the dog food follows me".
3. **The week drop-down** ("4 due this week, soonest first", late items on top, across every card). Five testers. Tom: "This is my Today + overdue across all lists, and it's good."
4. **Fast entry in their own words.** Four testers.
   - Zoe: 3 taps against 8–10 in Notion, "clearly faster".
   - Marcus and Jordan: the "Added …" note says what it understood.
5. **Bills.** An unpaid one reads "late" and the next is already lined up (Tom, Marcus, Priya).
6. **Goals with day dots.** Logging an earlier day takes a tap (Tom: "easier than back-filling a habit in TickTick").

**What this means for 1.3:** Tasquel's role is the weekly board and its review. Nobody wanted it to become their main to-do app. The three missing capabilities are what people need before trusting that board, rather than a pull toward a general to-do app:
- reminders at a time;
- search across weeks;
- moving a task to another card.

## Over the weeks
The rollovers held. On every return, testers found things where they'd left them, and the Monday sheet explained what had moved.

The surprises came from three places:
- dates that ran out;
- a repeating list's checks;
- the screen jumping to another week.

| Tester | Came back on | What they found | Surprised by |
|---|---|---|---|
| Priya | Thu, Sat, Mon | Late flags on unticked orders. On Monday, Last Week ("10 done · 1 left behind"), with restock back at 0/12 | not knowing which 4 restock items she hadn't bought |
| Linda | Mon; Mon after 5 weeks | Every repeat still going after 5 weeks; "Since the Week of Jan 18" with the cardiologist and bake sale left behind | the monthly refill shown twice ("Jan 22 · late" and today's), and "0 of 16 days hit" ("it sounds like I failed Frank, when I was away") |
| Tom | Fri, Mon, Sun | Wednesday's shift "late" on Friday; on Monday, shifts left behind, chores carried, goals at 0 | that the unticked shift was "late" |
| Zoe | Sun, Mon, Fri 29 | The Sunday Reset with last week's 4 checks still on; her "by Monday" reading gone from the board on Jan 29 (under Left, with Bring) | the reset not being fresh ("nearly a dealbreaker") |
| Marcus | Thu, Mon, Wed | His pinned "by Friday" roadmap gone from its card on Monday; brought back without a date | a deadline that "silently left its card" |
| Jordan | Mon; Mon Feb 1 | Trash back for Tuesday and rent on the 1st; bought groceries stayed in last week | rebuilding the grocery list (about 42 taps); Feb 1's sheet titled "Week of Jan 18", with the missed Jan 26 trash night mentioned nowhere |

## Since the last study
Marcus and Jordan, who were on the Nov 26 panel.
- **Better:**
  - Carry Over by default kept everything for Jordan again.
  - The late bill's own options, date and VoiceOver now say it's late. One row was missed: bug 5 below.
  - Marcus found the drop-down's Last Week button and Pin by himself.
  - Last Week after a long break now covers every week since the last visit, as Linda saw.
- **Still there:**
  - Moving a task is still Marcus's dealbreaker (step 3).
  - A time and alert is still Jordan's dealbreaker (step 5).
  - Deadlines that run out still cost trust. This time it was Zoe and Marcus, after four testers on Nov 26; recommendation B1 there is still your call.
- **Not built from the Nov 26 list:**
  - A2: the "Added" note says when a date is only offered.
  - A3: the screen stays where it is, with "· Go". The jump got 4 testers this time, after 3 on Nov 26.
  - A4: Return reads counts like "3x".
  - A5: Pin in the task's options. Jordan needed Help for it both times.
  - A6: Last Week lists missed repeats (Jordan, both times).

## Bugs found and confirmed
None is new in 1.3. Each was already in 1.2 or earlier.

| # | Bug | Seen by | Where | Fix |
|---|---|---|---|---|
| 1 | **A number with a plural word becomes a goal when Return reads a day,** and the goal's editor takes the keyboard. "Diaz 40 cupcakes Saturday 9am" became the goal "Diaz 9am", 40 cupcakes, twice, and the next line typed went into the editor. "…bring 2 pies" became a goal of 2 pies. The rules run after the model, so a phone does the same (P1, L3, T3) | Priya, Linda, Tom | `ParsedTask.swift:484` (`unitAmount`), `TaskRowCard.swift:4493` (`submitTyped`) | One rule: Return reads only a day, a date and the mode, and a type and an amount come only from the sparkles. Or Return offers the goal as a chip ("Goal of 40 cupcakes?"), as it does a date |
| 2 | **A written-out date loses the time after it.** After Set Date, "Cardiologist Dr. Patel Thursday Jan 21 at 10:30" became "Cardiologist Dr. Patel" (L2). A bare day keeps its time in the name ("Dentist 3 PM"); a written date doesn't | Linda | `TypedDate.swift:141` (the date detector's match takes "at 10:30") | End the date's range before "at <time>", so the time stays in the name until tasks have a time |
| 3 | **A stray " ," where a date was taken out.** "Bake sale Saturday Feb 20, bring 2 pies" became "Bake sale , bring" (L3) | Linda | `TypedDate.swift:319` | No space before a comma when joining the words |
| 4 | **A short day name before a time range isn't read.** "Shift Wed 7p-7a", "Shift Thu 7p-7a", "Shift Tue 7a-7p" and "Shift Fri 7p-7a" got no day, while "Shift Saturday 7a-7p" did. That cost him 4 taps per shift, and Help promises short day names work (T1) | Tom | `ParsedTask.swift:897` (`weekdayNamed`; `dayTail` doesn't know "7p" or a range) | Let a day be followed by "7p", "7a" and a range ("7p-7a", "9-5") |
| 5 | **A late bill reads as not late in the drop-down.** Dates showed "Pay Amex · until Fri, Jan 15" while the card said "Jan 15 · late" (M1, L6). It's the one place the Nov 26 fix (cba15af) missed | Marcus, Linda | `WeekPanel.swift:466` | "Jan 15 · late" for an unpaid bill, as on the card |
| 6 | **Later listed a deleted task until its week came** (Z1). Later reads the saved weeks ahead as stored, and next week's carried copy stays there until that week syncs | Zoe | `WeekOverview.swift:201` (`comingUp`), `ChecklistStore.swift:2838` | Later reads each week as it would be shown (synced), or deleting a task removes its untouched copies in weeks saved ahead |
| 7 | **A task taken from Repeating to One-Time keeps its weekday.** The row showed "Sun" plus the date, while the options showed only the date (Z2) | Zoe | `ChecklistStore.swift:2877` (`updateTaskMode`) | One rule: a task that isn't Repeating and has a date has no weekday |
| 8 | **Last Week after a skipped week is headed "Week of Jan 18"**, not "Since the Week of Jan 18". On Feb 1 that read as the wrong week (J1) | Jordan | `WeekOverview.swift:108` (`coversWeeks`) | Say "Since the Week of …" whenever the first week covered isn't the week before |
| 9 | **At accessibility text sizes, the options popover's calendar can't be read:** day numbers split over two lines, "Re-/peat" (L1). Since 1.1 | Linda | the options popover keeps its iPhone width | At accessibility sizes, open the calendar as a sheet, or full width |
| 10 | **At accessibility text sizes, text is cut or crushed** (L9): the Last Week sheet opens at half height and shows only its header; Carried rows break words a letter at a time ("pre- / scrip- / tion"); "Add Task · Next Week" becomes "Add Task ·…"; the delete message is cut | Linda | LastWeekSheet, the add row, the delete message | Open Last Week full height at those sizes; let rows stack their buttons below the name |
| 11 | **Help sends people the wrong way on moving a task.** "Drag a task by its handle to move it" means reorder within the card; Tom dragged the handle onto another card. Help is silent on moving between cards, and four testers looked (T4) | Tom; Zoe, Marcus, Jordan looked | `HelpSheet.swift:52` | "…to reorder it"; and a Q&A entry for moving, once step 3 exists |

**Smaller items, confirmed:**
- **Parser gaps:**
  - "pills 8am and 8pm every day" is once a day, not twice;
  - "every month" with no date isn't read as monthly;
  - "10 min after each shift" became a 10-minute total (L4, T2).
- **"Until" on a late item:** the Every Month drop-down calls it "until Fri, Jan 22", a date already past (L6).

**Checked and not bugs:**
- **"The delete message lasts 3 s":** it lasts 5 s; the Mac was under load (P5).
- **"There's no Help":** it's in Settings ▸ Help. At Linda's text size, Settings is seven screens tall, and her swipe skipped past it (L, not found).
- **Add Category's + "not hittable":** four testers' tests hit this. It's iOS 27's accessibility frame for Done taking in the + (known from step 1). Taps reach each button (T9).
- **The drag handle is hidden from VoiceOver:** on purpose; VoiceOver uses Move Up and Move Down (T10).
- **An image labelled "Move":** it's the folder symbol's own name, seen only in the tree (T11).
- **No notification prompt:** throwaway data never asks (J3).
- **"Tasquel 1.2 (16)" in About:** the version bump hasn't been made.
- **Edit's + not tappable at first:** not reproduced (L10).
- **A Feature Ideas row maybe ticked:** throwaway data, and nothing was sent (M11).

## By design, but people tripped on it
These follow rules you chose. The question is whether the rule, or how it's shown, should change.

| What happened | Rule | Testers |
|---|---|---|
| **After Set Date on a date weeks off, or a day already gone by, the screen went to that week.** Priya and Linda then typed their next tasks there by mistake, and Jordan's rent landed in next week | a one-time task goes into its date's week, and the screen follows | **4** (Priya, Linda, Zoe twice, Jordan); 3 on Nov 26 |
| **A repeating list came back with last week's checks.** The only reset is tapping the list's own circle twice, which nobody is told about | a repeating list keeps its checks (your rule, 2026-11-26) | **3**: Zoe ("nearly a dealbreaker"), Priya (found on her 4th try), Jordan (12 grocery tasks rebuilt one by one, about 42 taps) |
| **A deadline ("by Friday", "by Monday") left its card when it ran out,** and Bring brought it back without a date | a date is a task's last day; only Every Month dates stay late | 2 (Zoe, Marcus); 4 on Nov 26 |
| **Return applied a day at once but only offered a date,** with the date's words kept until Set Date; "Gym 3x this week" stayed as typed | Return reads a day or a date; a written date is offered; counts only from the sparkles | Marcus (and on Nov 26) |
| **Undo only reaches the last delete;** Undo Smart Add takes the typed words with the task | one Undo; Undo Smart Add takes the task back entirely | Priya, Marcus |
| **An unpaid monthly refill showed twice after 5 weeks away** ("Jan 22 · late" and today's) | an Every Month task left unchecked is an unpaid bill, and the next one comes too | Linda |
| **"0 of 16 days hit" after a trip away** | Last Week counts the goals of the first week covered | Linda |
| **A day in the middle of a name stays in it** ("Chen … Friday pickup") | a day leaves the name only at the end or before a time | Priya |
| **A time stays in the name and nothing uses it** ("Dentist for Ava 3:40 PM", "Biscuit's meds 7pm"); "night" left with the day without a word | no time field yet | Jordan, Tom, Linda |
| **A task with a day and no date gets no reminder, and nothing says so** | reminders come the day before a date | Jordan |
| **A swiped-open trash stays open after a tap elsewhere, over the options button;** Tom's test deleted a goal through it (Undo was offered) | it closes when tapped, swiped back, its line tapped, or another opens | Tom |
| **Adding a card with ✓ ended Edit,** so he had to tap Edit again to delete the starter cards | Edit ends when Add Category closes | Tom |
| **A one-time shift reads "late" the day after** | a past day not ticked is late | Tom |

## Switching friction in onboarding and setup
- **The starter cards.** Every tester deleted three or four of the five, one at a time, each with a confirmation (as on Nov 26).
- **The icon menu** is longer than the space above the keyboard. "Pets" and "Nature" were missed (Tom, Zoe).
  - **Emoji icons** were Zoe's "Notion moment".
  - **Changing a card's icon later** took her three tries. It's under the card's pencil, and Help's Q&A says so.
- **Help answered** reminders (Tom, Jordan), Pin (Jordan) and Last Week.
  - **It didn't answer** moving a task (four testers looked), and its wording misled Tom (bug 11).
  - **Linda never found it** at large text (see "Checked and not bugs").
- **Return vs the sparkles** is still invisible.
  - Marcus never tried the sparkles.
  - Priya's goal mishap came from Return, not the sparkles.
- **The drop-down's Last Week button:** Zoe, Marcus and Jordan found it; Tom thought the review showed only once.

## What they'd miss
| Capability | Dealbreaker for | Also wanted by | Count |
|---|---|---|---|
| A time on a task, and an alert at it (and how early) | Linda, Tom, Marcus, Jordan | Priya | **5** |
| Search, across weeks | Priya, Marcus | Tom, Zoe, Jordan | **5** |
| Moving a task to another card | Marcus | Priya, Tom, Zoe, Jordan | **5** |
| Flags, priorities or labels (Pin is half of it) | — | Tom, Zoe, Marcus, Jordan | 4 |
| Streaks, history, a month view or recap | — | Tom, Zoe, Marcus, Linda | 4 |
| A fresh repeating list / Uncheck All | — (Zoe: "nearly") | Priya, Zoe, Jordan | 3 |
| Deadlines that stay until done | — | Zoe, Marcus | 2 (+4 on Nov 26) |
| Recently Deleted, or more than one Undo | — | Priya, Marcus | 2 |
| Colours: per card, or an accent; an app icon to match the look | — | Priya (card colours), Zoe (sage, a Seasonal icon) | 2 |
| An Inbox, or "#card" while typing | — | Tom, Marcus | 2 |
| Morning and evening as parts of one goal | — (Linda: "close to") | — | 1 |
| Skip a goal's day on purpose (Won't Do) | — | Tom | 1 |
| One repeating task on two days | — | Zoe | 1 |
| A shared list | Jordan (groceries) | — | 1 |
| A widget | — | Zoe | 1 |

## Recommendations for 1.3
Ordered by testers affected × how well it fits Tasquel's role.

**A. Small changes that remove distrust** (each touches one rule or one piece of text)
1. **The confirmed bugs 2–8 and 11.** Each is one rule or one string. (Linda, Tom, Zoe, Marcus, Jordan)
2. **Bug 1, decided as one rule:** Return reads a day, a date and the mode, and nothing else. It's the only thing that made Priya call orders a dealbreaker. (Priya, Linda, Tom)
3. **Keep the screen where it is** when a task goes to another week: "Added to the week of Jan 25 · Go". This is the Nov 26 A3 again, now at 4 testers. (Priya, Linda, Zoe, Jordan)
4. **Large text: bugs 9 and 10.** (Linda)
5. **Close a swiped-open trash on any tap elsewhere,** as Mail does. (Tom)

**B. Features: the plan's steps, in this study's order**
1. **A time on a task, with an alert at that time and "how early"** (step 5, its second half). Five testers, four dealbreakers. The first half, choosing when the 9 AM reminder comes, answers none of them alone. Read a typed time ("3:40 PM", "7pm", "at 10:30") as an offer, like a date. (Linda, Tom, Marcus, Jordan, Priya)
2. **Move to…** in the task's options (step 3), and a Help entry for it. Five testers. Drag between cards can wait. (Marcus, Priya, Tom, Zoe, Jordan)
3. **Search** (step 7, now marked the first to move to 1.4). Five testers, two dealbreakers, so this study argues against dropping it first. A small version would do: a field at the top of the week drop-down, searching saved weeks, which Tom and Zoe both asked for. (Priya, Marcus, Tom, Zoe, Jordan)
4. **Uncheck All** (step 4), shown where people see "checks kept". Or "Fresh each week" as the choice there. (Zoe, Priya, Jordan)
5. **Deadlines that stay until done:** still your call from Nov 26. Six testers over two studies. (Zoe, Marcus)

**For 1.4 or later:**
- Last Week listing missed repeats (Jordan, twice);
- skipping a goal's day on purpose (Tom);
- streaks and a month recap (the "Stats & Charts" idea);
- flags in the drop-down;
- Recently Deleted.

**The two other proposals:**
- **The app icon picker:** one tester asked (Zoe, wanting an icon to match Seasonal, and her own colours). It fits a later release. This study doesn't push it into 1.3.
- **Asking for ratings:** no tester met it, so the study can't judge it. One thing it can say: the moment testers liked most was Monday's Last Week sheet, and the moments that lost them were a missed time, a jump to another week, or a search with no field. A rating ask timed after the first, never near the others, would meet people at their best.

**C. Big infrastructure: decide on strategy, not on this study.**
- Sharing (Jordan's groceries; planned for the paid version);
- a widget (Zoe);
- Siri (Jordan);
- an Inbox or "#card" capture (Tom, Marcus).

Each was wanted by one or two testers, and each pulls Tasquel toward a general to-do app.

## Limits of this study
- **The testers aren't people.** They're AI personas following goal lists, and their knowledge of their old apps comes from training and may be out of date.
- **Simulator gaps:**
  - Smart Add ran rules-only. The rules run after the model on a phone too, so bugs 1–4 hold on a device; a phone's model may read more of the parser gaps.
  - Notifications can't be seen arriving, and throwaway data never asks for permission.
  - No haptics.
  - One device size (iPhone 17 Pro).
- **Clocks:** the app's clock ran from Wed, Jan 13, 2027 to Mon, Feb 22, 2027. The Seasonal look follows the Mac's real date, so it showed Fall.
- **One large-text tester.** Only Linda ran at an accessibility size; bugs 9 and 10 come from her alone.
- **Load:** two at a time, at a load average of 100–880.
- **Test-code slips** (not counted against the app):
  - Marcus's and Zoe's tests typed into a card left open;
  - Tom's test tapped a trash button it couldn't see;
  - Jordan's test added a stray "T".
- **Not in this build:** a ratings prompt, so it wasn't tested.
