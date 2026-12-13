# Switcher study: 6 people try Tasquel 1.3 over 3 to 8 weeks

**Date:** Saturday, 2026-12-12 · **Build:** `release-1.3` at ecbd343 · **Aims:** how people coming from other apps get on with what changed in 1.3 since the Dec 7 study, where those parts collide with each other and with older rules over several weeks, and what to change before 1.3 ships.

**What was in focus:**
- the Weeks calendar with colored chips, and the house that stays open;
- Skip's countdown;
- two-a-month and every-N repeats;
- days tasks (dots), and a daily goal's time and alert;
- the restyled Review Last Week;
- Settings ▸ Reminders with its Help;
- removing a saved category with a swipe;
- the icon picker's order;
- the paper backdrop and darker text.

## How it was run
- **Testers:** six AI testers, each with a persona, an old app and ten goals taken from that app. Their return days were part of the goals, and every goal set two features against each other. Four came back from the Dec 7 panel (Linda, Marcus, Jordan, Dana). Two are new (Rosa, Theo), chosen for the new repeats.
- **Device:** each had their own simulator (iPhone 17 Pro, iOS 27.2) and their own throwaway data, kept between runs.
- **Setup:**
  - The app's clock started on **Wednesday, Dec 16, 2026**: midweek, so "already gone by this week" and "next week" both came up.
  - Smart Add ran its rules-only stand-in, with made-up calendar events and link names.
  - Last Week opened by itself on a new week, as with real data.
- **A simulator is a floor:** no Apple Intelligence, and no notifications scheduled or shown.
- **What testers could see:** only screenshots and the accessibility tree. They had no source, docs or tests; the project notes and earlier tests were removed from their copies, and they started outside the project folder.
- **Pacing:** two waves of three, 45–62 minutes each. The Mac's load stayed reasonable (Jordan saw 400–700 as wave 2 built, then quick runs).
- Every bug claim was checked against the code or the screenshots: `verification-notes.md`.

| Tester | Persona | Coming from | Tour / Help | Came back on |
|---|---|---|---|---|
| Linda (back) | 68, retired school secretary, runs her husband's heart routine; Accessibility L text | a paper wall calendar and sticky notes | watches every page; Help freely | Thu Dec 17, Mon Dec 21, Mon Jan 11 |
| Rosa (new) | 44, office manager; kids at their dad's on the 2nd and 4th weekend | Cozi | skims; Help freely | Sat Dec 19, Mon Dec 28, Fri Jan 22 |
| Theo (new) | 38, firefighter/paramedic on 24 on, 48 off; dark mode | Google Calendar | skips; Help after three tries | Thu Dec 17, Sun Dec 20, Thu Dec 31, Mon Feb 8 |
| Marcus (back) | 29, product manager | Todoist | skips; Help after three tries | Thu Dec 17, Mon Dec 21, Mon Jan 4 |
| Jordan (back) | 41, parent of two | Apple Reminders | skims; Help after a try or two | Sat Dec 19, Mon Dec 28, Thu Jan 14 |
| Dana (back) | 36, freelance bookkeeper | Rocket Money | skims; Help after a try or two | Fri Dec 18, Mon Dec 28, Fri Jan 15 |

**Where things are:**
- Full reports: `personas/`.
- Briefs as sent: `briefs/`.
- Tests: `tests/`.
- Key screenshots, each with its accessibility tree: `evidence/`.

## The headline
**Repeats that aren't weekly are where trust breaks over time.** Five of the six came back from a few weeks away to the same thing. A missed date either sat "late" beside its next one, both marked "Duplicate", or vanished with no trace. That was a dealbreaker for Marcus, Jordan and Dana.

**Nobody switches outright.** Jordan comes closest: "For the weekly stuff, yes." Linda now keeps it for her husband's daily pills, which Dec 7's version couldn't do. Weekly routines worked for everyone.

