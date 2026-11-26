# Switcher study report: Riley (Apple Notes checklists), Tasquel 1.2 (15)

Evidence folder: `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-26-release/Riley/shots` (every `<name>.png` has a matching `<name>.txt` tree; REVIEW lines are in the run logs). I ran about 33 tests and changed no app code.

## 1. First impressions (the first minute)
- **The tour (5 pages, all watched):**
  - "Welcome to Tasquel / Your weekly task planner that keeps you on track."
  - "Three Kinds of Task" ("…or fill a list like Groceries").
  - "You Decide What Happens Next" ("…repeating tasks come back unchecked").
  - "Organized by Category" ("Tap Edit at the bottom to add or delete categories").
  - "Your Calendar, Alongside". I didn't turn the calendar on; I tapped "Let's Go!".
  - Evidence: 00-first-launch, 01a-tour-1…5.
- **The main screen** (01c-main):
  - "Week of Dec 7" over a strip of day chips, from 7 to 13, with "9th" circled.
  - Five cards: Errands (cart icon), Work, Fitness, Study and Appointments, each saying "No tasks yet · Tap to add".
  - Bottom bar: a gear, ‹ calendar ›, and "Edit".
- **What I thought it was:** "It's a planner that starts over every week, not a stack of notes. There's no Groceries or Home note. Errands has a cart, so I guess groceries go there."
- **Familiar:** the round tick circles.
- **Foreign:**
  - Everything belongs to a *week*. My notes never care what week it is.
  - Every task has a "mode" for what happens after the week ends.

## 2. Per goal

**Goal 1: grocery list, 8 items, shop 5. Done easily, after one hunt.**
- Steps: tap Errands, then "Add Task", type "Groceries", tap the two icons at the end of the field ("New task options: Checkbox, Carry Over"), then **List**.
- The tour's "fill a list like Groceries" is what made me look for List (02c, 03a).
- After that, typing an item and pressing Return starts the next one, just like Notes: 8 items in one go (05c).
- Ticking off 5: the ticked items struck through and moved below the rest, leaving Chicken, Rice and Spinach on top (06a).
- The closed card only says "Completed: 0/1 · Groceries", so it doesn't show what's left. I had to open the card (06b).
- Holding the list's name did nothing (06d).
- Slower than Notes to *start* a list: about 6 taps before the first item, against 2 in Notes.

**Goal 2: untick everything for next week. Needed Help; done with trouble.**
- Try 1: › to next week. With the default Carry Over, next week showed only Chicken, Rice and Spinach, so my bought items were gone from next week's list (07b). In Notes the whole list would still be there.
- Try 2: the icons, then **Repeating**. The hint said **"Comes back every week, checks kept"** (07d), and next week indeed showed the 5 still ticked (07f). The tour had said repeating tasks "come back unchecked".
- Try 3: I tapped Repeating 4 more times hoping for an "unchecked" version. Nothing changed (08a-*).
- **Help, opened once** (Settings ▸ "How to Use Tasquel"; I read Q&A, Types, Modes and Tasks):
  - Modes says: "Comes back every week, unchecked… a repeating list keeps its items, with checked ones still checked."
  - It explained *why*, but gave no way to untick all. **Partly answered.** It's very dense to read on a phone.
- Try 4: tapped the list's own circle twice in next week. It ticked everything, then put the old ticks back (12b, 12c).
- In the end I unticked the 5 one by one in next week's copy (12d). This week kept its record (12e).

**Goal 3: three to-dos for Work, three for Home. Done, with a little trouble.**
- Work: typed 3 lines (13b). "Book conference room Friday" became "Book conference room" with "Fri", plus the note "Added Book conference room · one-time" and Undo. A nice surprise.
- Home: there was no Home card. Edit ▸ "Add Category" ▸ "Create New Category" ▸ "Home" ▸ the blue "Add Category" (13d, 14c, 15b).
- The new card gets a plain folder icon, and Home landed last, after Appointments. Then I added the 3 tasks (15c).

**Goal 4: water bill due the 28th, every month. Done easily (the best moment).**
- Made a "Bills" card. Typed "Water bill due the 28th" and pressed Return.
- The line offered "Mon, Dec 28, every month?" with **Set Date** and ✕ (16c). The offer was still there after a relaunch.
- After Set Date it read "Water bill · Dec 28 · in 3 weeks · monthly" (17b).
- Expiration Reminders were already on (17d).
- The drop-down's Later tab listed "Water bill · Bills · Mon, Dec 28 · in 3 weeks · every month" (23c).

