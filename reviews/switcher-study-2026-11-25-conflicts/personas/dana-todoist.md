# Switcher study report: Dana (Todoist, 6 years), Tasquel 1.2 build

All evidence files below are in `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-25-conflicts/Dana/shots/`. Each has a `.png` and a `.txt` tree, plus an `s-` copy shrunk to 800 px. The run took about 100 minutes and 30 test runs. The Mac's load average sat at 150–300 from about 9:55 onward, so later runs were slow. No app code was changed and no forbidden files were read. I never tapped a link button.

## 1. First impressions (first minute)
- **What I saw:** the tour opened on "Welcome to Tasquel / Your weekly task planner that keeps you on track", which says that for each task you choose whether it "stays behind, … carries over if it's unfinished, or … comes back every week". I tapped **Skip** at once (00-first-launch).
- **The board:** "Week of Nov 30", a day strip (30, 1, **2nd**, 3–6) and five starter cards (Errands, Work, Fitness, Study, Appointments) reading "No tasks yet · Tap to add". The bottom bar has a gear, ‹ calendar ›, and Edit (00b-after-skip).
- **Dana's read:** "This isn't a task database. It's a weekly whiteboard. There's no Inbox, no Today, no Upcoming, and no search box. Projects look like these cards. I'll judge it on whether Quick Add works."
- **Foreign:** everything belongs to a *week*, not to a date.

## 2. Per goal

**Goal 1: work and home places.** Done easily (2 runs).
- Work already existed. Edit ▸ "Add Category" opened a sheet with "Create New Category" and "Saved Categories".
- I typed "Home" into "Category name". A "Just this week" switch was there. "Add Category" added Home with a folder icon.
- Evidence: 01c-after-add-tap, 01g-typed-home, 01j-board-with-home.

**Goal 2: Quick Add lines.** Done with trouble. Typed into the card's "Add Task" field, one line each, about 3 s apart.

| Line | What it became |
|---|---|
| "Board deck due next Fri" | Name "Board deck", shown as "Dec 11 · in 9 days". Note: "Added Board deck · carry over · until Fri, Dec 11 [Undo]". Carry Over, sits in *this* week's card (02b-work-line-1). |
| "Budget review every other Tuesday" | "Budget review", "Dec 8 · in 6 days · every 2 weeks". Carry Over plus every 2 weeks (02b-work-line-2). |
| "Read grant guidelines https://…/2027" | Name "Read grant guidelines". The URL became a purple link button "Open link, example.org". No date, Carry Over (02b-work-line-3). |
| "Retreat playlists" + 2 Spotify links | Became a **List**: "Retreat playlists" with two items named "Page 37i9dQZF1DX0XUsuxWHRQd" and "Page 37i9dQZF1DWZeKCadgRdKQ", each with a music-note link button. Those page names are the stand-in's made-up names, not a bug (02b-work-line-4). |
| "Pay rent on the 1st every month" | **Not applied.** The name stayed the full sentence, with no date and no repeat. A chip "Fri, Jan 1, every month? [Set Date]" appeared, then vanished when I typed the next line (02c-home-line-1, 02c-home-line-2). |
| "Renew car insurance in 3 weeks" | "Renew car insurance", "Dec 23 · in 3 weeks", carry over until Wed, Dec 23 (02d-home-card). |

- **On the closed card:** names with small red dots, plus a calendar or link icon. Dates don't show (02d-home-card).
- **Fixing the rent:**
  - Holding the name did nothing (02h-rent-longpress).
  - The row's options pill opened TYPE (Checkbox, Goal, List), AFTER THIS WEEK (One-Time, Carry Over, Repeating) and DAY (Any, M–S, calendar) (02g-rent-options).
  - Picking **Repeating** applied at once: "Comes back every week, unchecked" (02i).
  - The calendar opened a picker titled "Until", "Pick the task's last day", Repeat: Never / Every 2 Weeks / Every Month / Every Year (02j, 02m).
  - I chose Jan 1 and Every Month, giving "Fri, Jan 1, then every month". The row shows "Jan 1 · in 4 weeks · monthly" (02n, 02p-rent-row).
  - The long name stayed. Fixing it took 5 runs.
- Dana: "Todoist does this as I type. Here, one of six lines silently lost its date unless I'd stopped to tap a chip."

