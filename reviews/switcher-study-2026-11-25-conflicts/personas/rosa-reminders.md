# Switcher study: Rosa (Apple Reminders), Tasquel 1.2 (conflicts run)

The evidence is in `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-25-conflicts/Rosa/shots/`. Each `<name>.png` has a matching `<name>.txt` holding its accessibility tree. I made 31 runs in about 66 minutes.

## 1. First impressions (first minute)
- **The tour** had 5 pages: "Welcome to Tasquel", "Three Kinds of Task", "You Decide What Happens Next", "Organized by Category" and "Your Calendar, Alongside". I skimmed it. The one thing I kept was that "when the week ends" tasks stay behind, carry over or come back. Evidence: 01-tour-p1…p5.
- **What I thought it was:** "a to-do app where every week is a new page." The cards (Errands, Work, Fitness, Study, Appointments) looked like my Reminders lists, only as tiles (01b-main).
- **Foreign to me:**
  - "Week of Nov 30" and the day pills along the top. Reminders has no weeks, just due dates.
  - "Carry Over / One-Time / Repeating" is a new idea. In Reminders a reminder simply stays until I check it.
- **Familiar:** the round checkboxes, and pinning (later I found "Pin … to the top" in Edit).
- **Help** is in Settings ▸ Help ▸ "How to Use Tasquel" (01c-settings-2).

## 2. Per goal

**Goal 1, places: done easily.**
- Steps: Edit ▸ Add Category (bottom bar) ▸ "Create New Category" ▸ "Category name" ▸ the inline "Add Category" button. The sheet stays open with "Added Bills · add another, or tap ✓", which made adding four in a row easy (04a-bills-added).
- Icons: there's no money or bills icon. The list is Folder, Star, Heart, Home, Shopping, Work, Exercise, Reading, Art, Music, Food, Travel, Gift, Tools, Nature, Pets, Appointments, Ideas and Sparkles (04a-bills-icon-picker). I used Home for Bills. My test failed to scroll the menu to Travel and Gift, so the trip and party cards kept Folder (test code).
- For the party card, the only option is "Just this week". The party matters for three weeks, so I left it off. Nothing says "until Dec 19" (04d-party-typed).

**Goal 2, bills: done with trouble.** Each bill ended up a different kind.
- I typed each bill and tapped the sparkles ("Smart Add"):
  - "Electric bill due the 15th every month" became "Added … · carry over", with a chip "Tue, Dec 15, every month? Set Date" (07b-electric-sparkled). The title kept all my words.
  - "Car payment on the 20th monthly" became "**· one-time**". The word "monthly" made it One-Time while "every month" made it Carry Over (07c-car-sparkled.txt).
  - "Netflix every month on the 3rd" became Carry Over (06d-bills-card).
- Typing the next bill made the previous bill's "Set Date" chip vanish (see Collisions). I had to set the dates by hand:
  - Task options ▸ the calendar icon. With Repeating chosen, the popover is headed "**Until**", says "Pick the task's last day", and after I picked the 15th it said "**Until Tue, Dec 15, then it's left behind**" (09b-electric-day-picked). For a bill that sounds like it stops on the 15th. Only after Repeat ▸ "Every Month" did it read "Tue, Dec 15, then every month" (09b-electric-repeat-chosen).
- What each became and where it shows this week:
  - **Electric:** Checkbox · Repeating · "Dec 15 · in 13 days · monthly". It sits in this week's Bills card (09c-bills-after-electric).
  - **Car:** One-Time + Every Month. The screen jumped to "Week of Dec 14" with "Moved to the week of Dec 14 / A one-time task goes into the week of its date". It is **not** in this week (10b-car-set).
  - **Netflix:** Carry Over · "Thu · monthly", in this week (11e-bills-after-netflix).

