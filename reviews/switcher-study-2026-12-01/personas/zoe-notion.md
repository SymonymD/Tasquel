## Switcher study report: Zoe (21, biology senior, part-time barista, comes from Notion)

**Evidence folder:** `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-12-01/Zoe/shots/`. Each `<name>.png` has a matching `<name>.txt` with the accessibility tree. About 80 minutes and 33 runs. The Mac's load average was 200–880 the whole time.

---

### 1. First impressions (the first minute)
- **The tour:** I skimmed five pages: "Welcome to Tasquel", "Three Kinds of Task", "You Decide What Happens Next", "Organized by Category" and "Your Calendar, Alongside". I took in two things: it's a weekly planner, and you can "type it in your own words" (00-first-launch, 00a-tour-1…6).
- **The board** (00b-after-first-look): "Week of Jan 11, 2027", a strip of days with "13th" circled, and five cards: Errands, Work, Fitness, Study, Appointments. Each card says "Completed: 0/0 · No tasks yet · Tap to add". At the bottom are a gear, ‹ 📅 › and "Edit".
- **My read:** "It's a Notion gallery view of pages, locked to one week. Each card is a page, and the little icons on the cards feel like Notion page icons, which is familiar."
- **What felt foreign:**
  - no sidebar;
  - no search icon;
  - no "+ New" button;
  - no covers;
  - everything sits inside one week, so where does a due date in two weeks go?

### 2. Per goal

**Goal 1: make it look like my home screen. Done with trouble (only partly possible).**
- Settings ▸ Appearance offers System, Light, Dark, "Seasonal  Fall", Retro, and a toggle "Match App Icon to Theme". Its note says "Uses the retro home-screen icon with the Retro theme. iOS confirms each icon change." (01a)
- I tried Seasonal, Retro and Dark (02b-main-*, 02c-home-*):
  - Seasonal (cream and brown, falling leaves) is cozy and the closest to my earthy look, so I kept it.
  - Only Retro changes the home-screen icon, to a green terminal "t". With Seasonal and Dark the icon stays the default dark "t".
- There's no accent color, no sage green, no covers and no icon picker. Seasonal showing "Fall" in January is expected here (it follows the real date).
- Verdict: "Pretty, but I can't make it *mine*. I get five presets."

**Goal 2: set up BIO 340, CHEM 310, Lab and Work. Done with trouble.**
- Edit, then the "+" ("Add Category"), opens "Add Category ▸ Create New Category" (04a, 05b). The form has an "Icon: Folder" button, a "Category name" field, a "Just this week" toggle, and Cancel / Add Category.
- The icon menu has "Choose Emoji…" plus 19 symbols (06a). **Emoji icons were the Notion moment**:
  - 🧪 for CHEM 310 and 🔬 for Lab (08a, 08b);
  - after each add: "Added CHEM 310 · add another, or tap ✓".
- My first try at "Nature" for BIO 340 failed because the menu item was below the fold, so BIO 340 got the plain folder (07b).
- Changing BIO 340's icon afterwards took **3 tries**:
  - long-pressing the card: nothing happened (03a);
  - tapping the card's name in Edit mode: nothing happened (03b);
  - **found it:** Add Category ▸ "Edit" beside Saved Categories, then "Icon: Folder", then 🧬 (09d, 10b, 10c).
- Deleting Errands, Fitness, Study and Appointments was easy. A popover asks "Delete Fitness? This removes the category and its tasks from this week and later weeks…" and a toast offers "Undo" (09b, 09c).
- Later I added a "Life 🌿" card for the Sunday Reset (18c).

**Goal 3: assignments and shifts. Mostly easy; the shifts were trouble.** I typed each one in the card's "Add Task" and pressed return, and Smart Add ran without my tapping the sparkles (simulator stand-in parser). What each became:

| Typed | Became | Evidence |
|---|---|---|
| CHEM problem set every Tuesday | "CHEM problem set", Tuesday, Repeating. A dialog said "Added to next week. Tuesday had already gone by this week." [OK] [Back to This Week], and the view jumped to Jan 18. | 11b, 11c |
| Read ch. 7-8 by Monday | "Read ch. 7-8", "Jan 18 · in 5 days", "carry over · until Mon, Jan 18" | 12b |
| Lab report 3 due Fri | "Lab report 3", Fri, "carry over · until Fri, Jan 15" | 12c, 24d |
| BIO 340 exam Jan 29 | Title kept as typed. A chip offered "Until Fri, Jan 29? [Set Date] ✕". Tapping Set Date gave "Moved to the week of Jan 25. A one-time task goes into the week of its date." and jumped there. | 12d, 14a |
| Work Sat and Sun 7-1 | **Plain task, nothing understood and no message.** | 12e |

