# Switcher study: Dana (Todoist → Tasquel), dates in her own words

Evidence folder (screenshots `<name>.png` plus trees `<name>.txt`): `<scratchpad>/switcher-study-2026-11-23-dates/Dana/shots/`

The simulator used the rules-only Smart Add stand-in (`-smartAddRules`). A phone with Apple Intelligence may understand more phrases than this table shows. I took about 90 minutes over 27 runs. Two runs were slowed by machine load (load average 200–295), and test20 timed out from that load, not from the app.

## 1. First impressions (first minute)
- Tour page 1 said: "Welcome to Tasquel · Your weekly task planner that keeps you on track · … For each task, you choose what happens when the week ends: it stays behind, it carries over if it's unfinished, or it comes back every week." I tapped Skip at once (00-first-launch).
- The main screen (01a-main) shows "Week of Nov 30", a day strip (30 1 **2nd** 3 4 5 6 ⌄), and five cards: Errands, Work, Fitness, Study, Appointments. Each card says "No tasks yet · Tap to add". The bottom bar has a gear, ‹ 📅 ›, and Edit.
- My first read: "A weekly board, not a to-do list. The cards are like Todoist projects. But there's no Inbox, no Today, no Upcoming, and no big + to add a task from anywhere. The week is the unit here, not the date. I'm not sure where my dates are supposed to live."
- Familiar: projects map to cards, and checkboxes. Foreign: the week is the container, there's no global quick add, and the mode words ("Carry Over", "One-Time") come before any due date.

## 2. Phrase table
How I added them: **SA** means the sparkles "Smart Add" button. It appears inside a card's "Add Task" row only once you start typing. **Return** means the keyboard's return key only. Today was Wed Dec 2. Every task is a Checkbox unless noted.