**Goal 3, trip fund and budget: done with trouble.**
- Trip fund: Smart Add on "Trip fund $3,000 by June, save $150 a week" made a Goal, Carry Over, 3000 "dollars". The title became "Trip fund by June, save $150 a week". "by June" did not become a date, and the step stayed "Auto · 500 a step" (12a-tripfund-sparkled). I typed 150 in "Step" ("Target ÷ Step = 20 steps") and tapped Save Goal (13c, 13d). "+150" then gave 150/3,000 (14a).
- Dining out: "Dining out, no more than $200 this week" became "one-time goal of at most 200 dollars", Aim "Stay Under", Per Week (14c-dining-sparkled). The "+" button labelled "Type an amount" took 45, giving "45/200 max" (15c, 15d).

**Goal 4, groceries: done easily.**
- Smart Add on "Grocery list: milk, eggs, …" made a List of 10 items (16b).
- Checked items dropped to the bottom with a strikethrough, just like Reminders (17c). Unchecking bread put it at the top of the unchecked items (17d).
- "Collapse list" folds it to "Grocery list 3 of 10" (17g). It stayed above the task I added after it, so it kept its place at the top. I found no way to pin a task.

**Goal 5, party card: done with trouble.**
- "Secret Santa gift by Dec 18" became "Secret Santa gift", Carry Over, Dec 18. Accessibility says "expires in 16 days" (20b).
- "Bake cookies Dec 19": Smart Add said carry over. Its "Set date" chip then silently made it **One-Time** and jumped the screen to the week of Dec 14 (18b-cookies-sparkled.txt vs 18b-cookies-setdate.txt; 18b-cookies-moved).
- "Cookie recipe https://…" became a checkbox task with an "Open link, example.com" button (20b). A recipe isn't a to-do, but fine.
- Next week: the card and Santa are there (19c0).
- After Christmas: the card stays forever. Seen from Dec 2 it is empty from Dec 21 on (19c2). Seen from Dec 15, the Cookie recipe carries over into it every week through Jan 11 (run log of test30).

**Goal 6, card order: done with trouble.**
- I tapped "Pin Puerto Rico Trip / Bills / Groceries to the top" in that order. The result was **Bills, Trip, Groceries**: pinning doesn't follow the order I tapped (21a-pinned-Groce).
- I had to hold and drag Trip onto Bills (22b-main-after-drag; the order is printed in the log).
- A new category, "Kids School", went to the bottom. Good.

**Goal 7, Thursday Dec 3: done easily.**
- "Type an amount" 60 gave "105/200 max" (23d).
- Swiping "rice" showed a red trash "Delete" (23f). I deleted it, then deleted "chicken" on purpose as the mistake. The note "Deleted "chicken" Undo" brought it back in place (24b, 24c).
- Netflix check-off shows "Today · monthly" (23d).

**Goal 8, Seasonal: done, but it wasn't Christmas.**
- The row reads "Seasonal, now Fall", and I got falling leaves on Dec 3 and still on Dec 15 (25a, 25c, 30c).
- Everything reads clearly: bills, the goal bar, the list (25d, 25e, 25g).
- The contrast audit flagged day-pill numbers 1, 2, 5 and 6 (log of test25). I'm not sure; it may be a translucency false positive.

**Goal 9, Monday Dec 7: done with trouble.**
- What I expected: the trip total kept, the budget marked kept, Netflix gone until January, the grocery leftovers still listed.
- On launch a "Last Week" sheet said "1 goal met · 1 goal partway · 1 done · 5 carried over", with tabs Done / Goals / Carried Over / Left Behind and "Go" / "Drop" on each carried task (26a, 26b).
  - Done: "Netflix every month on the 3rd" and "Dining out · kept under" (29c-tab-Done).
  - Goals: "Trip fund … 150 of 3,000 dollars" (29c-tab-Goals).
- The cards: trip at 150/3,000 (total kept); Bills has only Electric (Dining out gone, Car in its own week).
- Groceries carried the 6 unchecked items. **Milk, eggs and coffee were gone** from the list (27b-monday-main.txt). I expected my staples to stay, the way Reminders keeps completed items hidden.
- The sheet shows only once. To get it back I tried the "This Week" logo, which did nothing (28a). Then the day-strip drop-down ▸ "Last Week" worked (29a). Found on the second try.