The second most common problem: four of the six tried to **skip one date** of a repeat (Christmas's handoff, a traded shift, the Christmas Eve retro, a paused phone bill) and couldn't. Skip only works on weekly Repeating tasks. Jordan's weekly piano was the one case where it worked, and he called it "clearly better than Reminders".

| Tester | Keeps Tasquel for | Keeps the old app for | What would send them back |
|---|---|---|---|
| Linda | her husband's daily pills and blood pressure: bell times, fresh dots each week, the visit and the late refill "exactly right" after three weeks away | the wall calendar's month | "the misread refill: a year away"; "pale little letters I can't darken"; four screens of scrolling at her text size |
| Rosa | Sofi's chores ("better than Cozi") and her own to-dos | Cozi, as the family calendar | "the Christmas swap confusion and no month at a glance" |
| Theo | a chore list: gear bag, furnace filter, the gym count | Google Calendar, for shifts | "the month view skipping shift days, no way to skip a traded shift, and stale 'late' shifts" |
| Marcus | a side board for his Monday review ("better than Todoist") | Todoist | "the duplicates after time away, and edits that silently change a repeat" |
| Jordan | the weekly family rhythm and groceries | Reminders, for the every-2-weeks items and the list shared with his partner | "two recycling rows and two allowances tagged Duplicate"; no shared list; "1 hour before" set task by task |
| Dana | client work and the weekly routine | Rocket Money, for bills | "the missing Jan 11 invoice. One bill quietly skipped while I was away means I can't trust it with rent." |

## What Tasquel gives them that their apps don't
Ranked by how many testers named it, and how high.

1. **Last Week, the roll-up** (all six). It was Marcus's top strength: "real value for my Monday ritual … better than Todoist." Rosa, Theo, Jordan and Dana ranked it third or fourth, Linda fifth ("but I saw it only once").
2. **Typing a line the way they'd say it** (five). Rosa: "It knew the Fridays. That was my one test, and it passed." Theo: "Typing in plain words worked for 'every 3 days … 7am', 'first Tuesday of every month 7pm' and 'every 90 days' … That beats Google Calendar's forms." Dana: "Smart Add understood '2nd and 4th Monday of every month.' Honestly better than I expected." Jordan and Marcus named it too.
3. **Weekly routines that come back on their own** (five):
   - Linda: daily pills come back fresh with last week's ticks kept.
   - Rosa: chores as day dots.
   - Jordan: Skip This Week for one piano lesson.
   - Theo: the weekly gym count.
   - Dana: invoices on the 2nd and 4th Monday next to her bills.
4. **The week on one board** (Jordan, Marcus, Dana). Dana: "Client work and bills on one weekly board … Rocket Money can't hold 'Send invoices.'"
5. **Late things stay until done** (Dana, Linda, Theo). Dana ranked it first: "Late bills stay put and turn orange until I tick them … That's exactly my rule, when it works." Linda: "Jan 3 · late" for the refill after three weeks away.
6. **Reminders at a set time with a bell** (Linda, first: "The fridge can't call me").

**What this means for 1.3:** Tasquel's role holds: a weekly board for routines, chores and to-dos, with a review. Nobody wants it as their calendar, and the 1.3 repeats pull it toward one. To keep that role, a repeat's dates have to be trustworthy over time away: one row per repeat, nothing vanishing unsaid, a skip for any one date. That matters more than making the Weeks calendar a full month view.

## Over the weeks
| Tester | Came back on | What they found | Surprised by |
|---|---|---|---|
| Linda | Thu Dec 17 | today's dots, and yesterday's still tappable | nothing |
| Linda | Mon Dec 21 | Last Week, pills reset to 0/7, weigh-in "Today", refill "Next Sun" | the not-yet-due refill and visit listed as "Unfinished last week" |
| Linda | Mon Jan 11, three weeks away | refill "Jan 3 · late", potluck under Left Behind, visit "Thu 10:30 AM", nothing doubled | the skipped week of exercises left no trace; Last Week covered only the week of Dec 21 |
| Rosa | Sat Dec 19 | swim "Today", chores 0/2 | this week's card still promised the skipped Christmas handoff |
| Rosa | Mon Dec 28 | Christmas gone, Jan 8 next, the bags Left Behind | right in the end, after a week of screens that disagreed |
| Rosa | Fri Jan 22, three weeks unopened | handoff "Today 6:00 PM" | the orthodontist twice (Jan 5 late and Feb 16), and Jan 8's handoff gone without a trace |
| Theo | Thu Dec 17 / Sun Dec 20 | each shift on its day | two "Pack gear bag" rows; Dec 23 shown only as "Not here yet" |
| Theo | Thu Dec 31 | the Jan 1 shift and the Jan 5 meeting right | shifts on Dec 23, 26 and 29 gone silently; Last Week said nothing |
| Theo | Mon Feb 8, five weeks away | the rotation right: no drift | "late" copies of Jan 1's shift, Jan 5's meeting and Jan 30's filter, all "Duplicate"; Feb 2's meeting nowhere |
| Marcus | Mon Dec 21 | Last Week, his order kept | the late expense report beside its next one, both "Duplicate" |
| Marcus | Mon Jan 4, two weeks away | every date right | three expense reports, two 1:1s, two water-plants rows |
| Jordan | Sat Dec 19 | groceries "Today" | the allowance "late" and its repeat chip gone; piano "Thu · late" though the lesson happened |
| Jordan | Mon Dec 28 | piano skipped as asked, trash back | recycling twice; the grocery list still ticked from last week |
| Jordan | Thu Jan 14, two weeks away | piano today | recycling and allowance each doubled, "Duplicate" |
| Dana | Mon Dec 28 | invoices "Today", rent and the contractor for Fri | "Unfinished last week" for bills not yet due |
| Dana | Fri Jan 15, two weeks away | rent and the contractor "Jan 1 · late", the Jan 15 trio "Today" | the Jan 11 invoice never existed: Later's next was Jan 25, and Last Week said "Nothing left behind" |

**What the app did well over time:**
- Weekly Repeating tasks reset quietly every time.
- Theo's every-3-days rotation never drifted in eight weeks.
- Linda's three weeks away came back exactly as she expected.
- Late bills stayed until paid (Dana).
- Skipped weeks stayed skipped (Jordan, Linda).
- A week-start change moved nothing (Marcus).

## Collisions
1. **Repeats × time away** (5 testers). A dated repeat that isn't weekly is Carry Over, a deadline: a missed date stays late, and its next date comes too, so two or three rows pile up (Theo, Rosa, Jordan, Marcus; Dana's preview of February). Dates that pass while the app isn't opened are skipped with no trace (Dana's Jan 11 invoice, Rosa's Jan 8 handoff, Theo's Feb 2 meeting and Dec 23–29 shifts). Whether a missed date leaves a late row depends only on whether its row was made before you went away: Marcus has two late expense reports, while Theo's Feb 2 never existed. **Decision 1.**
2. **The Duplicate mark × repeats and times** (all six). The mark compares names and the day of the week, not dates or times. So it marks a late copy beside its next one (Theo, Rosa, Jordan, Marcus, Dana), morning and evening pills (Linda), and the contractor on the 1st and the 15th (Dana). Bug 1.
3. **Every few days × the weekly board** (Theo, Marcus). A week holds one live copy of a line, plus one next date shown a week ahead. So a repeat under a week apart shows one date a week:
   - the Weeks calendar has no ring on Dec 20, yet on Dec 20 the board says "Shift Today";
   - Later said Jan 5 when Dec 24 came first;
   - next week's card skipped Fri 25 and Sat 26.
   Bug 4.