**Goal 3: Today / Upcoming.** Done with trouble.
- **Try 1:** the logo button labelled "This Week" did nothing visible (03b-this-week).
- **Try 2:** the ⌄ at the end of the day strip opened a panel with tabs Dates / Goals / One-Time / Carry Over.
  - **Dates:** "Nothing due this week", although the cards were full of dated tasks (03d-strip-chevron).
  - **Carry Over:** "5 carrying over", listing each task with its card and "until …" date, and the hint "Checking one off here checks it off in its card. Tap a task to see it there." (03e-panel-Carry Over).
  - Checking "Retreat playlists" there checked the list and both of its items (03f, 03h).
- **Insurance:** found in Carry Over ("Home · until Wed, Dec 23"). Tapping it opened the Home card (03g-show-insurance).
- **Rent:** in **no** panel tab. I found it only by opening Home.
- Dana: "There's no Upcoming. 'Due this week' means only things whose date falls in this week."

**Goal 4: 12 quick tasks, then a fast clean-up.** Done with trouble.
- All 12 added in about 13.5 s, none lost (04b-12-added).
- **Delete:** a swipe left showed a red trash "Delete" (not an instant delete). Three deletes, each with a toast "Deleted "Mail package" [Undo]" (04c, 04d-deleted-1…3).
- **Swipe right, unintended:** a swipe right on "Book haircut" (Todoist's complete gesture) **went to the previous week** (Thanksgiving week, "No Categories / Nothing was planned this week") (04e-swipe-right-haircut).
- **Moving to the top:**
  - Hold-and-drag on a row scrolled the board instead (04h).
  - Main Edit only rearranges cards: "Hold and drag a card to move it" (04k).
  - The card's pencil showed each row with calendar, **pin**, trash and a ≡ handle (04m-edit-errands).
  - "Pin … to the top" puts each newly pinned task *above* earlier pins, so Call plumber landed above Refill prescription (04n, 04o). I fixed it with the ≡ handle (04p).
- Final order: Refill prescription, Call plumber, then the rest, with pin icons (04q).

**Goal 5: duplicates.** Done easily.
- Typing "Board deck" again gave an orange "Duplicate" tag and the note "'Board deck' is already in this card [Undo]" (05b).
- "Budget review Thursday" became "Budget review · Thu" with the note "Added Budget review · one-time". It was not flagged as a duplicate (05c, 05d).
- I tidied with a swipe-left delete of the lower copy (05f).

**Goal 6: weeks start on Sunday.** Done easily.
- Settings ▸ "Week Starts On" ▸ Sunday (06a, 06c).
- The board became "Week of Nov 29" with strip 29…5 (06d).
- The Dates tab now said "1 due this week … Budget review · Work · tomorrow" (06g).
- Next week, "Week of Dec 6", held Board deck and Budget review. The rent still sat in every week (06i-next-week-sun). Pickers switched to S-first.
- Everything stayed on the right day.

**Goal 7: Thursday (Dec 3).**
- **Board deck to Monday:** done easily. Its date picker offered "Until Fri, Dec 11, then it's left behind", Remove date, and Repeat. I picked Dec 7, giving "Dec 7 · in 4 days" (07c, 07e).
- **Skip this budget review only:** not found.
  - Try 1: date picker, no skip (07f).
  - Try 2: options pill, no skip (07g).
  - Try 3: holding the row, nothing (07j).
  - Workaround: I set Dec 22, giving "Tue, Dec 22, then every 2 weeks" (07k, 07l).
- **Rename and relink:** done easily.
  - Tapping the name opened inline fields "Task name" and "Link", plus an ⓧ "Remove link" (07h).
  - Holding the link button gave Copy Link / Edit Link / Remove Link (07i).
  - After editing, the row reads "Read final grant guidelines" and the link field holds www.example.org/grants/2027-final (07m, 07n, 07o).

**Goal 8: Monday (Dec 7).**
- **What Dana expected:** "Overdue items stay in Today in red with their dates, checked ones are gone, and nothing disappears."
- **First open:** a **Last Week** sheet: "Last Week · Week of Nov 29", "1 done · 13 carried over", tabs Done / Goals / Carried Over / Left Behind (08a-monday-launch).
  - Each carried task has **Go** and **Drop**, with the footer "Unfinished last week, so they're in this week too." (09b-carried-bottom).
  - Done held Retreat playlists (08d-tab-Done).
  - The board deck carried, and Dates showed "Board deck · Work · today" (08c-panel-monday).
  - Left Behind said "**Nothing left behind**" (08d-tab-LeftBehind). See collision C1.
- **Drop:** asks "Drop "Buy coffee filters" from this week? It's taken out of this week and stops carrying over. Last week keeps it." Confirming took Errands to 0 of 8 (09a, 09i, 09m).
- The sheet does not come back on the next launch (08b log). I found it again under the panel's "Last Week" button.
- Status: done, with one wrong result.

**Goal 9: check off something from last week.** Not possible. **Help opened once** here.
- Try 1: tapping the circle in last week's card did nothing and gave no message (09g).
- Try 2: holding it did nothing (09j).
- Try 3: last week's panel says "Past week, view only." (09k).
- **Help** ("How to Use Tasquel", Q&A) explains carry over and Last Week's "Bring", but says nothing about fixing a past week (10h-help). It didn't answer.
- The only option is checking it this week.

**Goal 10: jump to the rent and insurance weeks.** Done easily.
- **"Go to Week" calendar:** circles mark dated days (Dec 3, 7, 22, 23, and Jan 1 below). You pick a week row, then "Go" (10a-jan1-picker).
  - My first attempt tapped day buttons, which was my test code's mistake, not the app's.
- **Week of Dec 27:** Home has "Pay rent… · Fri · monthly"; insurance is gone after its date (10j, 10k).
- **Week of Dec 20:** insurance is there, and Budget review shows "Tue · every 2 weeks" (10m, 10n).
- **Back:** the green house "Back to This Week" took one tap, about 1.2 s (10o-back).

**End of day one:** a tidy weekly board (10o-back, 06d). It's nice to look at. But Dana noticed the rent still showed its whole Quick Add sentence as its name, and that she couldn't fix last week.

## 3. Collisions (most important first)

**C1. Last Week loses an unfinished One-Time task.** Sure it's the app.
- Last Week ▸ Left Behind says "Nothing left behind" (08d-tab-LeftBehind).
- Last week's Work card still has the unchecked One-Time "Budget review · Thu" (09e-last-week-work), and last week's Dates panel lists it as "Budget review · Work · Thursday" (09k).
- Help says One-Time tasks left behind show in Last Week with Bring (10h-help).
- So it vanished from this week with no Bring offered. My guess: a same-named "Budget review" (the repeating one) was carried into this week, so the name matched.

**C2. Typing the next line threw away the rent's "Set Date" offer.** Sure, at a human pace (3 s per line).
- The chip "Fri, Jan 1, every month? Set Date" appeared, then was gone after the next line (02c-home-line-1, 02c-home-line-2).
- The task kept no date and showed no hint. Every other line was applied automatically.

**C3. A swipe meant for a task changed the week.** Sure it's the app; the swipe was a full-width drag across the row.
- A swipe right on a task row went to the previous week (04e).
- Swipe left on the same rows shows Delete, so the same gesture does two unrelated things depending on direction.

**C4. "Repeating" contradicts a monthly date.** Sure.
- The Repeating hint is "Comes back every week, unchecked" while the row says "monthly" (02i, 02p).
- The rent appears in every week's Home card (Dec 6, 20, 27) but in no panel tab.
- Before a repeat was chosen, the picker said "Until Fri, Jan 1, then it's left behind" on a Repeating task (02l).
- Smart Add gave "every other Tuesday" as Carry Over plus "every 2 weeks" instead: two models of repeating.

**C5. "Nothing due this week" beside full cards.** Sure.
- The Dates tab said "Nothing due this week" while four dated tasks sat in this week's cards (03d).

**C6. Past week looks editable but isn't.** Sure.
- Circles look live, and tapping gives no feedback. "Past week, view only." appears only in the panel (09g, 09k).

**C7. Editing a task now rewrites last week.** Medium.
- Moving the budget review to Dec 22 on Thursday made last week's card show "Dec 22 · in 2 weeks" (09e).

**C8. Duplicate tag moves.** Medium.
- Right after adding, only the new copy said "Duplicate" (05b). After a relaunch, both did (05e), so I couldn't tell which was the original.

**C9. Pinning order is surprising.** Sure; it's a design choice.
- Each new pin goes above earlier pins, so pinning in priority order puts the wrong one first (04n, 04o).

**C10. Hold-and-drag on a row scrolls the board.** Medium; XCUITest drag speed could be a factor.
- It didn't reorder (04h). Reordering lives only behind the card's pencil.

## 4. Translation table

| Todoist | Tasquel |
|---|---|
| Projects | Categories (cards), with Saved Categories |
| Inbox | Missing; any card serves |
| Quick Add natural language | Smart Add in "Add Task": relative dates and "every other" work; "on the 1st every month" is only offered as a chip |
| Today | Missing; the day strip highlights today; the panel's Dates tab covers this week only |
| Upcoming | Partly: "Go to Week" calendar with circles on dated days, plus ‹ › to browse weeks; no list |
| Due date | "Last day" (Until); shown in open cards, only an icon on closed cards |
| Recurring | Repeat: Every 2 Weeks / Month / Year, or the Repeating type (weekly) |
| Skip an occurrence | Missing (workaround: change the date) |
| Swipe right = complete | Changes week |
| Swipe left = schedule | Delete button |
| Reorder by drag | Card pencil mode ≡ handle; "Pin to the top" |
| Priority p1–p4 | Missing (pin is closest) |
| Links in tasks | Link button; edit via the name; hold for Copy/Edit/Remove; several links become a List |
| Overdue | Carry Over / "ran out" / Last Week sheet |
| Completed history | Last Week ▸ Done; view-only past weeks |
| Labels / filters / search | Not seen |
| Week start | Settings ▸ Week Starts On |

## 5. What Dana would miss from Todoist
1. Quick Add that applies everything it understands, including monthly repeats (*dealbreaker*).
2. A Today list and an Upcoming list (*dealbreaker*).
3. Being able to fix history: check off a past day or week (*annoying*).
4. Skipping one occurrence of a repeating task (*annoying*).
5. Swipe right to complete (*annoying*).
6. Seeing a task's date on the list without opening it (*annoying*).
7. Priorities, labels, filters and search (*nice to have* for this week's test, more over time).

## 6. What Tasquel gives that Todoist doesn't
1. The Last Week roll-up with Go/Drop: a real weekly review ritual. Valued highly, once it's reliable (C1).
2. A whole-week board with progress per card, calm and readable.
3. Duplicate warnings on add.
4. Several pasted links turned into a List of named items.
5. The Go to Week calendar marking dated days.
6. Carry Over as a built-in default, so nothing dated is dropped before its date.

Honestly, items 3–6 are small for her.

## 7. Ideas for the next update
- **Apply confident Smart Add guesses** automatically with Undo, or keep the "Set Date" chip on the task row until dismissed (C2, item 1).
- **Fix Left Behind** so One-Time tasks show even when a same-named task carries over (C1).
- **Let past-week circles respond:** "Mark done in week of Nov 29", or at least a toast "Past weeks are view only — check it off this week" (goal 9, C6).
- **Add "Skip this one"** to a repeating task's date picker (goal 7).
- **Add an "Upcoming" tab** in the week panel listing dated tasks over the next 4 weeks, and rename Dates to "Due this week" with a count of later ones (C5, goal 3).
- **Don't change weeks on a horizontal swipe that starts on a task row,** or make swipe right complete it (C3).
- **Show "· Fri Dec 11" on closed-card summary lines** (goal 2).
- **Make Repeating follow its repeat:** show "Comes back every month" and keep a monthly task out of weeks it isn't due (C4).
- **Pin newest below earlier pins,** or offer a numbered order (C9).

## 8. Other things that looked broken or wrong
- **Clipped options pill:** the pill on "Budget review" slides past the card's right edge when the date line is long ("Dec 22 · in 3 weeks · every 2 weeks") (02b-work-line-2, 07l). Sure.
- **Wrong accessibility label:** the Home card's folder icon is read as "Move" in the week panel ('Move' id='folder', 03e .txt). Sure.
- **"This Week" logo button:** gives no feedback when already on this week (03b). Minor.
- **Last Week sheet:** appears only once, and nothing on the board says where it went (08b log). Medium.

## 9. Verdict
Dana would not switch, and she wouldn't still be using it after a week.
- Quick Add lost the rent's date silently.
- There is no Today or Upcoming.
- She can't fix last week.
- One unfinished task disappeared from the roll-up.

On her test ("throw everything at it and trust it to keep things straight"), it failed on trust. She liked the board and the Monday roll-up enough to consider it for weekly home routines beside Todoist. What sends her back is losing a task she typed.

## 10. Test file
`/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-25-conflicts/Dana/project/TasquelUITests/SwitcherTests.swift`
