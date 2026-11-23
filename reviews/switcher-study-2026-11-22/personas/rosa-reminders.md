# Switcher study: Rosa (Apple Reminders → Tasquel), day one = Wed Dec 2, 2026

All evidence (`.png` plus `.txt` hierarchy) is in `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-22/Rosa/shots/`. The file names below refer to that folder. The Mac's load average was 330–530 the whole time, so every run needed about 3 minutes to build. The session took about 105 minutes, not 60. No app code was changed. I did not read any source, tests or docs.

## 1. First impressions (first minute)
- **The tour** (01a-tour-p1…p5) was 5 pages: "Welcome to Tasquel / Your weekly task planner that keeps you on track", "Three Kinds of Task" (checkbox, goal, list, plus the sparkles), "You Decide What Happens Next" (One-Time / Carry Over / Repeating), "Organized by Category" and "Your Calendar, Alongside". I skimmed it and tapped "Let's Go!" without turning on calendar events.
- **What I thought it was:** a checklist that starts over every week, made of tiles. The tiles are like my Reminders lists. The header said "Week of Nov 30", with day bubbles "30 1 2nd 3 4 5 6" (02b-main-screen).
- **Familiar:** lists became "cards", and the round check circles are the same.
- **Foreign:**
  - Nothing on the main screen has a time or an alert. There is no "Today" or "Scheduled".
  - Five cards came pre-made that I didn't ask for (Errands, Work, Fitness, Study, Appointments).
  - "Edit" sits at the bottom, not the top.
  - The idea that a task "stays behind" when the week ends.
- **What I hoped:** "goal like 50 push-ups" made me think it could keep my trip-fund total, which Reminders can't.

## 2. Per goal

**Goal 1: a place for money and one for reading. Done easily.**
- Steps: Edit (the tour said "Tap Edit at the bottom to add or delete categories") ▸ "+" (Add Category) ▸ "Create New Category" ▸ typed "Savings" ▸ "Icon: Folder" ▸ "Add Category". Then the same for "Book Club" with the "Reading" icon.
- The confirmation "Added Savings · add another, or tap Done" was clear (07d).
- Misled: the icon menu has no money, wallet or bank icon (Folder, Star, Heart, Home, Shopping, Work, Exercise, Reading, Art, Music, Food, Travel, Gift, Tools, Nature, Pets, Appointments, Ideas, Sparkles). I used "Choose Emoji…" and picked 💰. It shows as "?" in this simulator (06b, 07a, 09a).
- My new cards went to the bottom, under the 5 starter cards (12e, 35d).
- Evidence: 03a-edit-mode, 04a-add-category-sheet, 05a-create-new-form, 06b-icon-picker, 07d-after-add-savings, 08a-added-bookclub.

**Goal 2: adding the five tasks in my own words. Done with trouble.**
I opened each card ▸ "Add Task" ▸ typed ▸ the sparkles ("Smart Add"), because the tour said to. Here is exactly what it made (simulator rules stand-in, not Apple Intelligence):

| I typed | Tasquel made | Evidence |
|---|---|---|
| "Save $150 a week for the trip" | Plain checkbox, same name, One-Time. "Added Save $150 a week for the trip · one-time". **$150 and "a week" ignored.** | 11a |
| "Trip fund $3,000 by June" | Plain checkbox, One-Time. **No goal, no date.** | 12a |
| "No-spend days: 3 this week" | A goal named **"No-spend days: week"**, target 3, **unit "this"** ("0/3 this"). Toast: "one-time goal of 3 this". | 12b, 12c |
| "Pay the electric bill Friday" | "Pay the electric bill" with a "Fri" day chip, One-Time. **Correct.** | 12c |
| "Read 50 pages a week for book club" | A goal named **"Read a week for book club"**, 0/50 pages, step +8, **One-Time, not weekly**. | 14c |

Fixing it myself took about 10 more runs:
- **Making goals:** I tapped the icons at the end of each task. The popover has TYPE (Checkbox, Goal, List), AFTER THIS WEEK (One-Time, Carry Over, Repeating) and DAY (15b, 16c). The hints are good: "Comes back every week, from zero" and "Moves to next week if unfinished".
  - Savings became Goal + Repeating.
  - The trip fund became Goal + Carry Over.
- **Units:** the inline editor showed "Quantity ⌃⌄ / Target / Set". The unit menu has only Quantity, Time and Custom, with no money unit, so I picked Custom and typed "dollars" (17a, 18a, 19a).
  - Result: "0/150 dollars" with a **+22** step, and "0/3,000 dollars" with **+429** (19b, 21a). Those steps make no sense for money.
- **Renaming:** tapping a task's name lets you edit it (22c). I renamed the garbled ones to "No-spend days" (unit "days") and "Read for book club", and set both to Repeating (23a, 23b, 23c).
- **Did not fix:** "by June" has no date. I didn't try, because Help says only "by Dec 12" style dates work.