| # | What I typed | How | What I meant | What Tasquel made of it | Right? | Evidence |
|---|---|---|---|---|---|---|
| 1 | Board deck due next Fri | SA (Work) | Fri Dec 11 | "Board deck", Carry Over, green chip "Dec 11", in this week carrying until then. Note: "Added Board deck · carry over · until Fri, Dec 11" | yes | 07a-phrase1-smart-tapped |
| 2 | Call donor tmrw 3pm | SA | Thu Dec 3, 3 pm | "Call donor tmrw 3pm" (name unchanged), Carry Over, no date. Note: "Added Call donor tmrw 3pm · carry over" | no | 08a-p2-call-donor |
| 3 | Budget review every other Tuesday | SA | every 2 weeks on Tue | "Budget review every other Tuesday", **One-Time**, day "Tue", put in **next week**. Note: "…· one-time · here, as Tuesday had gone by". A pop-up said "Added to next week / Tuesday had already gone by this week." [OK] [Back to This Week]. The app jumped to Week of Dec 7 and the keyboard closed. | partly (day only, no repeat, words left in the name) | 08b-p3-budget-review |
| 4 | Submit grant Dec 15 | SA | Tue Dec 15 | "Submit grant Dec 15", Carry Over, no date. Note: "Added Submit grant Dec 15 · carry over". Offer: "Until Tue, Dec 15? [Set Date]", which was **gone after my next add** | partly (offer only) | 09a-p4-submit-grant, 09b-p6-payroll |
| 5 | Renew insurance in 3 weeks | SA (Home) | Wed Dec 23 | "Renew insurance", Carry Over, chip "Dec 23". Note: "…· carry over · until Wed, Dec 23" | yes | 10c-p5-renew-insurance |
| 6 | Payroll every 2nd Friday | SA | every other Friday | "**Payroll every 2nd**", One-Time, day "Fri" (this week). Note: "Added Payroll every 2nd · one-time" | no (no repeat, broken name) | 09b-p6-payroll |
| 7 | Quarterly report end of month | SA | Thu Dec 31 | name unchanged, Carry Over, no date | no | 09c-p7-quarterly |
| 8 | Follow up with Sam in a few days | SA | about Sat Dec 5 (not sure Todoist parses this either) | name unchanged, Carry Over, no date | no | 09d-p8-follow-up-sam |
| 9 | Inbox zero every weekday | SA | every Mon–Fri | "Inbox zero", **Goal, Repeating**, a "0/5" bar with − / +1. Note: "Added Inbox zero · repeating goal of 5" | partly (a clever reading, but it isn't tied to the days) | 09e-p9-inbox-zero |
| 10 | Dentist 12/9 at 2 | SA (Home) | Wed Dec 9, 2 pm | name unchanged, Carry Over, no date. Offer: "Until Wed, Dec 9? [Set Date]", gone after the next add | partly | 10d-p10-dentist |
| 11 | Expense report eow (own) | SA (Work) | Fri Dec 4 | name unchanged, Carry Over, no date | no | 10a-own1-expense-eow |
| 12 | Prep agenda for mon mtg (own) | SA | Mon Dec 7 | name unchanged, Carry Over, no date | no | 10b-own2-agenda-mon |
| 13 | Book flights nxt wk (own) | SA (Home) | next week | name unchanged, Carry Over, no date | no | 10e-own3-flights-nxt-wk |
| 14 | Pick up dry cleaning sat (own) | SA | Sat Dec 5 | name unchanged, Carry Over, no day | no | 10f-own4-dry-cleaning-sat |
| 15 | Pay Amex on the 20th (own) | SA | Sun Dec 20 | name unchanged, Carry Over, no date | no | 10g-own5-amex-20th |
| 16 | Plan offsite next week (goal 3) | SA (Work) | dated Mon Dec 7 | "Plan offsite", Carry Over, chip "**Dec 13**" (a Sunday), in this week. Note: "…· carry over · until the week of Dec 7 ends" | partly | 11a-g3-next-week |
| 17 | Plan offsite next Monday (goal 3) | SA | Mon Dec 7 | "Plan offsite", Carry Over, chip "Dec 7". Note: "…· until Mon, Dec 7 · already in this card". Both rows tagged "Duplicate" | yes (date) | 11b-g3-next-monday |
| 18 | Send board packet Thu (goal 4) | **Return** | Thu Dec 3 | "Send board packet Thu", Carry Over (the default), no date, no note | no | 11c-g4-typed, 11d-g4-return |
| 19 | Grant report due Friday (goal 9) | SA | Fri Dec 4, a deadline | "Grant report", **One-Time**, day "Fri". Note: "Added Grant report · one-time". On Dec 7 it was "left behind" | partly | 21d-g9-due-friday, 23a-launch |
| 20 | Call board chair Thu (goal 9) | SA | Thu Dec 3 | name unchanged, Carry Over, no day | no | 21e-g9-thu |

**Tally:** 3 fully right, 7 partly, 10 wrong.

**What it understood:**
- full weekday names ("Tuesday", "Friday")
- "next Fri", "next Monday", "next week"
- "in 3 weeks"
- "every weekday", but as a goal of 5

**What it did not understand:**
- "tmrw"
- any time ("3pm", "at 2")
- "Dec 15" and "12/9" (offered only, never set)
- "end of month", "in a few days"
- "eow", "nxt wk"
- short day names ("mon", "sat", "Thu")
- "the 20th"
- "every other", "every 2nd"

Words it didn't understand stay in the name, so I had to rename 12 tasks.

## 3. "Next week"
- **"Plan offsite next week"**: I wrote my expectation down before typing: **(d)**, a task dated Monday Dec 7, which is what I believe Todoist does with "next week" (not 100% sure). What happened was **(c)**: it carries over in this week "until the week of Dec 7 ends", with a green "Dec 13" chip. For a planning task that's actually sensible, it stays in front of me. But a "Dec 13" (Sunday) chip reads like a due date I never gave. I'd want it labelled "next week" or "by Sun Dec 13".
- **"Plan offsite next Monday"**: expectation **(d)**, a task dated Mon Dec 7. What happened: it was dated Dec 7, but it sits in this week from today. Todoist would keep it out of sight in Upcoming until Monday. The "Duplicate" tag on both rows is genuinely helpful.

## 4. Per goal
- **G1 Structure: done easily.** Work already existed. For Home: Edit → + "Add Category" → "Create New Category" → typed "Home" → "Add Category". The confirmation read "Added Home · add another, or tap ✓". About 6 taps. Tapping Edit closed the Work card I had open. Evidence: 02a-add-category-sheet, 03b-home-typed, 04a-home-added, 05a-main-with-home.
- **G2 Add my week: done with trouble.** There's no global add, so you open a card and tap "Add Task" first. The sparkles button only appears after you type, and nothing on screen mentions it beforehand (06a-phrase1-typed). Only 3 of the 15 goal-2 phrases came out fully right.
- **G3: see section 3.**
- **G4 Return: not possible.** Return adds exactly what was typed: no date, no note, no offer of Smart Add (11d-g4-return). Help later confirmed: "Return adds exactly what you typed."
- **G5 Fix: done with trouble.**
  - What I looked for first: tapping the task, as in Todoist. A tap on the name only renames it inline (12a-tap-name). Dates live behind the small mode pill at the right of the row (checkbox + arrow icons). That popover has TYPE, AFTER THIS WEEK and DAY rows, plus a 📅 "Add a date" button (12c-options, 13b-add-a-date).
  - Tap counts, not counting renames (each rename = tap name, erase, Return):
    - setting a weekday: pill, day, Done = 3 taps (Call donor, Sam, Expense report, Send board packet, dry cleaning)
    - setting a date: pill, 📅, day, "Set", Done = 5 taps (Submit grant, Quarterly report, Prep agenda, Dentist, Amex)
    - setting a week: pill, 📅, "Week" tab, "Week of December 7", Set, Done = 6 taps (Book flights, 19f-flights-week-picker)
  - Times: not possible; there's no time field. I put "2pm" in the Dentist's name instead.
  - **Every other week: not possible.**
    - Try 1: the date picker's Repeat menu only offers Never / Every Month / Every Year (14e-payroll-repeat-menu).
    - Try 2: Repeating → Friday gives "Comes back every Friday, unchecked" (15a-payroll-repeating).
    - Try 3: I tapped the "⟲ Weekly" pill hoping for an interval menu. It **silently switched Payroll out of Repeating** (17a-payroll-weekly-menu).
  - **Deleting the duplicate took 3 tries:**
    - a swipe left on the row changed the week instead (17c-offsite-swiped)
    - a long-press did nothing (17d-offsite-longpress)
    - the card's pencil "Edit Work" shows 🗑 per task, and that worked with no confirmation (18g-edit-work, 19a-deleted-offsite)
- **G6 See my week: done easily once found.** Tapping the day strip drops a list: "7 due this week, soonest first", with "Work · tomorrow" etc. It has tabs Dates / Goals / One-Time / Carry Over (21g-week-strip-tapped). For next week: › then the strip, which showed "11 due that week" (22e-next-week-strip). Every fixed task sat on the day I meant. Two problems:
  - Nothing shows dates beyond next week together (Dec 15, 20, 23); you go week by week.
  - Next week's list repeats this week's undated carry-overs ("Call donor · Thursday" again), which looks like a second call.
- **G7 Mistake: done easily.** Tapping the green date chip opens the picker straight away. Moving Submit grant to 16 by mistake and back to 15 took 3 taps each way (18a-grant-chip-tapped, 18b/18c). To remove a date: pill → "Any day" → Done (3 taps, Quarterly report, 18e-quarterly-any), or chip → "Remove date" (2 taps). The vocabulary drifts: "Until", "Pick the task's last day", "expires in 9 days", "Change expiration of Board deck", "ran out Dec 11". None of it says "due".
- **G8 Coming back.**
  - **Dec 3:** the strip list showed Call donor and Send board packet as "Work · today", as expected (22a-launch, 22c-week-strip).
  - **Dec 7:** a "Last Week" sheet opened by itself: "Last Week · Week of Nov 30 · 0 done · 15 carried over · 1 left behind". Under Left Behind was "Grant report" with [Bring] and the note "Not done last week, and not in this one: One-Time tasks, and tasks whose date ran out…" (23a-launch).
    - Next Friday: Board deck shows "Fri" and "Work · Friday".
    - In 3 weeks: Renew insurance, Dec 23, in Home.
    - End of month: now undated, because I took that date off in G7.
    - Evidence: 23c-week-strip, 23d-work, 23e-home.
  - **Dec 16:** the Last Week sheet showed "0 done · 9 carried over · 6 left behind", with Board deck "ran out Dec 11", Prep agenda "ran out Dec 7", and Budget review, each with Bring (24a-launch). **Submit grant (dated Dec 15, yesterday) was gone from everywhere:**
    - not in the Work card ("0 of 8")
    - not in the Last Week sheet
    - not in the Dates list
    - only visible by going back to Week of Dec 7 (24d-work, 24f-week-strip, 25b-work-bottom, 25c-previous-week)

    My reaction: "In Todoist a missed deadline turns red and stays in Today until I deal with it. Here the date is when it *disappears*."
- **G9 Speed: done, but slower than Todoist.**
  - Tasquel, "X due Friday": tap the card, tap Add Task, type, tap sparkles = 3 taps, and it becomes One-Time.
  - With "Fri" or "Thu" it isn't understood, which adds rename plus pill/day/Done: about 8 taps.
  - Todoist: + , type, Enter = 2 taps.
- **Help: opened once**, after three failed tries at "every other week". Settings ▸ "How to Use Tasquel" ▸ Q&A. My first tap hit the "Help" header, which isn't tappable. It **partly answered**:
  - "Repeating means every week", so biweekly isn't possible.
  - "A date is a task's last day … the day after, it's gone … Last Week lists it as ran out, with Bring."
  - "by Dec 12" or "due 12/12" makes a date. I'd never have guessed that a bare "Dec 15" only gets offered.
  - Evidence: 27a-how-to-use, 27b-how-to-use-scrolled.

## 5. Translation table
| Todoist | Tasquel |
|---|---|
| Quick Add with natural language | Smart Add sparkles in each card's add row; weak on abbreviations, numbers and times |
| Enter to save with a date | Return saves the plain text only |
| Inbox | missing (you pick a card first) |
| Projects | categories / cards |
| Due date | "Until" date = last day / expiry (green chip), or a weekday (clock icon) |
| Due time | missing |
| Reminders | Settings "Expiration Reminders": 9 AM the day before a task's date |
| Today | the day-strip drop-down "Dates" list ("today / tomorrow") |
| Upcoming | missing beyond the viewed week (go › week by week) |
| Overdue | missing; it becomes "ran out", hidden until the next week's "Last Week › Left Behind › Bring" |
| Every day / every weekday | Repeating (weekly on a day), or a Goal "n times a week" |
| Every other week / every 2nd X | missing |
| Every month / every year | Repeat menu in the date picker |
| Reschedule | tap the date chip |
| Remove date | "Remove date" or "Any day" |
| Sub-tasks | + "Add sub-task" per row |
| Undo after quick add | "Undo Smart Add" |
| Labels / priorities | not seen |

## 6. What I'd miss from Todoist (ranked)
1. **Quick Add that understands my shorthand and sets the date on Enter.** Dealbreaker. It's my whole habit: tmrw, mon, Thu, 12/9, Dec 15, eow, nxt wk, "the 20th". Some of my own shorthand (eow, nxt wk, "a few days") I'm not sure Todoist catches either.
2. **Overdue that stays in front of me.** Dealbreaker. Submit grant vanished the day after its date.
3. **Times** ("3pm", "at 2"). Annoying.
4. **Every other week** (budget review, payroll). Annoying; these are core work items.
5. **Upcoming across weeks.** Annoying.
6. **Add from anywhere, or an Inbox.** Annoying.
7. **Unparsed words cleaned out of names.** Nice to have.

## 7. What Tasquel gives me that Todoist doesn't (ranked)
1. **The "Last Week" review** (Done / Carried Over / Left Behind, plus Bring). It's a real weekly review I currently do by hand.
2. **Weekly goals** ("Inbox zero 0/5", +1).
3. **Carry Over by default.** Undated work follows me without overdue guilt.
4. **Duplicate detection** ("Duplicate", "already in this card").
5. **The "Until …? Set Date" offer** when it isn't sure, and **Undo Smart Add**.

Honestly, for someone who lives by dates, that's modest.

## 8. Ideas for the next update
1. Return should do what Smart Add does when the text has date words, or at least hint at it (G4, row 18).
2. Understand abbreviations and numeric dates directly: tmrw, mon/thu/sat, eow, nxt wk, eom/end of month, "the 20th", 12/9, Dec 15. Today a bare date only gets offered; it should just set it (rows 2, 4, 10–15, 20).
3. Highlight the understood words live in the field, so I can see the date before committing (all rows).
4. Keep the "Set Date" offer until I act on it or dismiss it (rows 4, 10).
5. Every N weeks repeats, and make the "Weekly" pill a menu instead of an on/off switch (rows 3, 6, G5).
6. A passed date should stay visible this week as late, in red, in the card and on top of the Dates list. Help even says "late ones on top" (G8, Dec 16).
7. "due Friday" should make a carry-over deadline, not One-Time (row 19).
8. Keep a time, even as plain text (rows 2, 10).
9. A "Coming up" list beyond next week (G6, G8).
10. One word for the date. Pick "due" or "last day", and drop the mix of "expires", "expiration" and "ran out" (G7).
11. A global + that asks which card, or defaults to the last one used (G9).

## 9. Anything that looked broken or wrong
1. **A dated task vanishes the day after its date, mid-week.** Submit grant, dated Dec 15, was missing on Dec 16 from the Work card, the Dates list and the Last Week sheet (24d, 24f, 24a, 25b; still there in 25c, last week's view). This is certainly the app, not my test code. Help says "the day after, it's gone", so it may be intended. But Help also says the Dates list shows "late ones on top", and nothing tells the user until next week's roll-up.
2. **Wrong "expires today" in a past week.** Viewing Week of Dec 7 on Dec 16, the VoiceOver values of Board deck, Submit grant, Prep agenda and Plan offsite all read "expires today", though their dates were Dec 11, 15, 7 and 7 (25c-previous-week.txt). Fairly sure this is the app; it only affects VoiceOver.
3. **The "⟲ Weekly" pill** in the options popover is exposed as a StaticText, not a button. Tapping it turned Payroll from Repeating to Carry Over with no menu (17a). Fairly sure; it may be a deliberate toggle, but it looks like a menu.
4. **Weekday words make One-Time tasks, dates make Carry Over.** Budget review, Payroll and Grant report got One-Time; Grant report then got left behind (21d, 23a). This is design, not a bug.
5. **Words half-eaten from names.** "Payroll every 2nd Friday" became "Payroll every 2nd" (09b). Sure.
6. **Swipe left on a task row changes the week** instead of offering delete (17c). That's the app's gesture, but it's surprising.
7. **Next week's Dates list repeats this week's weekday carry-overs** (22e). Design, but confusing.
8. **Minor:** the "Added to next week" pop-up jumps weeks and drops the keyboard mid-entry (08b), and Edit closes the open card (01c).

My own test code: test08's "no add field" lines were my helper not handling that pop-up; I fixed it in later runs.

## 10. Verdict
- **Would I switch?** No.
- **Would I still be using it after a week?** Only for a weekly routine card with goals.
- **What would send me back:** it doesn't understand dates the way Quick Add does, and Return ignores them. It took 12 renames and roughly 50 taps to fix my first day. And a deadline I missed simply vanished.
- **What would make me reconsider:** shorthand parsing on Return, late tasks that stay visible, and biweekly repeats. The Last Week review and goals are nice, but they don't make up for that.

## 11. Test file
`<scratchpad>/switcher-study-2026-11-23-dates/Dana/project/TasquelUITests/SwitcherTests.swift` (tests test00–test27)
