## Marcus (Todoist, 5 years): switcher study report, Tasquel 1.3

Evidence folder: /private/tmp/claude-501/s/563786447371/scratchpad/switcher-study-2026-12-12/Marcus/shots (each `<name>.png` has a matching `<name>.txt` with the accessibility tree; files starting with `s` are shrunk copies). 25 test runs in about 45 minutes. No app code was changed.

### 1. First impressions (first minute)
- **The tour:** "Welcome to Tasquel. Your weekly task planner that keeps you on track… For each task, you choose what happens when the week ends: it stays behind, it carries over if it's unfinished, or it comes back every week." I skipped it at once.
- **The board:** five starter cards (Errands, Work, Fitness, Study, Appointments) in a 2-column grid, with "Week of Dec 14" over a strip of days (14–20). The bottom bar has gear, ‹ calendar ›, and Edit. (00-first-launch, 01a-main)
- **My read:** "This is a weekly paper planner, not a task database. Cards are like Todoist projects, but everything lives inside a week. No Inbox, no Today/Upcoming tabs, no priority flags."
- **Familiar:** projects ≈ cards, and typing a line.
- **Foreign:** that the week is the unit, and "what happens when the week ends" as a per-task choice. Todoist has nothing like that.

### 2. Per goal

**Goal 1, set up Work / Personal / Side Project: done easily.**
- Edit shows "Hold and drag a card to move it", red ⊖ on each card, a pin, and "+" (01b-edit).
- "+" opens an "Add Category" sheet: "Create New Category", then a name field and an "Add Category" button. The ✓ also saves (02a-personal-typed).
- Deleting asks: "Delete Errands? This removes the category and its tasks from this week and later weeks… its tasks won't return." [Delete Category]. Then a toast: "Deleted "Errands" Undo" (02c-delete-errands, 02c2-after-delete). I deleted all four starters I don't use (03b-three-cards).
- One snag: in Edit mode the "Done Editing" button's frame covers the "Add Category" "+" frame (both start at x≈246 in the tree). A tap aimed at "+" could land on Done.

**Goal 2, quick-add Todoist-style: done with trouble.**
- Open card ▸ "Add Task" ▸ type ▸ Return. A sparkle shows Smart Add. Focus stays in the field for the next line.

| Typed | Became | Next date shown |
|---|---|---|
| 1:1 with Priya every other Tuesday 2pm | "1:1 with Priya", 2:00 PM with bell, every 2 weeks, Carry Over | "Next Tue" = Tue Dec 22 ✓ (04a-work-0-added) |
| Team retro every 2nd and 4th Thursday | **"Team retro Thursday"** (the word "Thursday" stayed in the title), "every month on the second and fourth Thursday" | Thu Dec 24 ✓ (04a-work-1-added) |
| Expense report every 2 weeks Friday | **Wrong.** A note said "Added to the week of Dec 28. A one-time task goes into the week of its date." [OK] [Show]. "Friday" was dropped and it landed on **Wed Dec 30**. Yet it still repeats every 2 weeks: options "Checkbox, One-Time, every 2 weeks"; Later "Wed, Dec 30 · every 2 weeks". | Wed Dec 30 ✗ (04a-work-2-added, 07a-later, 08e-dec28-work) |
| Water plants every 4 days | every 4 days, Carry Over | **Sun Dec 20** (today+4). Todoist starts "every 4 days" today (05b-personal-0-added) |
| Review OKRs every 3 months starting Jan 5 | Tue Jan 5, every 3 months, plus an alert "Hide "Review OKRs" Until… Tue, Jan 5, then every 3 months. [1 Week Before] [1 Month Before] [Don't Hide]" | Jan 5 ✓ (04a-work-3-added) |
| Call mom Sunday | "Call mom", day Sun (clock icon), One-Time | Sunday ✓ (05b-personal-1-added) |

