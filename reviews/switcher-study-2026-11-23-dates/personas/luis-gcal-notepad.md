# Switcher study: Luis (Google Calendar and pocket notepad), dates and days

**Main caveat:** the simulator ran the simpler stand-in for Apple Intelligence. Help says that with Apple Intelligence on, "Call the bank on Friday" becomes "a task for this week only". So the missed weekdays below may work better on a real phone. Everything here is what this build did in the simulator.

**Other caveat:** the Mac was overloaded (load average 108 to 213). Runs were slow and two tests hit the 5-minute limit. The session took about 2 hours, not 60 minutes.

## 1. First impressions (first minute)
- **The tour** (5 pages, swiped through fast): "Welcome to Tasquel / Your weekly task planner that keeps you on track"; type it "in your own words, like 'Gym 3x per week', and tap the sparkles"; "You Decide What Happens Next"; "Organized by Category"; "Your Calendar, Alongside". The last page's button is "Let's Go!" (`00-first-launch`, `01a-tour-1…5`).
- **Main screen** (`01c-edit-mode`): "Week of Nov 30", a row of day bubbles (30, 1, **2nd**, 3, 4, 5, 6) and five cards (Errands, Work, Fitness, Study, Appointments), each saying "No tasks yet · Tap to add".
- **What Luis thought:** "It's my notepad with tabs, one page a week, not a calendar. The day numbers look like a calendar, but there's no Thursday column to drop a job into, and no + on the main screen."
- **Familiar:** a page per week, tick-off circles, separate lists.
- **Foreign:** One-Time / Carry Over / Repeating, no times, no day grid.

## 2. Phrase table
All rows were added in Jobs or Shop in the week of Nov 30, with Smart Add (the sparkles button beside the field) unless the row says Return. The default for new tasks was "Checkbox, Carry Over". Every Smart Add showed a note, "Added <name> · carry over", with Undo.

| Typed | How | Meant | What Tasquel made of it | Right? | Evidence |
|---|---|---|---|---|---|
| mow smith yd thurs | Smart Add | Thu Dec 3 | "mow smith yd thurs", Checkbox · Carry Over, no day | no (day missed) | 04c-after-sparkles |
| invoice 12/5 | Smart Add | on Sat Dec 5 | "invoice 12/5", Carry Over. Note "Until Sat, Dec 5?" with a [Set Date] button. After Set Date: name "invoice", green "Sat" chip, part-filled ring ("expires in 3 days"). Date panel says "Until Sat, Dec 5, then it's gone". On Dec 7 it had left Jobs and sat in Last Week ▸ Left Behind as "ran out Dec 5" with [Bring]. | partly (a last day, not a do-on day) | 10b-invoice, 10b-invoice-accepted, 15g, 17a |
| order 40 bags mulch wed | Smart Add | Wed Dec 2 (today) | "order 40 bags mulch wed", Carry Over, no day. "40" left alone. | partly | 05e-mulch |
| est 22 oak st fri | Smart Add | Fri Dec 4 | name kept, Carry Over, no day. "22" left alone. | no | 10c-est-oak |
| call supplier mon am | Smart Add | Mon Dec 7, morning | name kept, Carry Over, no day or time | no | 10e-call-supplier |
| fix trailer light this wknd | Smart Add | Sat/Sun Dec 5–6 | name kept, Carry Over, no day | no | 11b-trailer |
| pay crew fri | Return (tried twice) | Fri Dec 4 | exactly as typed, Checkbox · Carry Over, no day, no note | no | 10d-pay-crew-return, 06f |
| aeration jobs 2wks | Smart Add | within 2 weeks | name kept, Carry Over, no date | partly | 10f-aeration |
| renew truck reg by 12/31 | Smart Add | by Dec 31 | offer button "Set date to Thursday, December 31". Accepted: "renew truck reg" with a "Dec 31" chip, "expires in 29 days" | yes | 11c-truck-reg-accepted |
| henderson job 3 days | Smart Add | a 3-day job | "Henderson job 3 days" (capital H), Carry Over. Not turned into a count. | partly (no way to span days) | 10g-henderson |
| leaf cleanup sat 8am | Smart Add | Sat Dec 5, 8am | name kept, Carry Over, no day, time ignored | no | 10h-leaf |
| bid on park contract by the 15th | Smart Add | by Tue Dec 15 | name kept, Carry Over, no date, no offer | no | 10i-bid |
| pick up 3 yds topsoil (own) | Smart Add | one pickup of 3 yards | "Pick up topsoil", a **Goal** reading "0/3 yds" with −/+1 buttons. Note "…carry over goal of 3 yds" | no | 11d-topsoil, 11e-roundup |
| 2 gal roundup + 50:1 oil (own) | Smart Add | a shopping item | kept as typed, Checkbox · Carry Over | yes | 11e-roundup |
| edging 114 maple 60 ft (own) | Smart Add | a job at 114 Maple | kept as typed, Checkbox · Carry Over | yes | 12a-edging |
| seed 5000 sqft lot 7 tues (own) | Smart Add | lot 7, Tue Dec 8 | "Seed 5000 sift lot", a **Goal** reading "0/7 tues". Note "…carry over goal of 7 tues". "sqft" became "sift", probably simulator autocorrect. | no | 12b-seed |
| start johnson patio next week | Smart Add | see section 3 | "start Johnson patio", Carry Over, green "Dec 13" chip. Note "· until the week of Dec 7 ends". Stays in **this** week. | partly | 12c-next-week |
| start johnson patio next monday | Smart Add | see section 3 | "start Johnson patio", Carry Over, "Dec 7" chip. Note "· until Mon, Dec 7 · already in this card". Both rows marked "Duplicate". | partly | 12d-next-monday |
| mow patel every thurs | Smart Add | every Thursday | "Mow Patel", Checkbox · **Repeating**, "Thu" chip. Note "Added Mow Patel · repeating" | yes | 12e-patel |
| check irrigation every other mon | Smart Add | every other Monday | name kept, Carry Over, no day | no | 12f-irrigation |