**Goal 3: Wednesday, $40 aside and 18 pages read. Needed Help.**
- Try 1: tapped the number "0/150". Nothing happened (24b).
- Try 2: held "+22". It just added 22, so I tapped "−" to take it back (24c).
- Try 3: **opened Help** (Settings ▸ Help ▸ "How to Use Tasquel"). The Q&A tab said nothing about amounts (26a). The Types tab said: "Tap + under the bar to count one step … To change the target or the step, tap the sliders beside the bar." (27-help-Types)
- **Did Help answer it? Partly.** It showed me how to change the step. It also confirmed that I can't just type 40.
- What I did: sliders ▸ Step "40" ▸ "Save Goal" ▸ "+40" gave 40/150. For reading: Step "18" ▸ "+18" gave 18/50 (28a, 28b, 28c, 28d).
- The trip fund doesn't move by itself, so I did the same there: Step 40 ▸ +40 gave 40/3,000 (29a, 29b).
- The editor's helper text changes wording: "4 steps reach the Target" in one case, "Target ÷ Step = 75 steps" in another.

**Goal 4: 70 pages a week, logged 10 at a time. Done easily.**
- Sliders ▸ Target 70, Step 10 ▸ Save Goal. Result: "18/70 pages", "+10", still "Goal, Repeating", name unchanged (29d-read-70-by-10-editor, 29d-read-70-by-10-saved). Nothing else changed.

**Goal 5: a Friday 9 AM alert for the transfer. Not possible in Tasquel.**
- The DAY row lets me pick "F", but that is a day, not an alert.
- The calendar icon opens "Until … Pick the task's last day" (29f, 29g). On a weekly task, a last day would end the repeat.
- Settings ▸ Reminders: "Expiration Reminders — A notification at 9 AM the day before a task's date, its last day" (30a). It was already on.
- Help Q&A: "A reminder comes at 9 AM the day before, and the day after, it's gone."
- There is no time picker and no weekly alert. I'd keep Reminders for this.