- Later, retyped as "Expense report every other Friday", it came out right: "Fri, Dec 18, every 2 weeks" (19b-readd-0-added).
- My relaunch cleared the OKR hide alert before I answered it. I never found that choice again (see 7 and 11).
- "Next Tue" / "Next Thu" are ambiguous. On Wednesday Dec 16 "Next Thu" meant Dec 24, not tomorrow. Todoist would say "Thu Dec 24".

**Goal 3, an Upcoming view: done with trouble.**
- Try 1: the calendar button gives a "Go to Week" sheet. Dated days are circled and each week row's accessibility value lists dates and cards ("Tasks' dates: December 22, Work; December 24, Work and Personal") (06b-go-to-week).
- Try 2: the ⌄ beside the day strip opens a panel with tabs "Dates | Goals | Once | Carry | Later". **Later** = "5 coming up, soonest first", one row per series with date, "in 6 days" and the repeat. This is the closest thing to Upcoming (07a-later). It's well hidden behind a small chevron.
- I checked the dates against the calendar values printed in the run log (through April):
  - 1:1, retro and OKRs: all correct.
  - Expense report: Wednesdays (Dec 30, Jan 13, Jan 27…) instead of Fridays.
  - Water plants: only one date per week (Jan 1, 9, 17, 29 missing). Yet the Dec 28 week's card showed **two** "Water plants" rows ("Mon" and "Next Tue") (08f-dec28-personal).
  - The Later list said plants are next on "Tue, Jan 5, in 3 weeks", while next week's card showed them on Thursday Dec 24.
- Fixing the expense report took 3 tries:
  1. In task options (Type / After This Week / Day / Time / Move / Done) I tapped **F**. The "2 Weeks" chip turned into "Weekly", the summary said "This week only", and **the repeat was gone**. Nothing warned me (09a-expense-options, 09b-expense-friday, 09c dump: "Checkbox, One-Time").
  2. "Change day" opens a day popover. Its chip reads "Weekly" even while the repeat is Off (11a).
  3. That chip's menu has "Every Week / Every 2 Weeks / ✓ Off". Picking Every 2 Weeks gave "Fri, Jan 1, then every 2 weeks" (11c-repeat-menu, 12a-2weeks).

**Goal 4 (Thu Dec 17), cancel the Dec 24 retro, tick off, reorder: needed Help, then done.**
- Skip tries:
  1. Swipe left on the row this week: only a trash button (13c-retro-swiped).
  2. Same in next week's view (14b).
  3. "Change date" in next week opened nothing that I could see (14c).
- **Help visit #1** (Settings ▸ "How to Use Tasquel" ▸ Search Help ▸ "skip"): "Swipe a task or list item left for its trash button (a swipe alone never deletes); on a Repeating task, Skip beside the trash takes it out of this week only…" (17b-help-skip).
  - **Partly answered.** The retro's options say "Carry Over", not "Repeating", even though they read "then every 2nd & 4th Thursday". So Skip doesn't apply, and I had to work it out myself.
- What worked: Change date ▸ Next month ▸ Thu Jan 14. The picker summary read "Thu, Jan 14, then every month on the second and fourth Thursday". Afterwards the calendar had no Dec 24 retro, and Jan 14, Jan 28, Feb 11 and Feb 25 were still there (18b-jan14-picked, run-log values).
- Ticked off Water plants and Call mom: struck through, Personal 2/2 (13e-ticked-Call-mom).
- Reorder: the card's pencil ("Edit Work") shows a calendar icon, pin, trash and ≡ handle per row (14d-edit-work). Dragging the ≡ put the 1:1 on top (15b-reordered). Easy.

**Goal 5, delete the expense report and get it back: done, with a caveat.**
- First try: the toast "Deleted "Expense report" Undo" had faded before my slow test tapped it (18d-expense-deleted, 18e-expense-undone). That's my test's speed, not the app.
- Once the toast is gone there's no way back: Search Tasks says "Nothing matches "Expense"" (19a-search-expense), and I saw no Recently Deleted.
- Second try at a human pace: swipe ▸ trash ▸ "Undo delete" brought it back (19d-deleted, 19e-undone).

