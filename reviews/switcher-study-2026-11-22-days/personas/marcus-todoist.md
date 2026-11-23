## Switcher study: Marcus (Todoist, 5 years) on days and dates

All screenshots and hierarchy dumps (`<name>.png` / `<name>.txt`) are in:
`/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-22-days/Marcus/shots/`
Shrunk copies are in `shots/small/`. I made 27 runs, and the Mac's load average reached 137–287 near the end. I never opened Help.

### 1. First impressions (the first minute)
I tapped Skip on the tour at once (`00-first-launch`). The main screen (`01a-main`) is titled "Week of Nov 30", with a day strip below it (30, 1, a green "2nd", 3, 4, 5, 6 and a chevron). Under that sit five cards: Errands, Work, Fitness, Study, Appointments, each reading "Completed: 0/0" and "No tasks yet · Tap to add". The bottom bar has a gear, ‹ / calendar / ›, and Edit.

What I thought it was: a weekly board of projects, more like a whiteboard than a task manager. Coming from Todoist, the projects-as-cards idea felt familiar. Foreign: there's no Inbox, no Today, no Upcoming, and no + button for Quick Add. Everything is framed as "this week". Tapping the day strip opened a drop-down with "Dates / Goals / One-Time / Carry Over" and "Nothing due this week" (`01b-day-strip-tapped`). I noted that as a possible Upcoming.

### 2. Per goal

**Goal 1, a place for work and personal: done easily.** Work already existed. For Personal: Edit (bottom right) → "Add Category" → sheet "Add Category" → "Create New Category" → typed into the "Category name" field. There's a "Just this week" toggle; I left it off. Then the sheet's "Add Category" button. The new category got a folder icon. One confusion: in edit mode there are two "Add Category" buttons, the bottom-bar icon and the sheet's blue button. Evidence: `02b-edit-tapped`, `02c-add-category`, `03e-after-confirm`, `04c-main-with-personal`.

**Goal 2, Quick Add in my own words: done with trouble.**
- **Try 1.** Open a card → "Add Task" field → type → Return, as in Todoist. All seven came out word for word ("Send invoice every Friday" and so on). Each was "Task options: Checkbox, Carry Over", with no day, no repeat and no parsing (`05w0b-entered`, `05pz-list`). While I typed, a blue sparkle "Smart Add" button showed up beside the field (`05w0a-typed`). Return ignores it. In Todoist, Return parses.
- **Cleaning up.** Swiping left on a row flipped the whole page to "Week of Dec 7" instead of deleting (`06b-swiped-left`). A long-press did nothing (`07b-long-press`). Deleting was in the card's pencil ("Edit Work"), which shows a clock, pin, trash and ≡ handle per row (`08b-after-edit`). Trash had no confirmation.
- **Try 2, with the Smart Add sparkle.** What it made of each:

| Typed | Name | Beside the name | Kind | Where it landed |
|---|---|---|---|---|
| Send invoice every Friday | "Send invoice" | calendar icon "Fri" | Checkbox, Repeating. Note: "Added Send invoice · repeating" + Undo | top of Work (`09d-smart-add-3s`) |
| 1:1 with Priya every Tuesday | "1:1 with Priya" | "Tue" | Repeating | **Not in this week.** The screen jumped to "Week of Dec 7" with a dialog: "Added to next week / Tuesday had already gone by this week." with "OK" and "Back to This Week" (`10w0-11_with_Pri`) |
| Draft Q1 roadmap by Dec 11 | full text kept | none at first | Carry Over, plus an offer "Until Fri, Dec 11?" with "Set Date" (`10w20-Draft_Q1_roa`) | After Set: "Draft Q1 roadmap", green "Dec 11", below the invoice (`11w-z`) |
| Dentist Thursday | "Dentist" | clock icon "Thu" | One-Time ("Added Dentist · one-time") | first in Personal |
| Pay rent on the 1st of every month | full text kept | none | Carry Over, plus an offer "Fri, Jan 1, every month?" + Set (`10p1-Pay_rent_on_`) | After Set: "Pay rent", "Fri · monthly". It left this week: "Moved to the week of Dec 28 / A one-time task goes into the week of its date." (`11p1b-after-set`) |
| Renew domain every year on Jan 15 | full text kept | none | Carry Over, plus an offer "Fri, Jan 15, every year?" (`10p2-Renew_domain`) | After Set: "Renew domain", moved to "the week of Jan 11, 2027" |
| Call the bank tomorrow | "Call the bank" | clock "Thu" | One-Time | bottom of Personal (`10pz-list`) |