**Goal 10, Dec 15: done; January needed a jump ahead.**
- The electric bill is in front of me: Bills ▸ "Electric bill … Today · monthly". I checked it off (30d, 30e).
- January, seen ahead from Dec 15 (week of Jan 11): Bills "Completed: 0/0", empty (30h-jan11-bills). I panicked.
- I opened **Help** once, here. "Can a task repeat every month? Yes: give it a date, then pick Every Month…" answered how to repeat, but not why January looked empty (31a-help*).
- Launching on Jan 12, the bill **is** there: "Electric bill … Fri · monthly" (31d).

**Help log:** opened once (Dec 15). It answered part of my question (how monthly repeats work), not the empty January preview. It doesn't mention "Last Week".

## 3. Collisions
1. **A future week's preview disagrees with the week itself.**
   - Did: looked ahead at January from Dec 15. Expected the monthly bill there.
   - Saw: week of Jan 11 Bills "0/0" (30h). On Jan 12 the bill is there (31d). From Dec 2, the weeks of Dec 21, Dec 28 and Jan 4 all showed Bills "no tasks yet" (19c2, 19c3).
   - High confidence it's the app.
2. **Setting one task's date moved the whole screen to another week, which broke my next edit.**
   - Did: gave Car (One-Time) the date Dec 20 with Every Month. Expected to stay in this week.
   - Saw: the view jumped to the week of Dec 14 (10b-car-set). Netflix's calendar there had every day before Dec 14 greyed out and "Set" disabled, so I couldn't pick Dec 3 (10e-netflix-set).
   - High confidence.
3. **Smart Add's date chip changed the kind it had just announced.**
   - "Bake cookies Dec 19" was added as "carry over". Tapping its own "Set date" made it One-Time and moved it and the screen (18b-cookies-sparkled.txt vs setdate.txt).
   - High confidence.
4. **Adding the next task erased the previous task's date offer.**
   - Electric's "Tue, Dec 15, every month? Set Date" chip (07b) was gone once I typed Car (07c). The bill was left with no date and no repeat.
   - High confidence.
5. **The same request gave different kinds:** "every month" became Carry Over, "monthly" became One-Time (06a vs 07c). After setting dates, my three bills were three kinds (Repeating, One-Time, Carry Over), all "monthly".
   - High confidence.
6. **A Carry Over monthly bill "ran out".**
   - Netflix (Carry Over, monthly) shows on Jan 12 under Left Behind: "ran out Jan 3 · back Feb 3", with "Bring" (31b).
   - "Carry Over" promised "Moves to next week if unfinished"; the date overrode it. I skipped opening the app from Dec 15 to Jan 12, which is a long gap, but an unpaid bill silently dropping is exactly my fear.
   - High confidence on the behaviour.
7. **A category I added later vanished when a week that had been touched earlier arrived.**
   - "Kids School" was created Dec 2 after Car and Cookies had been moved into the week of Dec 14. It's present Dec 7 (28a-this-week-button.txt) and gone Dec 15 and Jan 11 (30c, 30g, 31c). I never deleted it.
   - Medium confidence on the cause, high that it disappeared.
8. **Opening a card breaks my order.**
   - With Trip first, opening Bills put Bills above Trip (23d-netflix-checked.txt: Bills at y 160, Trip at 602).
   - Opening the party card pushed Appointments below it (25g).
   - High confidence.
9. **"Week ends" ate my grocery staples.** Checked items vanished from the carried-over list (27b). Medium: it's maybe intended, but nothing warned me.
10. **The "Undo delete" note covers the row under it** ("Return bottles", 24b). Low impact.