**Goal 6 (Mon Dec 21), weekly review: done easily, and the best moment.**
- A "Last Week" sheet opened by itself: "Week of Dec 14 · 2 done · 4 carried over", tabs "Done / Goals / Carried / Left", "Unfinished last week, so they're in this week too", and Go / Drop per task (20a-monday-open). Todoist has no built-in review, so I liked this.
- Work order: the 1:1 was no longer first. On Thursday I had added the new expense report and it went on top, and a second "Expense report" copy (see 11) was now in the list too (20i).

**Goal 7, week starts Sunday: done easily.**
- Settings ▸ Week ▸ "Week Starts On [Sunday | Monday]" (20g-sunday-picked).
- No message. The title became "Week of Dec 20" and the strip "20, 21st … 26".
- Repeats, the cancelled retro (Jan 14) and today's tasks didn't move; the calendar weeks were relabelled (20h-after-sunday, 20i-sun-work).

**Goal 8, Q1 doc into the week I'm back: done with trouble.**
- Typed "Q1 planning doc due Jan 8" in Work. Result: "Added Q1 planning doc · carry over · until Fri, Jan 8". It stays in **this** week and every week until then, so it's in my face before the holiday (21b-q1-0-added).
- The date picker has "Until · Date | Week". Week ▸ "Week of January 3" read "Due Sat, Jan 9 (week of Jan 3), stays until it's done" (22a-q1-week-tab). It still shows now ("until week of Jan 3 ends"). It also shows in the Jan 3 week as "This week" (22e-jan3-work).
- I wanted Todoist's "show it from that day". Not found.

**Goal 9 (Mon Jan 4), back from two weeks away: done, but cluttered.**
- What I expected: one 1:1 (Tue Jan 5), one plants task, the retro on Jan 14, the expense report late plus the next one, the Q1 doc, and the OKRs on Jan 5.
- What the app showed: Last Week, "Since the Week of Dec 20 · 0 done · 7 carried over", with the same Go / Drop list (23a-back-open).
- Work had 8 rows (23d-back-work):

| Task | Rows |
|---|---|
| Q1 doc | 1, "This week" ✓ |
| **Expense report** | **3**: Dec 18 late, Jan 1 late, "Next Fri" (Jan 15) |
| **1:1 with Priya** | **2**: Dec 22 late, Tue Jan 5 |
| Review OKRs | 1, Tue Jan 5 ✓ |
| Team retro | 1, "Next Thu" = Jan 14 ✓ |

- Personal had **2** Water plants rows (Dec 24 late, Jan 5).
- Every extra row carries an orange "Duplicate" tag.
- Nothing was missing, but three series were doubled or tripled. Todoist keeps one overdue task per series.
- Swiping away the late copies kept the 1:1 series. My test then deleted the expense *series* by mistake (see 7), and I re-added it in test25.

**Goal 10, speed: done easily.**
- From the board, 3 taps: open card, "Add Task", Return. Plus typing (log: "taps to add with a day: 3").
- With the card already open it's 2, and each further line is 1 (Return), because focus stays.
- Todoist Quick Add is about 2 (＋, type, send). About the same; Tasquel's line-after-line is faster.

**Last look (25d-last-look-board):** Work 0/6 (Expense report ×2, Q1 doc, 1:1, OKRs, retro), Personal 0/2 (plants ×2). It still reads as a to-do pile I owe, not a clean week.