## 3. "Next week"
I wrote these expectations before typing.
- **"next week":** I expected **(a)**, a task in next week, any day.
  - **What happened:** **(c)**. It stays in this week with a "Dec 13" deadline: "until the week of Dec 7 ends".
  - **How I feel:** I can't start the patio this week, so it's clutter now. At least it won't get lost.
- **"next monday":** I expected **(d)**, a task in next week's card dated Mon Dec 7, showing "Mon".
  - **What happened:** it sits in this week, "until Mon, Dec 7". On Dec 7 the Dates list showed it as "today" (18e), which was right.
  - **The problem:** on Dec 11 it had dropped off the Jobs card (0 of 12), because its date ran out while it was still unchecked. If rain had pushed the patio back, it would have quietly gone.
- **What I'd want:** put it in next week (on Monday for "next monday"). If it isn't done, flag it late; don't drop it.

## 4. Per goal
1. **Jobs and Shop categories: done easily** (02a-jobs-typed, 02a-jobs-after, 02c-main).
   - Path: Edit ▸ Add Category ▸ "Create New Category" ▸ type into "Category name" ▸ Return. That's 4 taps plus typing.
   - It confirms "Added Jobs · add another, or tap ✓". The sheet also has a "Just this week" switch. Both got a folder icon.
2. **Adding the week: done with trouble.** Only 3 of the 20 phrases came out right (truck reg, Mow Patel, roundup/edging).
   - Days in words (thurs, fri, sat, mon, wknd, the 15th, 2wks, every other) were never picked up.
   - Numeric dates (12/5, 12/31) got a Set Date offer.
   - The quickest way in is Return, which "adds exactly what you typed".
   - My first try landed in the wrong week: I swiped left on a row to delete it, the week flipped to "Week of Dec 7", and I typed 8 tasks there without noticing (06b, 06d–06k). I deleted those and redid them in this week (09a, 10*).