**Goal 5: packing list for a trip in 3 weeks. Done, with a little trouble.**
- Tapped › three times to "Week of Dec 28", then in Home made a List "Packing for trip" with Passport, Charger, Sunscreen and Swimsuit (18d).
- I had to count the weeks myself. With no date on it, the list doesn't appear in Later.
- Afterwards Home's field said "Add List · …" in future weeks, though this week's Home field still said "Add Task" (18d, 18f, 19 log).

**Goal 6: paste three lines from Notes. Done, with trouble.**
- Held the field ▸ Paste. No paste-permission alert appeared.
- "Call the landlord" and "Return library books" became tasks, but **"Book haircut" stayed sitting in the field** (19c).
- It was only added when I tapped the keyboard-down button (19d). In Notes, all three lines would just be there.

**Goal 7: recipe link with groceries. Done easily.**
- "Add Item" in Groceries, then typed the line. It became "Lasagna recipe" with a purple link button, whose tree label is "Open link, example.com" (20a, 20b). I never tapped the link.

**Goal 8: get rid of 2 items, fast. Done easily.**
- Swiped Rice left, which showed a red trash button (20c), then tapped it. Same for Spinach.
- Two gestures per item, about as fast as Notes. The deletes carried into next week too (22b).
- My first tap errored in the test helper, not the app.

**Goal 9: Monday, Dec 14.** See section 3.

**Goal 10: Tuesday, Dec 29.**
- Bill in front of me: yes.
- Paid it: yes.
- Packing list: there.
- January's bill: coming.
- Details in section 3.

## 3. Over the weeks, and collisions

**Monday, Dec 14.**
- Expected:
  - groceries back, unticked, as I'd prepared them;
  - unfinished to-dos still there;
  - the done ones gone;
  - not sure about Friday's booking.
- Found:
  - A "Last Week" sheet: "2 done · 7 carried over · 1 left behind". Left Behind listed "Book conference room" with **Bring** and the line "Not done last week, and not in this one: One-Time tasks…" (24a). Clear.
  - Groceries: all unticked, with the recipe kept (25c).
  - Work: "Send monthly expense report" carried. Home: 5 carried (25d, 25e).
- The sheet shows only once. On the next launch it was gone.

**Tuesday, Dec 29.**
- Sheet: "Last Week · Week of Dec 14 · 0 done · 7 carried over" (27a, 27b-rollup-Done/CarriedOver/LeftBehind). It has Go/Drop buttons.
- Bills card: **"Water bill · Mon · late"** in orange (28b). Drop-down Dates: "1 due this week… Water bill · Bills · Monday · late" (28d). Exactly what I want from bills.
- Paid it by ticking: "Completed: 1/1" (30b).
- Packing list in Home (28c).
- January:
  - Later shows "Water bill · Bills · Thu, Jan 28 · in 4 weeks · every month" (30a, 30c).
  - It appears in the weeks of Jan 18 and Jan 25, not Jan 4 or Jan 11 (30d-ahead-1…4).

**Collisions and disagreements:**

1. **The late bill says it doesn't repeat** (high confidence it's the app; it's labels and screens only, and I tapped Cancel).
   - On Dec 9 and Dec 14 the bill's button read "Task options: Checkbox, Carry Over, **every month**" (17b, 25f).
   - On Dec 29 the late bill's button lost "every month" (28b).
   - Tapping its date showed **"Until Mon, Dec 28, then it's left behind"** and **"Repeat: Never"** (29a).
   - Meanwhile the card says "late", and Help says a monthly bill "doesn't run out".
   - January's bill does exist, but only Later tells me so. I thought my monthly bill had been switched off.
2. **A repeating list's ticks: three different stories** (high confidence in what I saw; the cause is unknown).
   - The tour says repeating tasks "come back unchecked", and so does Help Q&A ("Repeating brings it back unchecked").
   - The options hint says "checks kept", and Help Modes says "checked ones still checked".
   - The next-week previews kept the ticks (07f; 26b for Dec 21).
   - But the real week of Dec 28 came back **all unticked** (31b).
   - The past week of Dec 21, which I never opened, shows Milk, Eggs, Bread and Coffee ticked, which I'd done on Dec 14 (32-back-1).
   - The skipped week may be the trigger.