### 3. Translation table
| Todoist | Tasquel |
|---|---|
| Quick Add with natural language | Add Task line + Smart Add. Good with "every other", "2nd and 4th", "every N months starting"; failed on "every 2 weeks Friday" |
| Projects | Cards (Edit ▸ + ▸ Create New Category) |
| Sections, labels, filters | missing (not seen) |
| Priorities p1–p4 | missing. Closest: pin to top or drag order in the card's edit mode |
| Today | day strip + panel "Dates" ("2 due this week, soonest first") |
| Upcoming | panel "Later" tab (next date per series) + Go to Week calendar circles; browse weeks with › |
| Reschedule one occurrence | Change date; the repeat is kept |
| Skip one occurrence | "Skip" only on the "Repeating" type, not on date repeats |
| Overdue | orange "late" + a separate "Duplicate" row for each missed date |
| Reminders | bell on timed tasks; "Reminder" in the date picker (no notifications in this setup) |
| Start week on Sunday | Settings ▸ Week Starts On |
| Weekly review (my manual habit) | the "Last Week" sheet, better than Todoist |
| Karma | missing ("Stats & Charts" is listed under Feature Ideas) |
| Undo | toast "Undo"; after it fades, nothing |
| Search | Search Tasks; doesn't find deleted items |
| Sub-tasks | "+" on a row |

### 4. What I'd miss from Todoist (ranked)
1. **One overdue task per repeating series.** Here every missed date becomes its own "Duplicate" row. *Dealbreaker* after any time away.
2. **A trustworthy parser plus clear edits.** "every 2 weeks Friday" lost Friday and was called one-time. Picking a weekday silently removed the repeat. *Dealbreaker-ish:* that's the thing I judge it by.
3. **Upcoming as a real view.** "Later" shows only one next date per series and sits behind a tiny chevron. *Annoying.*
4. **Skipping or completing one date of a dated repeat.** *Annoying.*
5. **Priorities.** *Annoying.*
6. **"Show from" dates.** "due Jan 8" sits in my list for weeks; the OKR hide choice is offered only once. *Annoying.*
7. **Karma, labels, filters.** *Nice to have.*

### 5. What Tasquel gives me that Todoist doesn't (ranked)
1. **The automatic "Last Week" review**, with Carried / Left and Go / Drop. This is real value for my Monday ritual.
2. **The week board:** one screen, all projects, counts per card.
3. **Line-after-line typing** with a sparkle confirmation and Undo on each Smart Add.
4. **Countdowns** on dated work ("Jan 5 · in 3 weeks"), and "already in this card" when I add a duplicate.

That's modest. Todoist does most of the rest better for me.

### 6. Ideas for the next update
- **Merge missed occurrences** of a repeating task into one row, "late since Dec 18 (2 missed)". This fixes item 4.1 and goal 9's tripled expense report.
- **Offer Skip on any dated repeat**, labelled "Skip Dec 24 · next Jan 14". This fixes 4.4 and goal 4.
- **When tapping a weekday would remove a repeat, say so** ("Remove every 2 weeks?") or keep the interval and move it to that weekday. Fixes 4.2 / goal 3 try 1.
- **Parse "every N weeks <weekday>"** as an interval plus a weekday. Fixes goal 2.
- **"Show from" for far dates:** let "due Jan 8" or "starting Jan 5" choose "hide until the week before", and keep that choice in the date picker afterwards. Fixes 4.6 and goals 2 and 8.
- **Make Later a first-class Upcoming:** a bottom-bar entry listing several occurrences per series. Fixes 4.3 / goal 3.
- **Keep the meaning of a word out of the title** ("Team retro Thursday"), and write absolute dates for anything beyond this week instead of "Next Thu".

### 7. Looked broken or wrong
- **Smart Add said "A one-time task goes into the week of its date" while the task repeats every 2 weeks; Friday was dropped.** High confidence it's the app. (04a-work-2-added, 08e)
- **Weekday tap in options silently cleared "every 2 weeks".** High confidence (09b; 09c dump).
- **The Later list disagrees with the cards and calendar for Water plants** (Jan 5 vs Dec 24/28). Medium-high confidence. (07a-later, 08c, 20f-panel-Later)
- **Dec 28 week preview shows Water plants twice** ("Mon" + "Next Tue") while the calendar shows one date. Medium confidence. (08f)
- **Popovers clipped:**
  - task options in a future week cut off Move / Done (09a);
  - after "Every 2 Weeks" the day popover turned into an "Until" popover with no calendar grid (12b-after-done).
  - Medium confidence (visual only).