- Fixing the shifts:
  - In the options popover (Type, After This Week, Day), Repeating only allows **one day**: tapping Saturday and then Sunday leaves only Sunday ("Comes back every Sunday, unchecked") (15f).
  - So I had to make two tasks. "Barista shift 7-1 every Saturday" parsed well (16b), and renaming the first task inline by tapping its title was easy (17a).
- Test error, not the app: Lab report 3 first landed in CHEM 310, because my test tapped the first "Add Task" while CHEM's card was still open. Several cards can be open at once.

**Goal 4: Sunday Reset, fresh every week. Done with trouble; not fresh by default.**
- I typed "Sunday Reset every Sunday" in Life, then changed its type to List in options. The popover said **"Comes back every Sunday, checks kept"** (18e, 18f).
- "Add Item" let me type all 6 items, pressing return after each (19c). That part was smooth.
- "Checks kept" is the opposite of what my duplicate-the-template habit wants. See the Monday visit.

**Goal 5: move "Read ch. 7-8" from CHEM to BIO 340 without retyping. Needed Help; not possible in Tasquel.**
- My 3 tries:
  - long-pressing the task: nothing (19d);
  - the card's pencil (edit mode) shows calendar, pin, trash and ≡ per task, but no "Move" (20a);
  - dragging the ≡ handle, and then the title, onto the BIO 340 card: nothing (21a, 21b; the BIO card still said "no tasks yet").
- **Help opened (1st and only time):** Settings ▸ "How to Use Tasquel", tabs Q&A, Tasks and Cards (22a, 23-help-*). **It didn't answer.** It covers renaming cards and moving *cards* ("Hold and drag a closed card to move it"), but not moving tasks.
- Workaround: I deleted the task and retyped it in BIO 340 (24a, 24c).

**Goal 6: search for "lab report". Not found (no search in Tasquel).**
- My 3 tries: pulling down on the board (24f), tapping the logo "This Week" button (24g), and the day strip's ⌄ drop-down (24h).
- The drop-down is the nearest thing. It opens tabs "Dates / Goals / Once / Carry / Later" with "4 due this week, soonest first", and "Lab report 3 · Lab · Friday" is first in it.
- Verdict: "It's a nice filtered view, but it isn't search. It won't find anything from last week or anything undated."

**Goal 7: make it mine. Done easily (cards), done with a workaround (exam), partly done (tidy).**
- **Card order:** holding and dragging Work to the end worked the first time. The order is now BIO, CHEM, Lab, Work, Life (25a).
- **Exam stand-out:** there's no highlight, color or priority. I renamed it "🚨 BIO 340 EXAM" and pinned it with "Pin … to the top" in the card's edit mode (25d).
- **Tidy:** deleting the default cards and "Close all cards" was all I found. There's no "hide done" option or custom filter.

**Goal 8: Monday, Jan 18.** See section 10. Done with trouble: the Sunday Reset wasn't fresh.
- Clearing it took 3 tries:
  - the options had no uncheck choice (29a);
  - long-pressing the title did nothing (29b);
  - **tapping the list's own circle checks everything, and tapping it again unchecks everything** (29c, 30a). It's a hidden two-tap reset.
- Planning the week: "Office hours Thu" became "Office hours", Thu, one-time (30b).

