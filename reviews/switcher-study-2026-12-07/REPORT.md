# Switcher study: 6 people try Tasquel 1.3 over their first weeks

**Date:** Monday, 2026-12-07 · **Build:** `release-1.3` at f52ac0e, plus the uncommitted work (cancel links, the phrasing fixes, Help's graphics, the App Icon picker and the 1.3 logic test's fixes) · **Aims:** how people coming from other apps get on with 1.3's new parts, where those parts collide with each other and with older rules over several weeks, and what to change before 1.3 ships.

**What was in focus:**
- Move to…, Uncheck All;
- time alerts, with Snooze and Mark Done;
- Search in the week's drop-down;
- cancel links;
- Add Task at the top, new tasks first;
- lists folding when their card closes;
- the checked-items order;
- the App Icon picker.

## How it was run
- **The panel:** six AI testers, each with a persona, an old app and ten goals drawn from it. Every goal set at least two features against each other.
  - Five are re-runs: Priya, Linda and Zoe from Dec 1; Marcus and Jordan from Nov 26 and Dec 1.
  - One is new: Dana, who comes from Rocket Money, for the cancel links.
- **The setup:**
  - Each tester had their own iPhone 17 Pro simulator (iOS 27.2) and their own throwaway data, which carried over from run to run.
  - The stand-ins were `-smartAddRules` (Smart Add without the model), `-fakeCalendar`, `-fakeLinkNames` and `-demoRollUp`.
  - Linda ran at Accessibility L text.
- **The clock:** day one was Wednesday, Dec 9, 2026 (midweek). Testers then came back on later days with the same data (table below), each through one long gap.
- **What a simulator can't show:**
  - **Notifications.** Throwaway data never schedules any, and notifications can't arrive on a simulator. Snooze and Mark Done were judged only from what the screen and Help say: a floor.
  - **Other things throwaway data turns off:** the ratings ask, the wiggle of cards with today's tasks, and the holiday characters.
- **How they learned the app:** from screenshots and the accessibility tree, with no source, docs or tests.
  - One catch: the testers ran as agents inside the project, so the harness put the project's CLAUDE.md into their context. Linda said so in her report.
  - The briefs (and, for Zoe, the prompt) told them to learn only from the screen, and their reports read that way.
  - Still, some "found it" results may have come easier than for a real person. The same was true of the earlier studies.
- **Load:**
  - Testers ran two at a time, with another session's simulator booted for part of the run.
  - The Mac's load average was 95–820, and sessions took 55–90 minutes.
- **Checking:**
  - Every bug claim was checked against the code or the screenshots, in `verification-notes.md`.
  - Claims there are cited by ID: DA = Dana, MA = Marcus, JO = Jordan, LI = Linda, PR = Priya, ZO = Zoe.

| Tester | Persona | Coming from | Tour / Help | Came back on |
|---|---|---|---|---|
| Dana *(new)* | 36, freelance bookkeeper; trials and subscriptions to cancel | Rocket Money (2 years) | skims; Help after a try or two when money's involved | Fri Dec 11, Tue Dec 15, Thu Dec 31 after two weeks away |
| Marcus *(re-run)* | 29, product manager | Todoist (5 years) | skips; Help after 3 tries | Thu Dec 10, Mon Dec 14 (his weekly review), Wed Dec 16 |
| Jordan *(re-run)* | 41, parent of two; Ava turns 8 on Christmas Eve | Apple Reminders | skims; Help after a try or two | Sat Dec 12 (the grocery run), Mon Dec 14, Thu Dec 24 |
| Linda *(re-run)* | 68, retired; looks after her husband Frank's pills and appointments; large text | a paper wall calendar and sticky notes | watches every page; Help freely | Thu Dec 10 (and Fri Dec 11), Mon Dec 14, Mon Jan 11 after four weeks away |
| Priya *(re-run)* | 41, home bakery: orders, restock, a Saturday market stall | Google Keep (6 years) | skims; Help after 3 tries | Thu Dec 10, Sat Dec 12, Mon Dec 21 after skipping a week |
| Zoe *(re-run)* | 21, biology senior and weekend barista; themed home screen | Notion | skims; Help after 3 tries | Sun Dec 13, Mon Dec 14 (finals week), Fri Jan 1 after the holidays |