4. **Skip in the date's week × this week's announcement** (Rosa). The handoff skipped in the week of Dec 21 was still "Next Fri · Dec 25" in this week's card, and Dec 25 couldn't be set again. Bug 6.
5. **A weekday × a date repeat** (Marcus). Tapping F in the options removed "every 2 weeks" without a word: a day clears the date, and the repeat goes with it. Bug 7.
6. **A delete × Search** (Jordan). After deleting the trash series, Search still listed it in a later saved week, and Go found a week without it. Bug 9.
7. **Smart Add × a date gone by** (Linda, Theo). "Every 30 days, last refill December 4" became Dec 4, 2027, and "every 90 days, last done Nov 1" became Nov 1, 2027. Bug 3.
8. **Skip × going to the background** (Linda). A counting Skip is confirmed when the app leaves, and leaves no line: she reopened to find exercises gone, "no PT, Christmas" nowhere to be seen. By design.
9. **One Hide Until question at a time** (Dana). Rent's question went unanswered, so the other four bills never got theirs and sat in every week until due. By design.

**No collision:**
- A skipped week stayed skipped, and January came back (Jordan, Linda, Rosa in the end).
- Moving a bill's date kept its repeat and the next month (Dana).
- A week-start change kept repeats and dates (Marcus).
- A two-a-month repeat held its places for months (Marcus, Dana, Rosa).