## 4. Translation table
| Apple Reminders | Tasquel |
|---|---|
| List | Category card |
| Pinned lists | "Pin … to the top" in Edit; pinned order needs dragging |
| Reminder | Task (Checkbox) |
| Due date | Date via the task options' calendar ("Until…" wording) |
| Repeat monthly | Calendar ▸ Repeat ▸ Every Month, plus a separate One-Time / Carry Over / Repeating choice |
| Alert at a time | Only "Expiration Reminders: 9 AM the day before a task's date" in Settings; no per-task time |
| Overdue (red, stays) | "Left Behind" / "ran out"; needs "Bring" |
| Checked items to the bottom | Same ("Sort Checked Items") |
| Show Completed | Missing in the list; checked items leave at week's end |
| Subtasks | "Add sub-task", or List items |
| URL on a reminder | Link button on the task |
| Running totals (my note) | Goal with target and unit, Stay Under; "Type an amount" |
| Today / Scheduled views | Day-strip drop-down: "Dates / Goals / One-Time / Carry Over" |
| Early reminder, location, flags | Missing (Reminders details from memory, may be out of date) |

## 5. What I'd miss from Reminders
1. **Bills that stay red until paid.** *Dealbreaker:* "ran out Jan 3" on Netflix.
2. **One simple "repeat monthly".** Here it's a date, plus Repeat, plus a kind, and the kind changes the outcome. *Dealbreaker-ish.*
3. **An alert at a time I choose on the due day.** *Annoying.*
4. **Seeing upcoming months truthfully** (Scheduled view). *Annoying.*
5. **Staples staying on my grocery list.** *Annoying.*
6. **Lists that go away when done.** The party card lives on. *Nice to have.*

## 6. What Tasquel gives me that Reminders doesn't
1. **Running totals:** the trip fund 150/3,000 that carries week to week, and the dining "Stay Under" budget marked "kept under". This replaces my hand-kept note, and is the one thing I'd come back for.
2. **Smart Add turning a pasted grocery line into a 10-item list.**
3. **The Monday "Last Week" summary.**
4. Delete with Undo, and collapsing a list. Reminders has these more or less.

## 7. Ideas for the next update
- One "Bill" or "Every month on the Nth" choice that never runs out and stays until checked. (Collisions 5 and 6; misses 1 and 2.)
- Keep Smart Add's date chips per task until they're used or dismissed, and don't let Set date change the announced kind. (Collisions 3 and 4.)
- Don't jump weeks when a date moves a task; show "Moved to Dec 14 · View" instead. (Collision 2.)
- Make future-week previews include monthly repeats. (Collision 1.)
- Add an "Until Dec 19" end date for categories. (Goal 1, goal 5.)
- Pin order follows tap order, and an open card keeps its place. (Goal 6, collision 8.)
- An option for a repeating list that brings checked items back unchecked. (Goal 9, miss 5.)
- Seasonal should show Christmas in December. (Goal 8.)
- A "Last Week" link somewhere obvious. (Goal 9.)

## 8. Anything else that looked broken
- **Kids School disappearing** (Collision 7). I'm sure it vanished, not sure why.
- **On Jan 12 the roll-up is titled "Last Week · Week of Dec 21"**, not Jan 4 (31b). Medium confidence; my week browsing on Dec 15 may matter.
- Contrast audit on Seasonal day pills. Low confidence.
- **My test code's own errors, not the app's:**
  - In run 06 my sparkles match tapped "Undo Smart Add", which deleted Electric and Car; I re-added them.
  - The Travel and Gift icons weren't picked because my test didn't scroll the menu.

## 9. Verdict
- I'd keep it for the trip fund and the dining budget. That part works and Reminders can't do it.
- I would **not** move my bills. Getting three monthly bills to behave the same took four tries and gave three different kinds. One of them later "ran out", and January looked empty until January came. My test was "keep my bills straight without me double-checking everything", and here I'd have to double-check everything.
- After a week: trip fund and groceries in Tasquel, bills back in Reminders. A missed bill would send me back entirely.

## 10. Test file
`/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-25-conflicts/Rosa/project/TasquelUITests/SwitcherTests.swift`

I also wrote helper scripts to run tests and shrink screenshots, in `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-25-conflicts/rosa-tools/`.