**Goal 9: exam day, Friday, Jan 29.** Partly done; there's nothing for the month.
- The exam shows "🚨 BIO 340 EXAM 📌, Today" (31d). In the Dates list it reads "BIO 340 · today" (31e).
- There's no countdown or banner beforehand, and no reminder I could see.
- The only look-back is the weekly "Last Week" sheet (31a; it can be reopened from the drop-down's "Last Week" button, 31f).
- **Nothing covers a month.** Settings ▸ Feature Ideas lists "Stats & Charts" as not built yet (01f).

**Goal 10: speed. Done easily; this is Tasquel's big win.**
- An assignment with a due day ("Lab report 3 due Fri") takes **3 taps plus typing**: tap the card, tap "Add Task", type, press return.
- A far-off date ("BIO 340 exam Jan 29") takes **5 taps**: the same plus "Set Date" plus dismissing the "Moved to the week of Jan 25" dialog.
- Notion on my phone (from memory, may be out of date): open the Assignments database, New, type the title, Class property and pick, Due and pick a date, close. That's about **8–10 taps**. **Tasquel is clearly faster.**

### 3. Translation table
| Notion | Tasquel |
|---|---|
| Pages in the sidebar | Category cards on a weekly board |
| Page icon (emoji) | Card icon: 19 symbols, or "Choose Emoji…" ✅ |
| Page cover | **missing** |
| Theme or custom colors | 5 presets (System, Light, Dark, Seasonal, Retro); no accent color |
| Custom app icon | Only the Retro icon, via "Match App Icon to Theme" |
| Weekly planner with a toggle per day | The week view and day strip, a day per task, the ⌄ "Dates" list |
| Assignments database (Class, Due, Status) | Class = card, Due = day or date, Status = a checkbox only (no "In progress") |
| Filtered views | Fixed tabs: Dates, Goals, Once, Carry, Later (not customizable) |
| Duplicating the Sunday Reset template | Repeating List every Sunday, but "checks kept"; uncheck everything with a double-tap on the list's circle |
| Moving a block to another page | **missing** |
| Search | **missing** |
| Toggle list | A list's fold chevron |
| Color or highlight on a block | **missing** (my workaround: emoji, caps, pin) |
| Rollups / progress | "Completed x/y", progress ring, the Last Week sheet |
| Widget (my Widgetsmith screen) | None seen |

### 4. What I'd miss from Notion, ranked
1. **Search.** *Annoying.* Fine for a week, but in a month I'll want "where was that lab report?"
2. **Fresh repeating checklist** (duplicate template). *Annoying, nearly a dealbreaker.* "Checks kept" is wrong for a reset routine, and the double-tap fix is hidden.
3. **Moving a task to another card.** *Annoying.* I had to delete and retype.
4. **My own colors and icon** (sage green, an icon that matches Seasonal). *Annoying.* It's half of what I judge the app on.
5. **One task on several days** (Sat + Sun shifts). *Annoying.*
6. **Highlighting or flagging a task** (the exam). *Nice to have.*
7. **Status beyond done** (In progress, Submitted). *Nice to have.*
8. **A month view or look back.** *Nice to have.*
9. **A widget** for my themed home screen. *Nice to have, but it matters to me.*

### 5. What Tasquel gives me that Notion doesn't, ranked
1. **Speed of entry.** 3 taps, and it understood "every Tuesday", "by Monday", "due Fri", "every Saturday" and "Thu".
2. **Repeats without duplicating anything.** The problem set and shifts just come back.
3. **The Last Week sheet** ("3 done · 1 carried over", Go/Drop; later "2 left behind", Bring). Notion never tells me what I dropped.
4. **The ⌄ This Week list,** everything due across cards, soonest first.
5. **Undo toasts everywhere,** progress rings, and the Seasonal leaves look.

### 6. Ideas for the next update
- **Search:** a magnifier, or a search field at the top of the ⌄ drop-down, that also searches past weeks (4.1, goal 6).
- **"Move to…"** in the task options popover, and dropping a dragged task onto another card (4.3, goal 5).
- **A repeating-list choice, "Fresh each week" or "Keep checks",** right where "Comes back every Sunday, checks kept" appears, or a visible "Uncheck All" (4.2, goals 4 and 8).
- **Personalization:**
  - an accent-color picker (sage!);
  - a Seasonal app icon to match the theme;
  - for "Nature" and other items below the fold in the icon menu, a grid instead of a long menu (4.4, goals 1–2).
- **Several days for one repeating task** (S + S), and Smart Add understanding "Sat and Sun" (4.5, goal 3).
- **A flag or highlight on a task** that shows on the closed card's preview and in the Dates list (4.6, goal 7).
- **Far-off dates:**
  - after "Set Date", stay on this week and show a toast ("Moved to week of Jan 25 · View") instead of jumping;
  - show a countdown in Later (goals 3 and 9).
- **A month recap** ("Stats & Charts") and a widget (4.8–4.9, goal 9).

### 7. Anything that looked broken or wrong
1. **The Later tab listed a task I had deleted.** Medium-high confidence it's the app.
   - I deleted "Read ch. 7-8" from CHEM 310 in the card's edit mode; the toast "Deleted 'Read ch. 7-8' Undo" appeared and I didn't tap Undo (24a). The CHEM card then said "No tasks yet" (24e).
   - After a relaunch, ⌄ ▸ Later still said "2 coming up": one "Read ch. 7-8 · BIO 340" and one "Read ch. 7-8 · CHEM 310 · Mon, Jan 18" (25b).
   - On Jan 18 the CHEM copy was gone from the card and from Dates (28d, 28e).
2. **The exam showed a stray "Sun" after I switched it from Repeating back to One-Time.** Medium confidence it's the app.
   - How I got there: my test first set the exam to Repeating on Sunday by mistake (it hit the wrong row, 14b; that part is my test error). I then chose One-Time.
   - The popover showed only the date selected: "Until Fri, Jan 29, then it's left behind" (15c).
   - But the row showed "BIO 340 exam **Sun** 📅 Fri", and the tree gave the title the value "Sunday" (15d).
   - Clearing it with "Any day" also wiped the date: "This week only" (17b).
3. **For automation, "Add Category" (+) in Edit mode can't be tapped by its label.** Low-medium confidence.
   - "Done Editing"'s accessibility frame ({246, 788}, 135×52) covers the + button's frame ({246, 788}, 52×52).
   - XCUITest reports the + as not hittable (run log of test04). A coordinate tap works.
   - VoiceOver touch-exploring might land on "Done Editing".
4. **Not bugs, but worth knowing:**
   - "Work Sat and Sun 7-1" got no Smart Add result and no message (12e). The simulator stand-in parser may understand less than the real one.
   - The exam isn't in ⌄ Later on Jan 18 ("Nothing dated after this week", 28f), because after my "Any day" fix it's a weekday in a future week rather than a date. Two kinds of "future task" behave differently, which confused me.

### 8. Verdict
- **Faster than Notion on my phone: yes, by a lot.**
- **Can I make it mine: halfway.** Emoji icons and Seasonal are lovely. There's no sage, no matching icon, no covers and no widget.
- I'd keep using it next week for the weekly stuff (shifts, problem sets, the Sunday Reset), and keep Notion for notes and the semester view of assignments.
- **What would send me back:** the first time I can't find something because there's no search, or another reset that comes back already checked.

### 9. Test file
`/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-12-01/Zoe/project/TasquelUITests/SwitcherTests.swift`

### 10. Over the weeks
- **Sunday, Jan 17** (I added this day to do my reset on its real day).
  - *Expected:* everything as I left it.
  - *Found:* exactly that (26a).
  - I checked off Lab report 3 and both shifts, and ticked 4 of the 6 reset items (26c, 26d).
- **Monday, Jan 18.**
  - *Expected:* the reset fresh; the reading still there.
  - *Found, on launch:* a "Last Week" sheet: "Week of Jan 11 · 3 done · 1 carried over". Under Carried: "BIO 340 · Read ch. 7-8 [Go] [Drop]" and "Unfinished last week, so they're in this week too." (27a)
  - *Found, on the board:*
    - CHEM problem set appeared for Tuesday;
    - both shifts came back unchecked;
    - Lab report 3 was gone (done);
    - ⌄ Dates listed "5 due this week" (28e).
  - **The Sunday Reset still had laundry, meal prep, clean desk and water plants checked** (28c). Not fresh: the reset I had half-done was carried as-is into the new week.
  - My double-tap on the list's circle cleared it (30a).
- **Friday, Jan 29** (I skipped the week of Jan 25).
  - *Expected:* the exam front and center; maybe a month summary.
  - *Found:* "Last Week · Week of Jan 18 · 0 done · 2 left behind", with "Nothing checked off last week" under Done. Left: "Read ch. 7-8, ran out Jan 18 [Bring]" and "Office hours [Bring]", plus "Not done last week, and not in this one: One-Time tasks, and tasks whose date ran out." (31a, 31b)
  - So **my unfinished reading silently left the board** once its "by Monday" date passed. It's only recoverable through Bring. As a student, I'd want unread readings to stay until done.
  - The exam shows "Today", pinned with the 🚨 (31d). CHEM problem set reads "Tuesday · late" (31e).
  - The Sunday Reset this week is "0 of 6" (fresh, because I had cleared it last week).
  - Nothing looks back over the month.