**Goal 6: deleting the trip fund by accident, then getting it back. Done with trouble, then easy.**
- Try 1 (Reminders habit): swiped left on the task. **The whole screen jumped to "Week of Dec 7"** and a house button "Back to This Week" appeared (30b). That scared me.
- Try 2: held the task. Nothing happened (31a).
- Try 3: sliders ▸ "Delete Task" (I'd seen it in goal 2). A toast appeared: "Deleted 'Trip fund $3,000 by June' — Undo". I tapped Undo and it came back at **40/3,000 dollars, Carry Over** (31b, 31c, 31d).

**Goal 7: Thursday and Friday. Done with trouble. Keeping both goals right is double entry.**
- Thursday (Dec 3), every amount entered twice:
  - Savings: sliders ▸ Step 25 ▸ +25 gave 65/150.
  - Trip fund: the same gave 65/3,000.
  - No-spend: +1 gave 1/3 days.
  - Reading: +10 twice gave 38/70 pages (32c, 32d, 32e, 32f).
- Friday (Dec 4):
  - Checked the bill (32h).
  - Step 85 ▸ +85 on savings gave **150/150**, and it checked itself off ("2 of 4 complete").
  - Step 85 ▸ +85 on the trip fund gave **150/3,000** (33a, 33b, 33c).
- I found no way to make one entry count toward both goals. I typed every amount twice, and each time I had to change the step first.

**Goal 8: Sunday (Dec 6). Done, but I had to open each card.**
- Closed cards show only "Completed: 2/4" and coloured dots, not amounts (34a).
- Opening them: weekly savings "Done, 150 of 150 dollars"; no-spend 1 of 3 (missed); pages 38 of 70 (missed); trip fund 150 of 3,000 (34b, 34c).

**Goal 9: next Monday (Dec 7). Done easily, exactly as I expected.**
- What I expected before looking: savings back to 0 (it told me "from zero"), trip fund keeps $150 (Carry Over), pages and no-spend back to 0, the bill gone. I had also seen a preview of next week by accident in goal 6.
- What I saw: 0/150, 150/3,000, 0/3 days, 0/70 pages, bill gone (34d, 34e, 34f).
- "‹" shows last week kept as it was (150/150, 38/70, 1/3, bill checked) (34g).
- There's no "here's how last week went" summary.

**Goal 10: speed.**
- Monday, adding $25 to savings while the step was still 85: open app 1 + card 1 + sliders 1 + step box 1 + 2 backspaces + "2" "5" + Save Goal 1 + "+25" 1 = **10 taps**.
- Doing the trip fund too comes to **about 18 taps** (35a, 35b, 35c).
- If the step already matched the amount, it's 3 taps (4 for both).
- My note: open Notes, tap the note, fix the total = about 8–9 taps, plus doing the sum in my head.

**End of the first day** (35d, 35e): with every card open, my two real cards are below the fold under five empty starter cards. I'd delete the starters.

## 3. Translation table
| Apple Reminders | Tasquel |
|---|---|
| Lists (Bills, Family) | Category cards (Edit ▸ + ▸ Create New Category) |
| A reminder | Checkbox task |
| Due date "Friday" | DAY chip (M–S) inside the week |
| Due date far ahead (June) | "Until" last day. Smart Add only understands "by Dec 12"-style dates |
| Time of day (9 AM) | missing |
| Alert at my chosen time | missing. Only a global 9 AM alert the day before a task's last day |
| Repeat every Friday | Repeating (every week) |
| Repeat monthly (bills) | missing (Help: "Not yet") |
| Siri "remind me to…" | not found. Only in-app Smart Add |
| Running total (in my Notes) | Goal with a target and Custom unit, but only fixed + steps |
| Subtasks | Sub-tasks via + |
| Swipe to delete | missing. The swipe changes the week. Deleting is in the sliders editor ("Delete Task") |
| Recently Deleted | "Deleted … Undo" toast |
| Completed items | Past weeks via ‹ (view only) |
| Today / Scheduled | missing. The week view with day bubbles is the closest |
| Shared Family list / iCloud sync | missing (Help: "doesn't share or sync") |

## 4. What I'd miss from Apple Reminders (ranked)
1. **An alert at a time I choose, every Friday at 9 AM.** *Dealbreaker* for the transfer.
2. **Siri, "remind me to…".** *Annoying.*
3. **Monthly repeat for bills.** *Annoying.*
4. **Swipe left to delete.** Here it moved me to next week. *Annoying.*
5. **A shared Family list and sync to my other devices.** *Annoying.*
6. **Dates months away ("by June").** *Nice to have.*
7. **Today and Scheduled lists.** *Nice to have.*

## 5. What Tasquel gives me that Reminders doesn't (ranked)
1. **Running totals on goals** ("150/3,000 dollars") that carry over, while the weekly $150 resets itself. This could replace my note.
2. **Automatic weekly reset.** Repeating goals come back at zero and the paid bill drops off, so there's no clutter.
3. **Past weeks kept as a record** (‹), so I can see I only read 38 of 70.
4. **Clear wording on what happens next** ("Comes back every week, from zero", "Moves to next week if unfinished").
5. **The Undo toast** after deleting.
6. **Smart Add**, but only a little: it got "Friday" right and misread every dollar amount.

## 6. Ideas for the next update
- **Let me type an amount**, for example by tapping the number or holding + to get "Add amount…". Ties to goal 3, goal 7 and the 10 taps in goal 10.
- **A money unit** that shows "$65 of $150", plus a money icon in the icon list. Ties to goals 1 and 2.
- **Step chips that make sense for money**, like +5/+10/+20, instead of +22 or +429. Ties to goal 2.
- **"Also count toward…"**: link the weekly goal to the trip fund so one entry updates both. Ties to goal 7.
- **Smart Add should understand money:**
  - "$150 a week" → a repeating 150-dollar goal;
  - "$3,000 by June" → a carry-over goal with a date;
  - "a week" → Repeating;
  - never turn leftover words into a unit ("this") or drop words from the name.
  - Ties to goal 2.
- **A time-of-day reminder on a repeating task** (Friday 9:00). Ties to item 4.1 and goal 5.
- **A swipe on a task row shouldn't change the week.** Show Delete, or at least nothing. Ties to goal 6 and item 4.4.
- **Show goal numbers on closed cards** ("Trip fund 150/3,000"). Ties to goal 8.
- **A Monday recap of last week.** Ties to goal 9.
- **Monthly repeat** for bills. Ties to item 4.3.

## 7. Things that looked broken or wrong
- **The goal editor's Unit field runs off the right edge of the screen** when the unit is Custom. Its frame is x 356.7, width 73.7 on a 402-pt screen, so "this" shows as "thi" (21a-nospend-editor, 28c-read-step18-editor.txt). *High confidence it's the app.*
- **Smart Add garbles titles and units:**
  - "No-spend days: week" with unit "this" (12b);
  - "Read a week for book club" (14c);
  - dollar amounts ignored (11a, 12a).
  - *High confidence about what's on screen.* This was the simulator's rules stand-in, so it may differ with Apple Intelligence.
- **Swiping left on a task row changes the week** (30b). It may be by design. A person's swipe would likely do the same, though XCUITest's swipe is fast. *Medium confidence it's a problem.*
- **The 💰 emoji icon shows as "?"** (07a, 09a). *Low confidence it's the app:* the simulator's emoji keyboard also showed "?" for every emoji.
- **Not app bugs (my test code):**
  - The Add Category sheet stayed open because my tap hit the wrong "Done" (08c).
  - One run went over the 5-minute limit on the busy Mac (test32, Friday part), so I re-ran it as test33.

## 8. Verdict
- **Would I switch?** Not fully. I'd use Tasquel for the trip-fund total and book-club pages, because the totals and the weekly reset are exactly what Reminders lacks. I'd keep Reminders for the Friday 9 AM transfer alert, my bills and Siri.
- **After a week?** Maybe, but it's shaky. Changing the step for every odd amount, and entering each amount twice (week and trip), would wear me down. Without a way to type "$25", I'd probably drift back to my note within a couple of weeks.
- **What would send me back:** no time-based alerts, and no typed amounts.

## 9. Test file
`/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-22/Rosa/project/TasquelUITests/SwitcherTests.swift` (tests test00 to test35).