3. **The recipe keeps the grocery list from ever finishing.** The link item is a to-do, so Groceries stays "0/1" with its ring part-filled, even when every grocery is bought (22a). Medium confidence; it's a design point.
4. **Pressing Return with the options popover open** created the list, and the popover stayed open, now showing "Done" for the new list (04a). Low impact.
5. **Paste left the last line in the field** (19c). Medium: it would be easy to walk away thinking it had been added.
6. **The "Last Week" title** on Dec 29 is the week of Dec 14, not the week just gone. It also says "0 done" though I shopped 4 items that week (list items don't count) (27b). Low.

## 4. Translation table

| Apple Notes checklists | Tasquel |
|---|---|
| A note per topic | A category card (new ones via Edit ▸ Add Category ▸ Create New Category) |
| Grocery note | A **List** task inside a card (Errands) |
| Checklist line | A Checkbox task, or a list item |
| Tick / untick | Tap the circle; ticked items move to the bottom (Settings ▸ Sort Checked Items, the same name as Notes' setting) |
| Untick all | **Missing.** One by one; the list circle twice restores the ticks; Repeating keeps ticks, per its hint |
| Due date written in the line | Return reads "due the 28th" and offers a date with "every month" |
| Paste lines between notes | Each pasted line becomes a task (the last one waits in the field) |
| Links in a note | A link button on the task or item, with a page name |
| Delete a line | Swipe left, then trash (Undo) |
| Pinned note | Pin a card, or up to 2 tasks per card (Edit) |
| Search | Not seen on the main screen |
| Share / iCloud sync | Missing (Help: "Tasquel doesn't share or sync them") |
| Move lines between notes | Not tried (Help mentions dragging by a handle in Edit) |

## 5. What I'd miss from Notes, ranked
1. **Untick all** (*dealbreaker for groceries*). My real list is about 30 items, so unticking one by one every week isn't happening.
2. **Speed to start a list** (*annoying*): about 6 taps against 2.
3. **Freeform text** (*annoying*): a recipe becomes a to-do that never ticks off.
4. **Search** (*annoying*).
5. **Sync to my Mac / sharing** (*nice to have*).

## 6. What Tasquel gives me that Notes doesn't, ranked
1. **Bills that stay in front of me:**
   - a typed due date is understood and set to every month;
   - "late" in orange, carrying over until it's paid;
   - next month's bill appears ahead of time;
   - the Later tab.
   This is the reason to keep the app.
2. The "due this week" drop-down, with late bills on top.
3. The week review: Carried Over, and Left Behind with Bring.
4. Planning ahead, by putting the packing list in the trip's week.
5. Reminders at 9 AM the day before.
6. Pasting several lines, and links getting their page names.
7. Day words read from what I type ("Friday").

## 7. Ideas for the next update
1. **"Uncheck all" on a list** (in its options, or by holding it), or a repeating-list choice that comes back unticked. Then make the tour, the hint and Help agree. (Section 5 #1; goal 2; collision 2)
2. **A late monthly bill's date editor** should say "Late since Dec 28 · next one Jan 28 · every month", not "Repeat Never… left behind". (Collision 1)
3. **Paste adds the last line too**, or shows "3 added". (Goal 6; collision 5)
4. **A closed list card shows what's left** ("Groceries 6/8"). (Goal 1, 06b)
5. **Let a link or recipe be a note** that doesn't count toward finishing the list. (Collision 3)
6. **Let a list take a date** ("in 3 weeks") so it shows in Later. (Goal 5)
7. **Call the review "Since Dec 14"** when a week was skipped. (Collision 6)

## 8. Anything else that looked broken or wrong
- Collisions 1 and 2 above: high confidence they're the app.
- Help answers are very long paragraphs. Opinion: hard to scan when you're stuck.
- **Probably my test, not the app:**
  - "Close Home" and "Close all cards" weren't tappable when a tall open card pushed them under the bottom bar (23a log, 31 log). A person would scroll.
  - Two runs errored inside my own label-reading helpers while the list was animating.

## 9. Verdict
- **Bills:** yes, I'd switch. It keeps my bills in front of me until they're paid, which is my one test. The "Repeat: Never" screen scared me, though.
- **Groceries:** no. I'd keep them in Notes, because there's no untick-all and starting a list is slower.
- **After a week:** I'd probably still use it for bills and to-dos.
- **What would send me back:** unticking items one by one every week, or one more scare that a bill had stopped repeating.

## 10. Test file
`/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-26-release/Riley/project/TasquelUITests/SwitcherTests.swift`