3. **"Next week": done, not what I expected** (section 3).
4. **Repeats: half right.** Patel came out right. Irrigation became carry-over (12e, 12f).
5. **Fixing what's wrong: done easily once found.**
   - What I tried first was swiping left on the row, which flipped the week (06b).
   - Then I found the round "Task options: Checkbox, Carry Over" button. Its panel has TYPE, AFTER THIS WEEK, and a DAY row (Any M T W T F S S plus a calendar icon), with the hint "Moves to next week if unfinished".
   - **Day this week:** options ▸ day ▸ Done = **3 taps**. Used for mow smith Thu, est Fri, pay crew Fri, leaf Sat (13a–13d).
   - **Date beyond this week:** options ▸ calendar ▸ day ▸ Set ▸ Done = **5 taps**. The calendar is titled "Until… Pick the task's last day". Used for bid Dec 15 ("Carries over until Tue, Dec 15") and call supplier Dec 7 (14a-bid-set, 14d).
   - **Irrigation:** options ▸ Repeating ▸ M ▸ Done gives "Comes back every Monday, unchecked" (14c). **Every other week: not found.** A "Weekly" button sits above the day row and may hold it, but my test never opened it.
   - **Not fixed:** topsoil, seed, mulch, trailer.
6. **Seeing the week: done easily.**
   - Tapping the day row at the top opens a drop-down with Dates / Goals / One-Time / Carry Over. Dates shows "6 due this week, soonest first", each with card and day ("Jobs · tomorrow", "Friday", "Saturday") (15b).
   - Next week: › at the bottom, then the same list (18e). There's no column per day, but the list is close enough.
   - Bid (Dec 15) and truck reg (Dec 31) aren't in the list until their week, which is right.
7. **A mistake: done easily.**
   - Set est to Saturday, then back to Friday: 3 taps each (15e, 15f).
   - Took the date off one Johnson patio: tapped its date chip ▸ "✕ Date". Two taps (15g, 16f).
8. **Coming back.**
   - **Fri Dec 4:** nothing opened. Smith showed an orange "Thu · late". Tapping that chip opens the options panel: Saturday ▸ Done, **3 taps** (16b, 16d). The Dates list shows "Mow Patel · Thursday · late" first, then est and pay crew as "today" (16e).
   - **Mon Dec 7:** a **"Last Week"** sheet opened by itself: "0 done · 17 carried over · 1 left behind". Under Left Behind: "invoice – ran out Dec 5 [Bring]", with the text "Not done last week, and not in this one: One-Time tasks, and tasks whose date ran out…" (17a).
     - My test closed the sheet without tapping Bring. It didn't come back on the next launch. A "Last Week" button at the bottom of the Dates list reopens it.
     - This week's list: call supplier, Johnson patio and irrigation "today"; Patel Thursday; est and pay crew Friday; smith and leaf Saturday (18e).
     - Last week's unfinished Friday/Saturday jobs show up on **this** week's Friday/Saturday, with no sign they're a week late.
     - Aeration: in Jobs with no date (18g). Truck reg: in Shop with the Dec 31 chip (18a).
   - **Fri Dec 11 (today):** est 22 oak st and pay crew are today. Irrigation is "Monday · late", Patel "Thursday · late" (18j). Call supplier and Johnson patio (Dec 7) were gone from Jobs.
9. **Speed** (section 5 and below).
   - **"Job on a day" in Tasquel:** open card, Add Task, type, sparkles, then options ▸ day ▸ Done. That's 6 taps, or 4 once the field is open.
   - **Google Calendar:** about 5 taps (+, title, date, day, Save), from what I remember; not checked.
   - **Notepad:** 0 taps.
   - With Return in Tasquel: type, Return, 3 taps to fix the day.