At my Quick Add pace I typed straight past the three offers. I deleted those tasks, re-added them and tapped Set (`11*`, `12*`). Rent and domain then vanished from this week entirely (`12z-final`). Simulator caveat: the Smart Add here is the simpler stand-in.

**Goal 3, the closest thing to Today: done with trouble (found on the first try, but it isn't Today).** It's the day-strip drop-down's "Dates" tab: "3 due this week, soonest first". It listed Dentist "Personal · tomorrow", Call the bank "Personal · tomorrow", and Send invoice "Work · Friday". The footer says "Checking one off here checks it off in its card. Tap a task to see it there." (`13a-dropdown-dates`). Other tabs:
- "Goals": "No goals left to meet".
- "One-Time": "2 One-Time tasks to do this week".
- "Carry Over": "1 carrying over until done", the roadmap "Work · until Fri, Dec 11" (`13b-*`).

What I expected and didn't get:
- a "Today" header and an "Overdue" section in red;
- next week's items (Priya on Tue Dec 8, the roadmap due Dec 11);
- rent and domain anywhere.

The strip itself is one button, so tapping "3" just opens the list. The logo button ("This Week") did nothing visible.

**Goal 4, check off from the list, then go to Priya: done with trouble.** Checking "Call the bank" in the Dates list worked at once. It was struck through as "Personal · checked off" and the header changed to "2 due this week" (`14a-checked-bank-in-dates`). Priya wasn't in any tab this week, so I couldn't get there "from there". My first try at › Next week while the drop-down was open didn't register. On the second try: › → "Week of Dec 7" → Dates read "3 due that week" with "1:1 with Priya · Work · Tuesday" → tapping it opened Work for that week (`15c-next-week-dates`, `15d-show-priya`). Back in this week, Personal showed "Mark Call the bank incomplete", so it really is checked (`15e-personal-card`, `14d-personal-card`).

**Goal 5, plants every Sunday, dentist a one-off: done easily.** Smart Add of "Water the plants Sunday" made a One-Time task on Sunday. In its options pill I tapped "Repeating". A "Weekly" badge appeared, with the hint "Comes back every Sunday, unchecked" (`16c-plants-repeating`). The dentist's options already showed One-Time / Thursday / "This week only" (`16e-dentist-options`). Clear wording.

**Goal 6, dentist to Friday, roadmap due today: done easily, and the order held.** The dentist's day chip opens the same options popover; I tapped "Friday" → Done. Order stayed Dentist / Call the bank / Water the plants (`18b-dentist-after`). The roadmap's date chip opens an "Until" calendar with a Date/Week switch, "Until Fri, Dec 11, then it's gone", "Repeat: Never" and "Remove date / Cancel / Set" (`18c-roadmap-date-chip`). I picked Dec 2 ("Until Wed, Dec 2, then it's gone"), then Set. It now shows a green "Today" and stayed under the invoice (`19b-roadmap-after-set`). The Dates list put it first as "Work · today" (`19c-dates-after-fixes`). The wording "then it's gone" worried me: in Todoist a date means due, not expires. The accessibility value said "expires today".

**Goal 7, rent and domain and when they come back: done with trouble.** This week shows nothing of either. Only the earlier dialog told me where they went. "Go to Week" (the calendar in the bar) is a month calendar with "Earlier", Cancel and Go, and it doesn't mark weeks that have tasks (`20a-go-to-week`). I paged › four times:
- **Week of Dec 28:** "Pay rent · Fri · monthly". Its date chip says "Fri, Jan 1, then every month", Repeat "Every Month" (`20d-dec28-personal`, `20e-rent-date`).
- **Week of Jan 11, 2027 (two more ›):** "Renew domain". Its chip says "Fri, Jan 15, then every year", Repeat "Every Year" (`20g-jan11-personal`, `20h-domain-date`).

The next date is there, but only once you reach that week. Confusing: both show "Task options: Checkbox, One-Time" and the One-Time pill even though they repeat monthly or yearly (`20f-rent-options`).

**Goal 8, take back a wrong check and a delete: done with trouble (not a Help case).**
- **Wrong check:** tapping the filled checkbox again ("Mark Send invoice incomplete") unchecked it in place (`22b-wrong-check`, `22c-unchecked`). There's no Undo toast, and none was needed.
- **Delete:** trash shows a toast, "Deleted “Dentist”" with "Undo" (`22e-deleted`). My test was too slow on the loaded Mac and the toast faded. Settings has no deleted list (`23a-settings`, `23b-settings-scrolled`). I re-checked at human pace: deleting "Water the plants" and tapping Undo at once brought it back in the same spot, still Repeating (`24a-after-undo`). I re-typed the dentist; it came back at the bottom (`24b-dentist-readded`).

**Goal 9, next Monday and Dec 28: done, with a serious surprise.**

What I expected before looking, as in Todoist: last Friday's invoice overdue in red and next Friday's queued; Priya on Tue Dec 8; the dentist overdue unless I'd marked it done; the roadmap overdue in red at the top.

What the app showed first on Monday was a "Last Week" sheet: "Last Week · Week of Nov 30", "1 done · 1 left behind", Call the bank ✓, and "Left Behind: Dentist" with a "Bring" button. The footer reads "One-Time tasks not done last week. Bring one to this week, carrying over until it's done." (`25a-monday-first-screen`).

Then:
- **Work:** Send invoice, 1:1 with Priya, Timesheet. These are fresh repeats. Last Friday's missed invoice is flagged nowhere.
- **Personal:** Water the plants only.
- **Dates:** "4 due this week, soonest first", with Priya "Work · tomorrow" first.
- **Carry Over:** **"Nothing carrying over"** (`25d`–`25g`).

**The roadmap, a Carry Over task I never finished, is gone.** It isn't in Work, Carry Over, Left Behind or Dates. Paging back to Week of Nov 30 shows it still unchecked ("Draft Q1 roadmap · Wed") on a read-only page (`27a-last-week-work`).

Dec 28: no roll-up. Personal shows "Pay rent · Fri · monthly". Dates lists "Pay rent · Personal · Friday · every month" (`26b-dec28-personal`, `26c-dec28-dates`). Rent is where I'd expect.

**Goal 10, taps for a weekly Friday task: done easily.** Three taps plus typing: open the card (1), "Add Task" (2), type "Timesheet every Friday", tap the sparkle (3). It made "Added Timesheet · repeating", Fri (`21f-timesheet-smart-add`). Todoist's Quick Add is two taps (+, then send). The extra step is the Smart Add tap, because Return doesn't parse. The manual route (options pill → Repeating → F → Done) is about six taps.

**End of day one** (`24c-end-of-day-all-open`): a tidy week. Work has Send invoice (Fri, repeating), Draft Q1 roadmap (Today), Timesheet (Fri). Personal has the checked bank call, plants (Sun) and the dentist (Fri).

### 3. Translation table
| Todoist | Tasquel |
|---|---|
| Quick Add, natural language on Return | "Add Task" field + the sparkle "Smart Add" button. Return adds the text word for word. Monthly, yearly and "by" dates come as an offer chip you must tap |
| Inbox | missing (you add inside a card) |
| Projects | categories (cards), "Add Category" |
| Today | partly: the Dates tab, but it covers the whole week, "soonest first", with no Today header |
| Upcoming | that week only. Next week only by paging ›. Nothing further out |
| Overdue in red | missing. Unfinished One-Time tasks go to the Monday "Last Week" sheet. Repeats and dated Carry Over tasks aren't flagged |
| Reschedule (one tap) | "Bring" in the roll-up (One-Time only), or the day chip / date chip |
| Recurring every Friday / Tuesday | Repeating + day; Smart Add handles it |
| Every 1st / every year | the date chip's Repeat "Every Month" / "Every Year", shown as "Fri · monthly". The task lives in its date's week |
| Next date of a recurring task | shown only in that task's own week ("then every month") |
| Due date / deadline | none. The date is "Until … then it's gone", i.e. an expiry |
| Priority order by drag | ≡ handles and "Pin … to the top" in card edit mode (not tested). Order held through day changes |
| Complete / un-complete | checkbox / tap again |
| Delete + undo | trash in edit mode + an "Undo" toast. No deleted list |
| Sub-tasks | "+" per row (not tested) |
| Reminders | Settings, "Expiration Reminders" (9 AM the day before; seen, not tested) |
| Swipe gestures on a row | none. A swipe changes week |
| Search, labels, filters | not seen |

### 4. What I'd miss from Todoist (ranked)
1. **Overdue that never disappears**: *dealbreaker.* My roadmap vanished on Monday without a word, and the missed invoice wasn't flagged. A work deadline can't silently expire.
2. **Upcoming beyond this week**: *annoying, close to dealbreaker.* Rent and the domain are invisible until their week, and Priya was invisible on Wednesday.
3. **Quick Add that parses on Return**: *annoying.* It's an extra tap, plus a second tap on the offer for monthly, yearly and "by" dates.
4. **A real Today section with an Overdue header**: *annoying.*
5. **One-tap Reschedule for any missed task**: *annoying.* "Bring" covers One-Time tasks only.
6. **Swipe to complete or schedule**: *nice to have.*
7. **Inbox**: *nice to have.*

### 5. What Tasquel gives me that Todoist doesn't (ranked)
1. **The Monday "Last Week" sheet with "Bring"**: a real weekly review I'd value.
2. **A clean week every Monday,** with each task saying plainly what happens after the week ("Comes back every Sunday, unchecked", "This week only").
3. **Smart Add that tells you what it did** ("Added to next week / Tuesday had already gone by this week", "Moved to the week of Dec 28") and asks before guessing ("Fri, Jan 1, every month?"), plus Undo.
4. **The week board of cards** with progress at a glance.
5. **The Undo toast on delete.**

Honestly, beyond item 1 it's modest for me.

### 6. Ideas for the next update (design only)
- **A dated, unfinished task should never just vanish.** List it in the roll-up's Left Behind, or let the date mean "due" (keep carrying, show it red) versus "expires". Ties to 4.1 and goal 9.
- **Show missed repeats in the roll-up** ("Send invoice, not checked Fri Dec 4") with a "Do this week" button. Ties to 4.1 and 4.5.
- **Add a "Coming Up" part to the Dates tab** for dated or next-week items (Priya Tue Dec 8, roadmap Dec 11, rent Jan 1, domain Jan 15), and mark weeks with tasks in "Go to Week". Ties to 4.2 and goals 4 and 7.
- **Put "Today" and "Overdue" headers in the Dates tab.** Ties to 4.4 and goal 3.
- **Let Return run Smart Add** when the text has date words (or offer a setting), and apply clear offers automatically. Ties to 4.3 and goals 2 and 10.
- **Fix the options pill for tasks that repeat by date:** show "Monthly" or "Yearly", not "One-Time". Ties to goal 7.
- **Make a swipe on a task row complete or reschedule it,** not change the week. Ties to 4.6 and `06b`.

### 7. Anything that looked broken or wrong
- **The roadmap expired although it was Carry Over** (`19c`, `25g`, `27a`). The Carry Over tab called it "carrying over until done" while the date said "then it's gone". The roll-up didn't list it either. High confidence it's the app (behavior or wording), not my test.
- **Rent and domain show "Task options: Checkbox, One-Time"** while repeating monthly or yearly (`20f`). High confidence; wording.
- **A tap on the "Complete Send invoice" checkbox opened the name for editing** (`21a-wrong-check`). The next tap, on trash, then only ended that edit, so the delete didn't happen. A retry 1.5 s after opening the card checked it correctly (`22b`). Low confidence it's the app: probably my tap landing while the card was still opening.
- **The Dates list kept showing the checked bank call (struck through) while the header already said "2 due this week"** (`14a`). Minor; probably intended.
- **Two buttons share the label "Back to This Week"** (the dialog's and the house button), which made my test's tap ambiguous. High confidence; accessibility labels.
- **"Next week" didn't respond while the day drop-down was open** (`14b`). Medium confidence; it may just be the drop-down's dimming taking the tap.
- **The missed delete toast** was my slow test on an overloaded Mac (load ~137–287), not the app.

### 8. Verdict
I wouldn't switch. I might keep Tasquel for personal weekly routines (plants, errands), because the Monday review and the clear week are nice. My test question was "Can I see what's due today and this week across everything, and do repeating things come back on their own?" The answers: this week, yes, in the Dates tab. Repeats, yes. But nothing beyond the week, and nothing overdue. After a week I'd be back in Todoist for work. What sends me back is the roadmap disappearing on Monday and the missed invoice going unflagged.

### 9. Test file
`/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-22-days/Marcus/project/TasquelUITests/SwitcherTests.swift`

It has tests `test01`–`test27`. The run helper is `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-22-days/Marcus/run.sh`. I changed no app code and left nothing running in the background.