- **The repeat chip reads "Weekly" while its value is Off** (11a; tree: Repeat, value Off). High confidence.
- **Edit mode: "Done Editing" frame overlaps the "+" frame** (01b-edit tree). Medium confidence.
- **The open Work card runs under the floating bar on Jan 4.** "Close Work" was off-screen, so my next card tap failed (23e). Medium confidence.
- **Not the app (my test code):**
  - 09f: my long-press landed on the popover's "List" button and turned Review OKRs into a List; fixed in test10.
  - test18: Undo wasn't tapped in time (my slow button dump).
  - test24: my match "January 1" also matched "January 15" and deleted the expense series; re-added in test25.
  - 19a: search text typed twice.

### 8. Verdict
I wouldn't switch, and I'd probably still be using it after a week only as a side board for Monday reviews. The test was "can I type my recurring work stuff and trust it to land on the right days?":
- Five of six lines landed right first time, and the 1:1, retro and OKR repeats held for months. That's better than I remember.
- The expense report needed three tries, and one try quietly removed its repeat.
- Coming back from two weeks off showed three expense reports and two 1:1s.
- What would send me back: the duplicates after time away, and edits that silently change a repeat.

### 9. Test file
/private/tmp/claude-501/s/563786447371/scratchpad/switcher-study-2026-12-12/Marcus/project/TasquelUITests/SwitcherTests.swift (test00–test25)

### 10. Over the weeks
- **Thu Dec 17.** Expected nothing to change. Found: the strip moved to "17th", countdowns ticked down ("expires in 7 days"), the retro still showed "Next Thu" (13a, 13b).
- **Mon Dec 21.**
  - Expected: the late expense report and plants due Thursday.
  - Found:
    - the Last Week sheet;
    - Water plants (ticked Thursday) now due Thu Dec 24, so the schedule kept its dates;
    - the Dec 18 expense report as a non-repeating late copy plus a separate Jan 1 copy, both tagged "Duplicate";
    - the Work order otherwise kept.
  - Evidence: 20a, 20d, 20i.
- **Mon Jan 4.** Expected the list above under goal 9. Found everything present and correct on dates, but tripled or doubled (23a, 23d, 23f-panel-dates, 23g-panel-later).

### 11. Collisions
1. **Day vs repeat.** I tapped F to put the expense report on Fridays. Expected: every 2 weeks on Fridays. Got: the repeat dropped to "This week only" with no warning (09a → 09b, 09c). High confidence.
2. **Smart Add note vs task.** The note said "one-time", but the task repeats "every 2 weeks", and its options say "One-Time, every 2 weeks" (04a-work-2-added, 08e). High confidence.
3. **Type vs repeat.** The retro is "Carry Over" yet repeats by date. Help says Skip is only for "Repeating", so the two repeat ideas block a skip (05e-retro-options, 17b-help-skip). High confidence.
4. **Later vs calendar vs cards.** Three screens give three different stories for Water plants:
   - the Later list: next on Jan 5;
   - the calendar: Dec 24 and 28, and only one date per week;
   - the Dec 28 week's card: two rows.
   - Evidence: 07a, 08c, 08f, run-log values. Medium-high confidence.
5. **Time away vs repeats.** Each missed date became its own row (3 expense reports, 2 1:1s, 2 plants). The Last Week sheet said "7 carried over" while the cards showed 10 rows (23a, 23d). High confidence (it's the app's design, and it read as doubling to me).
6. **Adding vs my order.** The new expense report went above the 1:1 I had just dragged to the top (19e). Low severity.
7. **Hide prompt vs relaunch.** The OKR "Hide until" choice exists only as a one-time alert. After my relaunch it was gone, and neither the options nor the date picker offers it (04a-work-3-added, 09e, 10b). Medium confidence: my relaunch caused it, but a real user tapping away would hit the same thing.
8. **Week start change.** It moved nothing and said nothing (20h). No harm.