**Where things are:**
- full reports in `personas/`;
- tests in `tests/`;
- key screenshots, each with its accessibility tree, in `evidence/`.

## The headline
**What sent people back on Dec 1 (no time, no search, no Move) is built, and every tester used it. Nobody switches yet, though. Four of the six name one rule as what would send them back: a task with a deadline "runs out" and leaves its card unfinished.**

Second to that, every one of the six met **Set Date taking a task, and the screen, to another week**. Five of them then added or changed something there without meaning to.

| Tester | Keeps Tasquel for | Keeps the old app for | What would send them back |
|---|---|---|---|
| Dana | money to-dos, with cancel pages from her own words ("Cancel Paramount+ trial by Dec 15 just worked") | finding subscriptions, amounts | "a missed trial I paid for because the task 'ran out'" |
| Marcus | the Monday review, if deadlines carried over | work, Quick Add, priorities | "the day my p1 went to 'Left Behind' is the day I'd return to Todoist" |
| Jordan | the weekly grocery list ("genuinely better for my routine") | appointments, until he sees an alert arrive; the list shared with his partner | "losing all future piano lessons by deleting one week. I only caught it because I looked." |
| Linda | not yet; the time alerts are the one reason to try | the wall calendar and the pill box | "on Friday morning the app said Frank's pills were already done", and "the refill quietly dropped off his card" |
| Priya | the restock and market lists (she'd switch for those) | customer orders | "an order going missing from the week I put it in, or not finding a customer in two seconds" |
| Zoe | shifts and the Sunday Reset; adding is faster than Notion | notes, a status for assignments | "assignments silently 'running out', and Stats final vanishing from this week when I set its date" |

## What Tasquel gives them that their apps don't
Ranked by how many testers named it, and how high.
1. **Typing a line and getting a task with its day, date, time and alert.** Six testers.
   - Zoe ranked it first: "One sentence made a repeating list of 8."
   - Dana's cancel page came from her own words.
   - Marcus: "the 1:1 line was parsed perfectly".
   - Jordan's one line made a grocery list of 10.
2. **The Last Week review**, with Bring, Go and Drop, and "Since the Week of Dec 14" after a break. Six testers.
   - It came first for Marcus and Priya. Priya: "It caught orders I never ticked. Very valuable."
   - Zoe valued the catch-up; Linda found it useful but confusing ("ran out" read as missed).
3. **Repeating lists that come back on their own.** Five testers (Jordan, Priya, Linda, Zoe, Marcus).
   - Priya's Saturday market list came back "without me opening the app".
   - Jordan: "Uncheck All plus a Repeating list means next week's groceries are ready."
4. **The checked-items order.** Jordan ranked it first: "Ticked items drop instantly to the bottom, and unticked ones go back to their place." Priya liked it, missing only Keep's "5 checked items" fold.
5. **Move to… keeps the date, time and alert.** Jordan, Marcus and Zoe said so; Priya used it too.
6. **Search that finds list items**, and says the week ("Weekly restock · has butter"). Priya, Zoe, Linda.
7. **Time alerts with Mark Done and Snooze**, going by Help's word. Linda ranked them first ("the one big thing paper can't do"); Dana and Zoe listed them too.
8. **Late bills** that stay until paid, with next month's already lined up. Marcus and Dana.
9. **An app icon to pick.** Zoe: "Way better than last time, but nothing actually matches sage." Linda liked it too, as a small thing.

**What this means for 1.3:**
- The study confirms Tasquel's role: the week's routines and lists, filled by typing, and reviewed on Monday.
- 1.3's new parts mostly work as built.
- What holds people back now is rules that make things go: a deadline running out, Set Date moving a task and the screen, a weekly tick on a daily routine.

## Over the weeks
| Tester | Came back on | What they found | Surprised by |
|---|---|---|---|
| Dana | Fri Dec 11 | as left; Peacock "Today" | LinkedIn gone from Home: Set Date had moved it to next week |
| | Tue Dec 15 | Last Week opened; Paramount "Today" | **its 7 PM time was gone, and Crunchyroll's and Audible's links too** (they'd been set on this week's tasks; next week's copies had become her own, DA2) |
| | Thu Dec 31, after two weeks | bills "late", next dates in Later | **both cancel deadlines "ran out"**, in Last Week only |
| Marcus | Thu Dec 10 | standup "Today 9:45 AM 🔔"; roadmap "expires tomorrow" | "expires" for a deadline |
| | Mon Dec 14 | review opened by itself; moves held; nothing doubled | **his pinned p1 roadmap ran out** despite the pin; Bring brings it back without its date |
| | Wed Dec 16 | Amex "late", switched to Carry Over | "Tue · late" and "Dec 15 · late" both on next week's copy |
| Jordan | Sat Dec 12 | Dentist late (orange); groceries untouched | — |
| | Mon Dec 14 | Last Week: "0 done · 1 left behind"; piano and trash with their bells; groceries all unticked, in order | the missed Sunday trash wasn't mentioned anywhere |
| | Thu Dec 24 | the cake "ran out Wed" | **deleting one week's piano had taken every later week's** |
| Linda | Thu Dec 10 | the morning things ticked, "Completed: 2/3" | — |
| | Fri Dec 11 | **Frank's pills and blood pressure still ticked from Thursday**, so no Friday alerts would come | the whole study's sharpest collision for a caregiver |
| | Mon Dec 14 | Last Week; pills fresh; "Weigh Frank · Today 7:30 AM" | — |
| | Mon Jan 11, after four weeks | the routine, once each, nothing doubled | **the refill "by January 8" had left Frank's card**; the December appointment and bake sale "ran out", as if missed |
| Priya | Thu Dec 10 | Lee "Today" in green | — |
| | Sat Dec 12 | today's orders with green clocks; Henderson "Fri · late" | the restock list folded ("0 of 12 ›") when she went to shop |
| | Mon Dec 21, after a week away | "1 done · 1 carried over · 4 left behind"; the market list for each Saturday; the restock list reset | **two "Orders" sections** in Last Week; Okafor "ran out" in a week she never opened |
| Zoe | Sun Dec 13 | next week's Sunday Reset mirrored her ticks | the drop-down already called Orgo "ran out" |
| | Mon Dec 14 | carried tasks and the moved Stats final in place | **Last Week said "Nothing checked off"**: her Uncheck All on Sunday had wiped the week's record (ZO4) |
| | Fri Jan 1 | a clean board; the Retro look and Light icon kept; pixel confetti | the Bio report and Stats final "ran out", in Last Week only |

**What the app did well over time:**
- Nothing doubled or went missing from a routine, in any tester's run, through a week skipped, four weeks away, a week-start Monday, and moves between cards (Linda, Priya, Zoe, Marcus).
- A later week planned ahead kept up with every delete, move and undo (Marcus).
- Repeating lists and day tasks were ready on their day (Linda's "Weigh Frank · Today", Priya's market list).

## Collisions
Each one is two features meeting on screen, with the testers who hit it. The bugs among them are also in the bug table.
1. **Set Date × the screen following × the next thing done.**
   - An offered date that isn't a deadline, after this week, makes the task One-Time and takes it, and the screen, to its date's week. A day gone by does the same.
   - The "Moved to next week" pop-up goes after 6 seconds, and the next add or Set Date lands in that week.
   - All six met it; five acted there without meaning to (Dana, Marcus, Jordan, Linda, Priya).
2. **An offer on a carried copy × Set Date as an edit × copies following.**
   - Next week's carried copies show the same "Until …? Set Date" offer.
   - Setting it there makes the copy the user's own, and an own copy never follows its source again. So the time and the links added on this week's task never reached it.
   - Dana's Paramount lost its 7 PM alert on the evening it mattered. Marcus hit the same (DA2, MA12).
3. **A deadline × running out.**
   - A pinned p1 (Marcus), a cancel-by date (Dana), a refill "by January 8" (Linda) and three assignments (Zoe) all ran out and left their cards unfinished, while unpaid bills stayed "late".
4. **Search × another week.**
   - A result in another week goes to that week but opens no card (bug 1).
   - Marcus didn't notice he was now in the week of Dec 21, and his next task went to Christmas Day.
5. **Uncheck All × "checks kept" × Last Week.**
   - Zoe ran Uncheck All on Sunday to give next week a fresh list. It wiped this week's record too, and next week's copy followed (ZO4).
   - For Jordan, next week's copy got its unticked items back at the end, out of store order (bug 8).
6. **New tasks first × other orders.**
   - The soonest-due tasks, typed first, sank under "+2 more" on Dana's closed card.
   - Linda's evening pills sat above her morning ones.
   - Priya's new orders went above her pinned one until the keyboard went down.
7. **Folding on close × a list in use.** Jordan, Priya and Zoe each closed a card and found the list they were shopping or working from folded, next week's copy too.
8. **The Time Alerts switch × the bells on rows.** With the switch off, every row still shows its bell and the options still say "At the time" (Jordan).
9. **A daily routine × a weekly checkbox.** Ticked on Thursday, Linda's pills stayed ticked on Friday; a task that's done gets no more alerts.
   - The daily form Smart Add made (a Day goal of 1 a day) has dots, steps and an editor. She changed it to a checkbox, which drops the daily part.
10. **A time with no day × alerts every day.** "Maya birthday cake Sat 10am pickup" kept 10 AM but not Saturday, so it would alert every day until done (bug 6).
11. **Delete × Repeating.** Deleting this week's piano lesson ended it in every later week, without a word (Jordan).
12. **The day-before reminder × a time alert.** A meeting with its own alert also gets a 9 AM "expires tomorrow" (Marcus).

**No collision:** a moved task kept its date, time and alert, and never doubled or went back to its old card when the next week rolled over (Marcus, Jordan, Zoe).

## Since the last study
**Dec 1's three dealbreakers are built and used.**
- **A time and an alert:**
  - Linda, Jordan, Marcus, Zoe and Priya all set one without help.
  - Snooze and Mark Done were found only in Help ▸ Dates, Help's last tab, by Linda, Jordan and Priya; Zoe and Marcus never opened Help.
  - Two now want more from it: a lead shown on the row (Marcus, Jordan, Zoe) and "the day before" per task (Dana, Linda, Priya).
- **Move to…:** worked for everyone who tried it. Three found it through the swipe right, whose buttons have no words. The only complaint: its message shows a trash can.
- **Search:**
  - It found every customer, item and assignment asked for, list items included.
  - Two things hold it back. Its tap into another week opens no card (5 testers), and it's hidden in the day strip's drop-down: Priya found it by luck, Zoe "would never have guessed", and Marcus pulled the cards down first.
- **Uncheck All**, Dec 1's rec B4:
  - Jordan loves it.
  - Priya found it on her third try.
  - Zoe found it, but it erased the week she was in.
- **The app icon**, Zoe's Dec 1 ask: answered, short of sage.

**Still there:**
- **Deadlines that run out.**
  - Dec 1: Zoe and Marcus. Nov 26: four others.
  - Now four testers, each naming it what would send them back, Linda and Dana among them.
  - Still your call since Nov 26.
- **The screen going to another week.**
  - Dec 1's rec A3, at four testers then; not built.
  - Now all six met it, and its cost is higher: Dana lost a time alert through it (collision 2), and Marcus's dentist went to Christmas Day.
- **"Until" for a date that's an occasion:** Jordan on Dec 1; now five testers.
- **Linda and large text:**
  - Dec 1's cut-off date picker is fixed.
  - 1.3's Time page is the new one: "Ti / m / e", "Can…", "7:3…".
- **Re-runs, what changed:**
  - **Priya.** Dec 1: "a customer call where I can't type her name". Now search finds the customer, and her worry has moved to orders leaving the week she put them in.
  - **Linda.** Dec 1: "missing a time again". The time is there now. The miss moved to a pill box that resets daily.

**New:**
- the daily routine (Linda);
- deleting a repeating task ending every later week (Jordan);
- offers on carried copies (Dana);
- the cancel-link gaps (Dana).

## Bugs found and confirmed
| # | Bug | New in 1.3? | Seen by | Where | Fix |
|---|---|---|---|---|---|
| 1 | **A search result in another week opens the week but not the card**; the row isn't lit, the card may be half off the screen. Results in this week work. | new (Later's taps since 1.2) | Dana, Marcus, Jordan, Linda, Priya (**5**) | `ContentView.showTask`, ContentView.swift:2449–2453: a fixed 0.45 s wait, then it gives up unless the week has already changed; the handover comes later on a busy main thread | reveal on the week change's completion, or an `onChange` of the selected week, not a fixed delay |
| 2 | **The Time page's buttons don't fit**: at Accessibility L "✕ Remove Time" breaks a letter a line and Cancel is "Can…"; in Retro at the default size, "[CANCE…" | new | Linda, Zoe | TaskOptionsPicker.swift, the Time page's button row (~:716) | stack them full width at accessibility sizes, and let Retro's words fit |
| 3 | **At Accessibility L the Day row's time chip and Weekly toggle are cut** ("7:3… 🔔", "Wee…", "10:3…") | new | Linda | TaskOptionsPicker.swift, the Day row's title line | a line of their own at accessibility sizes |
| 4 | **The Moved and Unchecked messages show a trash can** ("🗑 Moved “Henderson…” to Orders · Undo"); Priya thought it was deleted | new | Marcus, Priya, Zoe (**3**) | `undoDeleteMessage`, ContentView.swift:1102–1105 | an icon by verb |
| 5 | **Settings ▸ Reminders' footer**: "or the minutes before it its alert says", and no word of Snooze | new | Linda (Jordan wanted Snooze there) | SettingsSheet.swift:516 | rewrite (in `verification-notes.md`, LI9) |
| 6 | **A short day just before a time is missed when words follow**: "Maya birthday cake Sat 10am pickup" gets 10 AM, no day, "Sat" left in the name, so it alerts every day until done | since 1.2; 1.3's alerts make it matter | Priya | `TaskTextHints.weekdayNamed` | a short day name right before a time counts anywhere ("sat 10am", "fri 2pm") |
| 7 | **Return doesn't read several weekdays**: "Gym Mon Wed Fri" stays a checkbox named as typed, while ✨ makes a Mon/Wed/Fri goal | since 1.2 | Marcus | `holdsDayOrDate`, ParsedTask.swift:415 | count `namedWeekdays` there |
| 8 | **Next week's list gets its unticked items back at the end**, out of store order, after Uncheck All or an uncheck (an untouched copy in a saved later week) | since 1.1; 1.3's Uncheck All shows it | Jordan | `following`, ChecklistStore.swift:2659–2669 | lay the copy's items out in the source's order |
| 9 | **Last Week shows a card twice after a break** (two "Orders" sections) | since 1.2 | Priya | `LastWeekSheet.byCard`, LastWeekSheet.swift:264 (by card ID, which changes weekly) | group by card name |
| 10 | **The goal editor's day toggles run past the card**, the last S cut off, at the default size on a 17 Pro | since 1.2 | Marcus | `goalWeekdayToggles` | wrap, or shrink to fit |
| 11 | **The keyboard came back over the options sheet** after the Alert menu, hiding Add Task | new | Linda (once, at Accessibility L) | the add row's focus as the menu closes; not traced | reproduce first |

**Smaller items, confirmed but cosmetic:**
- **12.** A late bill's copy in a later week shows both "Tue · late" and "Dec 15 · late" before that Tuesday comes (Marcus). Show only the date's "late".
- **13.** VoiceOver hears a ran-out task as "Wednesday, late" while the screen says "ran out Wed" (Jordan; TaskRowCard.swift:1498).
- **14.** The drop-down row's checkbox and its open button have the same label, the task's name (Dana).

**Checked and not bugs:**
- **Add Category's + couldn't be tapped by name in five testers' tests.** That's iOS 27's glass frame, which is known, and a tap at its place works.
- **"What's New in 1.2", "Version 1.2 (16)":** the 1.3 version and its What's New aren't done yet.
- **The Move menu at Accessibility L opens with its first card half under its top edge.** That's iOS's own menu, scrolled; Linda's move to Work was her test's drag.
- **Priya's lost order:** her test looked for "Undo", but VoiceOver's name for it is "Undo delete".
- **Segmented controls (Week | Day, the drop-down's groups) don't grow with text:** that's iOS's control, which caps its text.

## By design, but people tripped on it
These follow rules you chose. The question is whether the rule, or how it's presented, should change.

| What happened | Rule | Testers |
|---|---|---|
| **Set Date on an offered date took the task, and the screen, to another week**, and the next thing done landed there. The look-alike "Due …?" offer stays; "Until …?" moves. Help says a Carry Over task "carries over until then" | an offered date that isn't a deadline, after this week, makes the task One-Time in that week (`setOfferedDate`; any later week, though the comment says "weeks off"); a day gone by goes to next week; the screen follows | **6** |
| **A deadline ran out and left its card unfinished**: cancel-by dates, a pinned "by Friday", a refill, three assignments; Bring brings it back without its date | a date is the task's last day; only monthly bills stay "late" | **4 dealbreakers** (Dana, Marcus, Linda, Zoe), and Jordan |
| **"Until Thu, Dec 17?" for an appointment, an exam, a pickup**, then "then it's left behind" and "ran out Dec 17" | a date is a task's last day | **5** (Dana, Jordan, Linda, Priya, Zoe) |
| **Search is inside the day strip's drop-down** | Search was built into the drop-down (your call, 2026-12-03) | Priya (by luck), Zoe, Marcus (**3**) |
| **Snooze and Mark Done are explained only in Help ▸ Dates**, the last tab, half off the screen | Help's Dates tab | Linda, Jordan, Priya (**3**) |
| **The swipe-right buttons (Move, Uncheck All) have no words** | icons only | Jordan, Priya, Zoe (**3**) |
| **Closing a card folded the list being used**, next week's copy too | closing a card folds its lists (your rule, 2026-12-04); one fold per list | Jordan, Priya, Zoe (**3**) |
| **New tasks first** hid the soonest-due under "+2 more" on a closed card, put evening above morning, and shuffled around a pinned task while typing | 1.3: new tasks go first | Dana, Linda, Priya (**3**) |
| **Next week's copies didn't get the time and links set this week** | an offer shows on carried copies; Set Date is an edit; an edited copy never follows | Dana, Marcus |
| **The reminder says "expires tomorrow"** for a cancel task, a meeting, a deadline | "due" only for bills | Dana, Marcus |
| **A typed time's alert is at the time**, and the row shows the time, not when it'll alert | At the time is the default; the row shows the time | Zoe, Marcus, Jordan |
| **A daily pill checkbox stayed ticked all week** | a checkbox is ticked for its week; daily is a Day goal | Linda |
| **Uncheck All on this week's repeating list wiped this week's record** | checks kept; next week follows; Uncheck All changes its own week | Zoe |
| **Deleting this week's repeating task ended it in every later week**; no "skip this week" | later weeks are built from the week before | Jordan |
| **With Time Alerts off, every row still shows its bell** | the row shows the task's alert whatever the switch | Jordan |
| **Cancel links missed** "Audible: stop before Dec 30", "Cancel Crunchyroll" (no offer), "before it renews Dec 20" (not a deadline); a task without a link has no link line in its rename | `CancelLink`: stop before the name; a plan word for the offer; `isDeadline` wants by/due/until just before the date | Dana |
| **"Pay Amex on the 15th every month"** moved to next week as One-Time | "Pay Amex" isn't a bill word | Marcus |
| **A carried list dropped its ticked items next week** | a carried list leaves its checked items behind | Jordan |
| **The Day row takes one day** | several days are a Day goal's planned days | Marcus |
| **Retro cards hide the category icons**, her emoji included | Retro draws no icon on cards (CategoryCard.swift:282) | Zoe |
| **A faded "Added …" note left a gap** after the keyboard went down | the faded note keeps its place until a scroll or the next add | Priya |
| **A card's add row said "Add Repeating Task"** after one repeating list | the mode picked stays for the card | Priya |

## Switching friction in onboarding and setup
- **The tour says nothing about times or reminders**, the one thing Linda's daughter told her 1.3 does. 1.3's What's New isn't written yet; it should lead with time alerts, Move and Search.
- **Making cards was easy for all six.** "Added House · add another, or tap ✓" let them add several in one go.
- **Icons:** Linda found no church icon; Zoe used Choose Emoji… for her classes, then lost them in Retro.
- **Help:** three testers had to reach its last tab, Dates, to learn what an alert does. Its pill row is cut off ("Mo…") and pages sideways.
- **Questions they came with:**
  - "Where's the search bar?" (Priya, Zoe)
  - "Can I tick the pills each day?" (Linda)
  - "How do I skip this week's lesson?" (Jordan)
  - "Can it remind me the evening before?" (Dana, Priya, Linda)
- **At Accessibility L:** the tour's pages each needed scrolling, the Time page's buttons broke, and the drop-down's group names stayed tiny (Linda).

## What they'd miss
| Capability | Dealbreaker for | Also wanted by | Count |
|---|---|---|---|
| Deadlines that stay, late, until done | Dana, Marcus, Linda, Zoe | Jordan | **5** |
| Search in plain sight, whose tap lands on the task | Priya | Marcus, Zoe, Linda | **4** |
| A reminder the day or evening before, per task | — | Dana, Linda, Priya | 3 |
| The alert's lead shown on the row, and a default lead | — | Marcus, Jordan, Zoe | 3 |
| Delete or hide checked items | — | Priya, Jordan | 2 |
| Priorities or flags | — | Marcus, Jordan | 2 |
| Today and Scheduled lists, or today's tasks by time | — | Jordan, Linda | 2 |
| Colours: a custom tint (sage), card colours | — | Zoe, Priya | 2 |
| A daily routine that unticks each morning | Linda | — | 1 |
| Skip one week of a repeating task | Jordan | — | 1 |
| A shared list | Jordan (groceries) | — | 1 |
| Finding subscriptions, with amounts | Dana (to replace Rocket Money) | — | 1 |
| Recently Deleted | — | Priya | 1 (Marcus on Dec 1) |
| A month view | — | Linda | 1 |
| A status (In Progress) | — | Zoe | 1 |
| Global Quick Add with "#card", an Inbox | — | Marcus | 1 |
| Several days on one task | — | Marcus | 1 |
| A widget | — | Zoe | 1 |
| Siri | — | Jordan | 1 |
| Somewhere to log numbers (blood pressure, weight) | — | Linda | 1 |

## Recommendations for 1.3
Ordered by testers affected × how well it fits Tasquel's role.

**A. Small changes that remove distrust** (each touches one rule or one piece of text)
1. **Bugs 1–10, bug 1 first.** Search was the most-wanted feature on Dec 1, and its tap into another week fails for five testers. (all six)
2. **Keep the screen where it is when a task goes to another week:** "Moved to the week of Dec 14 · Show". This is Dec 1's A3 and Nov 26's A3 again, now at six of six. Failing that, have the offer say where the task will go ("Thu, Dec 17 · moves to that week"). (all six)
3. **"On Thu, Dec 17?" instead of "Until …?"** for a date that isn't a deadline. Once it's gone by, "was Dec 17" rather than "ran out" for a task with a time. (Dana, Jordan, Linda, Priya, Zoe)
4. **Offer a date only on the task where it was typed**, not on its copies in later weeks; or have Set Date there set the line. (Dana, Marcus)
5. **Say what an alert lets you do where people set it:** "From the alert: Mark Done, Remind Me in 1 Hour or Tomorrow". Say it on the Time page and in Settings' footer. (Linda, Jordan, Priya)
6. **Words on the swipe-right buttons** (Move, Uncheck All), where the line has room. (Jordan, Priya, Zoe)
7. **A slashed bell, or "Time Alerts are off" on the Time page,** while the switch is off. (Jordan)
8. **Reading gaps, each one rule:**
   - "before it renews <date>" as a deadline;
   - "<service>: stop" as a cancel;
   - "pay Amex / Visa / Chase…" as a bill;
   - "is due" in reminders for any dated task that isn't a whole week's.
   (Dana, Marcus)

**B. Features that deepen the role**
1. **Deadlines that stay until done.** Your call since Nov 26.
   - This study: four dealbreakers, one more who wants it, and three studies running.
   - A smaller first step: a cancel task (one with a cancel page, or cancel words and a date) and a pinned task stay "late" until ticked, as unpaid bills do.
   (Dana, Marcus, Linda, Zoe, Jordan)
2. **A daily routine.** A simple face for a Day goal of 1 a day: seven tick-dots, no steps or editor, an alert each day until that day's tick. Or a "Daily" checkbox. It's the one thing between Linda and switching. (Linda)
3. **Skip This Week on a repeating task**, or a delete that asks "Just this week / This and later weeks". (Jordan)
4. **"The day before" as an alert choice** per task, beside 5 minutes … 1 hour. (Dana, Linda, Priya)
5. **A visible way into Search**, such as a magnifying glass in the header beside Open/Close All, opening the drop-down already searching. (Priya, Zoe, Marcus)
6. **On a repeating list, Uncheck All asks "This Week / Next Week"**, or offers "Fresh each week" beside "checks kept". (Zoe; Dec 1's B4)
7. **Delete Checked** beside Uncheck All. (Priya)
8. **A closed card lists today's and late tasks first.** (Dana)

**C. Big infrastructure: decide on strategy, not on this study.**
- sharing (Jordan's groceries; planned for the paid version);
- finding subscriptions, with amounts and a monthly total (Dana);
- a widget (Zoe);
- Siri (Jordan);
- a month view (Linda);
- a status field (Zoe);
- a global Quick Add with "#card" (Marcus).

Each was wanted by one or two testers, and each pulls Tasquel toward a general to-do app, a calendar or a budgeting app.

## Limits of this study
- **The testers are AI personas following goal lists, not people.** What they know of their old apps comes from training and may be out of date.
- **They saw the project's CLAUDE.md.** The harness put it into each tester's context, since they ran inside the project. They were told to learn only from the screen, and their reports read that way, but some "found it" results may be easier than for a real person.
- **Simulator-only gaps:**
  - Notifications can't arrive, and throwaway data schedules none, so Snooze and Mark Done were judged from the screen and Help: a floor.
  - Smart Add ran on its rules alone (`-smartAddRules`), without the on-device model.
  - Throwaway data also turns off the ratings ask, the wiggle of cards with today's tasks, and the holiday characters.
- **The clock:**
  - Day one was Wednesday, Dec 9, 2026. Testers came back on later days up to Jan 11, 2027, each through one long gap.
  - The Seasonal look follows the real date (Dec 7), not the app's clock; nobody used it.
- **One device:** iPhone 17 Pro on iOS 27.2. Linda ran at Accessibility L, everyone else at the default text size.
- **The build:** `release-1.3` with uncommitted work, still numbered 1.2 (16).
- **Load:** testers ran two at a time on a loaded Mac (load average 95–820). Some timing-dependent results, bug 1 above all, may show less often on a phone.