**Help:** I opened it once, late in the session rather than after one or two failures as the brief asked. Path: Settings ▸ "How to Use Tasquel" ▸ Tasks tab.
- **Partly answered:** it explains that the sparkles need Apple Intelligence, that "Exam 12/15" gets a Set Date offer, and how to delete a task (the card's edit button shows a trash can, or clear the name).
- **Not answered:** what to do when "thurs" isn't understood. I couldn't reach the Dates tab because my test couldn't scroll the tab bar.

## 5. Translation table

| Google Calendar / notepad | Tasquel |
|---|---|
| Event on a day | Day in the options DAY row; shows as a chip ("Fri") |
| Event on a date in a later week | "Until" date, a last day. Shows this week, then gone ("ran out") |
| Time (8am, "mon am") | **missing** |
| Multi-day job | **missing** |
| Weekly repeat | Repeating + day |
| Every other week | **not found** |
| Week or schedule view | Day row ▸ Dates list ("due this week, soonest first") |
| Drag event to another day | Tap the day chip ▸ day ▸ Done |
| Event notifications | Settings "Expiration Reminders" (9 AM the day before a last day). Seen, not tried. |
| Shorthand line on the pad | Add Task + Return, kept exactly |
| Crossing out | Checkbox |
| Copying unfinished lines to the next page | Carry Over, automatic |
| Supplies list | Shop card; List type exists |
| Quantities and addresses | Kept in the name, except "3 yds" and "7 tues", which became goals |

## 6. What I'd miss, ranked
1. **Days understood from my shorthand** (thurs, fri, sat, mon, wknd, the 15th): **dealbreaker**, unless a real phone does better.
2. **Dated jobs dropping off when the date passes** (invoice, call supplier, Johnson patio): **dealbreaker** if I miss the one-time Last Week sheet.
3. Times (8am, am): annoying.
4. Multi-day jobs: annoying.
5. Every other week: annoying.
6. Swipe to delete: annoying, because the swipe flips the week instead.
7. A per-day column: nice to have.

## 7. What Tasquel gives me, ranked
1. Unfinished jobs carry over by themselves. My notepad can't do that.
2. Repeating jobs with a day and a "late" flag ("Thursday · late").
3. The Last Week summary of what fell off, with Bring.
4. The Dates list, "today / tomorrow / Friday", soonest first.
5. A rained-out job moved in 3 taps.
6. Shop list and jobs in one app.
7. Most numbers in names left alone (40 bags, 22 oak st, 114 maple, 50:1).

## 8. Ideas for the next update
1. Pick up trailing day words even without Apple Intelligence (mon to sun, thu/thurs, wknd, this wknd), at least as an offer like 12/5's "Set Date". Rows: mow smith, mulch, est, call supplier, trailer, pay crew, leaf.
2. "by the 15th" and "the 15th" should get a date offer (bid row). "2wks" should offer "in 2 weeks" (aeration row).
3. Don't make a goal from a quantity after "pick up", or when the "unit" is a weekday (topsoil, seed rows).
4. "every other mon" should offer every 2 weeks (irrigation row).
5. "next week" / "next monday" should place the task in next week, on Monday for "next monday" (section 3).
6. A day or date that passes on an unfinished job should flag it late, not drop it (invoice row, Dec 7 and Dec 11).
7. Jobs carried over from last Friday should show as late, not as this Friday (18e).
8. A left swipe on a task row shouldn't flip the week (goal 5, 06b).
9. When a day is set and the name ends with that word ("pay crew fri" with a "Fri" chip), offer to drop the word.

## 9. Things that looked wrong

| What | Evidence | How sure it's the app |
|---|---|---|
| A left swipe on a task row flips to next week, so I added 8 tasks to the wrong week. The header and a green house button did show it. | 06b | High (a design choice, not a crash) |
| "seed 5000 sqft lot 7 tues" became a Goal "0/7 tues" | 12b | High. The "sift" spelling is probably keyboard autocorrect from XCUITest typing. |
| "invoice 12/5" typed while viewing the week of Dec 7 got no offer at all, though it did in the week of Nov 30 | 06d vs 05a | Medium (likely deliberate, but silent) |
| The Last Week sheet has a "Done" tab and a ✓ close button also labelled "Done" | 17a | High (an accessibility ambiguity, low impact) |

These were my test code, not the app:
- My Smart Add matcher tapped "Undo Smart Add" (05b), which removed invoice and left the next phrase's text in the field.
- Because of that, the next Return added "est 22 oak st fripay crew fri" (05c).
- I tapped Edit under the bottom bar (07d).
- I left the date picker open when the 5-minute limit hit (13).

## 10. Verdict
Not yet. Throwing jobs in fast works: Return or the sparkles, one line at a time. Seeing them on the right day doesn't, in this build. Nearly every day word was missed, so 12 jobs need about 30 extra taps to fix.

I'd keep it for the Shop list and the weekly mowing route. After a week it's 50/50.

What would send me back to the notepad and Google Calendar:
- fixing every day by hand;
- an unfinished dated job (an invoice!) quietly dropping off;
- no times.

## 11. Files
- Test file: <scratchpad>/switcher-study-2026-11-23-dates/Luis/project/TasquelUITests/SwitcherTests.swift
- Evidence (screenshots and trees): <scratchpad>/switcher-study-2026-11-23-dates/Luis/shots