## Since the last study
**Dec 7's two biggest problems are fixed:**
- **Deadlines that ran out now stay late** (four dealbreakers on Dec 7). Dana now ranks late bills first among what Tasquel gives her. Linda's refill came back "Jan 3 · late".
- **Set Date no longer moves the screen to another week** (six of six on Dec 7). Smart Add's "Added to the week of Jan 4 · OK / Show" and "Added to next week" read as clear to everyone (Linda: "plain-English popups").

**Other Dec 7 wishes, built and used:**
- **Linda's daily routine** (her one reason not to switch on Dec 7, when "the app said Frank's pills were already done") is now days tasks with dots. She keeps it for that.
- **Skip This Week** (Jordan's Dec 7 dealbreaker) is his top strength now.
- "The day before" as an alert (Theo used it). Search in plain sight (Theo, Jordan, Marcus).

**The swing:** making deadlines stay late now catches the opposite case. Appointments, shifts, meetings and lessons typed as repeats are Carry Over, so they stay "late" and pile up as duplicates (Theo, Rosa, Jordan, Marcus). Two a month already runs out on its day (the user's pick 16a). The other repeats don't.

**Still there from Dec 7:**
- "Until" over an appointment's date: Linda, Rosa and Theo (Dec 7's A3: Dana, Jordan, Linda, Priya, Zoe).
- No default alert lead: Jordan and Theo (Dec 7: Marcus, Jordan, Zoe).
- Icons with no words on the swipe buttons: Linda asked for labels; Jordan never found Uncheck All on a swipe right (Dec 7's A6).
- A month view: Linda again, now Rosa and Theo too. The Weeks calendar is the closest thing, and all three used it.
- A delete that ends the whole series without asking: Jordan again, though Skip now sits beside the trash.

**New this time:**
- duplicates after time away;
- every few days showing one date a week;
- Smart Add leaving the weekday in two-a-month names;
- dates passing unseen while away.

## Bugs found and confirmed
| # | Bug | New in 1.3? | Seen by | Where | Fix |
|---|---|---|---|---|---|
| 1 | **"Duplicate" ignores dates and times.** A late copy beside its next one, morning and evening pills, and the contractor's 1st and 15th are all marked. | The date-aware rule is 1.3; a late bill beside next month's could happen in 1.2, but 1.3's repeats make it common | **all six** | `Models.swift:1694` `isDuplicate(of:)` | Tasks dated on different days, or at different times, aren't duplicates. Copies of one repeat never are. |
| 2 | **Smart Add leaves words in the name.** The weekday of a two-a-month or monthly-weekday repeat ("Team retro Thursday", "Kids go to Dad's Friday", "Send invoices Monday", "Union meeting Tuesday"). And, in the rules, ", next", ", last refill", "starting December 22", "and 15th". | yes (the weekday) | Rosa, Theo, Marcus, Dana; Linda, Jordan for the rest | weekday: not traced (`TypedDate.swift:762` takes it in, so a later step puts it back); the rest: the every-N and every-2-weeks paths cut only the repeat phrase | Keep the weekday out of the name when the date phrase holds it; drop "next", "last …", "starting". The weekday is likely on a device too: the name is all the model reads. |
| 3 | **"Every 30 days" or "every N days" with a date gone by → next year.** "Last refill December 4" → Dec 4, 2027; "last done Nov 1" → Nov 1, 2027. | yes | Linda, Theo | `TypedDate.swift:597-600`, `:618-623` | Step a gone-by date forward by the period, as Every Month already does; with "last …", step at least once (Jan 3, Jan 30). |
| 4 | **The Weeks calendar, Later and later weeks skip dates of a repeat under a week apart** (every 3 or 4 days). | yes | Theo, Marcus | `ChecklistStore.swift:2988` `calendarDates`; `WeekOverview.swift:230-240` `comingUp` | Rings: walk each repeat's next dates through the week. Later: take a line's soonest from its head, not from saved weeks' rows. |
| 5 | **Pop-ups cut off.** The options' Move/Done under the floating Edit (a tap opened Edit mode); the date pop-up over a high row with no day grid; at Accessibility L, "✕ Date" wrapping to "Dat/e" and the bell cut off; the tour's "Turn On Calendar Events" under "Let's Go!". | not traced | Jordan, Marcus, Linda | the options and date pop-ups' placement; the tour's last page | Keep pop-ups above the bar and give the grid its room; let the date pop-up's bottom row wrap at large sizes. |
| 6 | **Skipping a repeat in the week of its date leaves this week's copy promising it.** "Next Fri · Dec 25" stayed until the week changed, and Set was off for Dec 25. | yes | Rosa | `syncTasks`' skipped lines; the earlier copy keeps its date | A skip in the week holding a line's date moves the earlier week's announcing copy on to the next date. |
| 7 | **Picking a weekday ends a date's repeat without a word.** | probably 1.2 | Marcus | `TaskOptionsPicker.swift:593` `pickDay` | On a repeating date, a weekday moves the date to that day and keeps the repeat. |
| 8 | **"Every 2 weeks Friday" loses Friday** and starts in 14 days (Wed Dec 30), called One-Time. | the weekday gap is 1.2's; one period on is 1.3 | Marcus | `TypedDate.swift:567` (a weekday only after "on") | Accept "every 2 weeks Friday" and "every 2 weeks on Fridays". |
| 9 | **Search finds a deleted repeat in a later saved week**, and Go shows a week without it. | yes (Search) | Jordan | `ChecklistStore.swift:2923` | Search later saved weeks as they will be (`weekAsItWillBe`), as Later does. |
| 10 | **Custom… alert opens on a day after the task** when the task is today (a Dec 20 7 AM shift → Dec 21, 7 AM). | yes | Theo | `TaskOptionsPicker.swift:548` | Never later than the task's date; today for a task today or tomorrow. |
| 11 | **The drop-down's "soonest first" puts some late tasks under this Thursday and Friday,** below today, while other late ones are on top. | not traced | Theo | `WeekOverview.swift:181` dates by the weekday before lateness | A late task sorts by its date, ahead of the rest. |
| 12 | **A days goal's options show Day "Any"** while its row says "Mon, Wed". | yes | Jordan | the options' Day row shows `dayOfWeek`, not the plan days | Show the plan days there. |
| 13 | **App Icon at Accessibility L shows two tiles, with nothing to say there are four more.** | yes | Linda | Settings ▸ App Icon carousel | Let the next tile peek in at large sizes, or wrap into rows. |

**Smaller items, confirmed but cosmetic:**
- Last Week calls every carried task "Unfinished last week", including bills and visits not due yet (Linda, Jordan, Dana).
- VoiceOver says "expires in 29 days" for a doctor's visit or a bill, and Settings says "Expiration Reminders" (Linda, Rosa, Jordan, Dana).
- The Study card's book icon reads "Bookmark" to VoiceOver (Jordan).

**Checked and not bugs:**
- **Add Category's + "not hittable" under Done Editing** (Linda, Rosa, Marcus, Dana). Known since 1.3 step 1: on iOS 27 Done's accessibility frame takes in the +'s glass, but taps go to each. Whether VoiceOver touch picks Done needs a device.
- **The "Weekly" chip reading "Weekly" while off** (Marcus). It's a toggle named for what it turns on; VoiceOver says "Repeat, Off".
- **Taps under the floating bar** that opened Edit or Settings (Theo, Marcus, Dana). The tests tapped where the bar floats.
- **Rosa's "4-second" countdown.** It's five seconds; her screenshot caught it at 4.
- **Linda's skip applied though she "never pressed Confirm".** Going to the background confirms a counting Skip.
- **The preview of the week of Jan 4 leaving out unpaid bills** (Dana). A preview can't know a bill will go unpaid.

## By design, but people tripped on it
These follow rules the developer chose. The question is whether the rule, or how it's shown, should change.

| What happened | Rule | Testers |
|---|---|---|
| A missed shift, meeting, lesson or appointment stayed "late" for weeks, beside its next one | A dated repeat that isn't weekly is Carry Over, a deadline that stays late; a monthly weekday counts as a bill | Theo, Rosa, Jordan, Marcus |
| Dates that passed while the app wasn't opened left no trace, and Last Week said nothing | The next date placed is the first not yet past; only a paid bill gets its missed date back; weeks never opened aren't made, and Last Week lists saved weeks | Dana, Rosa, Theo (dates); Linda, Rosa, Theo, Jordan, Dana (Last Week) |
| No Skip for one date of a monthly, two-a-month or every-N repeat; a later week's copy says "Not here yet" | Skip is for Repeating tasks; later weeks' next dates are read-only previews | Rosa, Theo, Marcus, Dana |
| "Next Fri" read as this Friday | "Next" is next week's day | Linda, Rosa, Jordan, Marcus |
| "Until" over an appointment's date | A carry-over's date is how long it stays | Linda, Rosa, Theo |
| A far date sat in every week until it came (car insurance for 8 weeks; "Q1 doc due Jan 8"; the handoff every week) | A dated carry-over stays from now to its date; Hide Until is for repeats only, asked once, one at a time | Dana, Marcus, Rosa |
| The skipped week vanished with no mark, and couldn't be brought back once confirmed | A skip leaves no line; Undo only while it counts | Linda, Rosa |
| A goal added Wednesday can't log Monday | Days before a goal was set up take no tap | Rosa, Jordan |
| "Every 30 days" became every month | 28–31 days read as Every Month | Linda, Dana |
| The day reads backwards; a new task went above a dragged one | Newest first (the user, 2026-12-04) | Linda, Marcus |
| A late repeat's options lost its repeat chip | A late bill says "carries over until it's done"; the repeat stays | Jordan |
| A swipe-delete ended the whole trash series | A delete stops a repeat; Skip sits beside it | Jordan |
| Piano showed "Thu · late" though the lesson happened | A day gone by unticked shows late | Jordan |
| The day-strip numbers stay small at her text size | The strip caps at xxxLarge to fit one row | Linda |

**Present but not found:**
- **Uncheck All** is on a list's swipe right (Jordan swiped left and held the title).
- **Review Last Week** is at the bottom of the drop-down (Linda: "I couldn't find a way back to it").
- **The other four app icons** are off to the right at Accessibility L (Linda).
- **Hide Until, after its question,** is in the date's Repeat menu (Marcus).

## Switching friction in onboarding and setup
- **The first minute:** everyone read "a weekly to-do board, not a calendar". Linda saw index cards, Rosa and Marcus "a weekly paper planner", Theo "a checklist I'd have to bend into a shift calendar". Nobody was confused about adding cards: Edit ▸ + ▸ Create New Category, with "Added … · add another", went smoothly for all six.
- **The tour at Accessibility L:** each page's text ran under the dots, and "Turn On Calendar Events" sat under "Let's Go!", so Linda never saw it.
- **Carry Over / One-Time / Repeating** is still the foreign idea. It matters more now: Skip, staying late and running out all hang on it, and nothing on screen says a dated repeat is a Carry Over deadline. Four testers went looking for Skip and found the trash.
- **Help answered when asked:**
  - "skip" found the right line for Rosa, Theo, Marcus and Dana, but its answer, "on a Repeating task", was "not for you" (Dana).
  - Settings ▸ Reminders' "?" answered which reminder wins (Linda, Theo, Jordan, Dana).
  - Nothing in Help mentions text size (Linda).

## What they'd miss
| Capability | Dealbreaker for | Also wanted by | Count |
|---|---|---|---|
| One row per repeat after time away: a missed date neither doubled nor vanished | Marcus, Jordan, Dana | Theo, Rosa | **5** |
| Skip one date of any repeat, ahead of time, and take it back | Rosa, Theo | Marcus, Dana, Linda (a visible "skipped" mark) | **5** |
| A month at a glance with every date, names or colors | Theo | Rosa (close), Linda, Marcus (a real Upcoming), Dana (names on days) | **5** |
| A default alert lead, and "the evening before at 9 PM" | — | Theo, Jordan | 2 |
| Twice a month by date (1st and 15th), every N days exactly | — | Dana, Linda | 2 |
| A color per card | — | Rosa, Theo | 2 |
| Sharing (a family calendar, a grocery list) | — | Rosa, Jordan | 2 |
| Bigger, darker text and dots | Linda (close, "on a bad-eyes day") | — | 1 |
| Two times on one daily task (AM and PM pills) | — | Linda | 1 |
| A date tied to another ("the night before the handoff") | — | Rosa | 1 |
| Amounts and a total due | — | Dana | 1 |
| A fresh list each week (Uncheck All, unfound) | — | Jordan | 1 |
| Edits that never silently change a repeat; a parser he can trust | Marcus ("dealbreaker-ish") | — | 1 |
| "Show from" for a far date | — | Marcus | 1 |
| Siri; priorities; Recently Deleted; a bank link | — | Jordan; Marcus; Theo; Dana | 1 each |

## Recommendations for 1.3
Ordered by testers affected × how well it fits Tasquel's role.

**A. Small changes that remove distrust** (each touches one rule or one piece of text)
1. **Bugs 1–13, bug 1 first.** Every tester saw "Duplicate" on things that weren't, and it made three of them think the app had doubled their tasks. (all six)
2. **"Fri, Dec 25" instead of "Next Fri"** for a date in a later week. (Linda, Rosa, Jordan, Marcus)
3. **"On Thu, Jan 14" instead of "Until"** over a date that isn't a deadline; "due" instead of "expires" in VoiceOver; "Date Reminders" for "Expiration Reminders". This is Dec 7's A3, now three more testers. (Linda, Rosa, Theo, Jordan, Dana)
4. **Last Week: "Still to come" for carried tasks whose date hasn't come**, separate from "Unfinished". (Linda, Jordan, Dana)
5. **A skipped task leaves a faint line**, "Skipped this week · Bring back", in place of vanishing. (Linda, Rosa)
6. **Words on the swipe buttons where they fit:** Skip, Delete, Move, Uncheck All. This is Dec 7's A6. (Linda, Jordan)

**B. Decisions and features that deepen the role**
1. **Decision: what a repeat does with dates you miss.** (Theo, Rosa, Jordan, Marcus, Dana; dealbreaker for three)
   - (a) **One row, late until done** (Reminders, Todoist): a missed date stays as the repeat's only row, "late since Dec 18", and ticking it brings the next date. Nothing piles up and nothing vanishes. But a missed shift or lesson nags until ticked.
   - (b) **One row, the next date takes over:** when a repeat's next date comes, a missed one gives way and goes to Last Week's Left Behind as "missed Dec 22". Bills stay late until paid, as now. Dates that came and went while away are listed in Last Week: "Missed while away: Send invoices Jan 11; Shift Dec 23, 26, 29".
   - (c) **Keep both rows;** fix only the Duplicate mark (bug 1) and add "Missed while away" to Last Week.
   - **Recommendation: (b).** It's one rule for events and to-dos alike. It's what Theo, Rosa and Jordan asked for ("replaced by the next one"), it keeps Dana's bills owed, and it gives Dana her invoice back in the week it fell in. A rule keyed on a time of day alone wouldn't cover Jordan's recycling night or payday.
2. **Decision: Skip any one date of a repeat.** (Rosa, Theo, Marcus, Dana)
   - (a) Skip on the swipe of any task whose date repeats, and on a later week's preview row ("Skip Dec 23 · next Dec 26").
   - (b) Keep Skip for Repeating tasks, and have Help say how to move a date instead.
   - **Recommendation: (a).** It's what they all looked for, and Dana's workaround (moving the date) shows the rule already holds.
3. **A default alert lead** in Settings ▸ Reminders ("Alert: 1 hour before" for timed tasks), with the lead shown on the row. Also "the day before at [time]". (Jordan, Theo; Dec 7: Marcus, Jordan, Zoe)
4. **The Weeks calendar as a glance:** every week's rings in their cards' colors, and a tap on a day listing what's on it. (Rosa, Theo, Linda, Dana, Marcus)
5. **More repeats:** twice a month by date ("1st and 15th"); "every 30 days" kept as 30 days when typed so. (Dana, Linda)
6. **Two times on one daily task**, one tick each. (Linda)
7. **Readability:** a bolder-text choice in Appearance, or at least Help pointing to iOS's Bold Text and Larger Text; darker day-dot letters. (Linda)
8. **"Show from" for a one-off far date:** Hide Until's question for any date more than a month away. (Marcus, Dana)

**C. Big infrastructure: decide on strategy, not on this study.**
- sharing (Rosa's family calendar, Jordan's grocery list; planned for the paid version);
- a color per card (Rosa, Theo);
- amounts and totals (Dana);
- dates tied to another task (Rosa);
- Siri (Jordan);
- priorities (Marcus);
- a bank link (Dana).

Each was wanted by one or two testers, and each pulls Tasquel toward a calendar, a general to-do app or a budgeting app.

## Limits of this study
- **The testers are AI personas following goal lists, not people.** Their knowledge of Cozi, Todoist, Reminders, Google Calendar and Rocket Money comes from training and may be out of date; several said so.
- **The simulator ran Smart Add's rules-only stand-in.** The leftover words in names (bug 2) and the misreads (bugs 3 and 8) come from the rules. The model on a device reads only the name, so the weekday leftover likely shows there too; the rest wasn't checked on a device.
- **Notifications were never scheduled** with throwaway data. Reminders were judged from what the task, Settings and Help say.
- **The clock:**
  - The app's clock ran from Wed Dec 16, 2026 to Mon Feb 8, 2027 (Theo), with each tester's return days as above. The real date was Sat Dec 12.
  - The Seasonal look followed the real date (Fall), and weeks in 2027 showed their year in titles ("Week of Jan 11, 2027"); both are artifacts of the setup.
  - The holiday marks followed the app's clock.
  - Testers never went back to an earlier day.
- **One device size** (iPhone 17 Pro, iOS 27.2). Linda used Accessibility L text, Theo dark mode, the rest defaults.
- **Context:** the testers' copies held no project notes, and they started outside the project folder. The user's memory index (one-line notes on past studies and features) may still have reached them; none quoted it.
