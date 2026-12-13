# Switcher study: Dana (Rocket Money → Tasquel), 2026-12-12

Evidence folder: `/private/tmp/claude-501/s/563786447371/scratchpad/switcher-study-2026-12-12/Dana/shots` (each `<name>.png` has a matching `<name>.txt` hierarchy; the `small/` folder holds shrunk copies).

**Biggest finding.** My January 11 invoice vanished while I was away. Its repeat jumped from Dec 28, which I had ticked, straight to Jan 25. No screen told me, and Last Week said "Nothing left behind." That fails my one test: "will every bill show up before it's due, and stay until I've paid it?" I'm sure this is the app, not my test code (details in sections 7 and 11).

## 1. First impressions (the first minute)
- **What I thought it was.** The tour says "Your weekly task planner that keeps you on track." I saw a weekly to-do board: category cards (Errands, Work, Fitness, Study, Appointments), "Week of Dec 14" and a day strip. Nothing about money: no amounts, no bills screen, no accounts.
- **Foreign.** Rocket Money opens on money: balances, a bills calendar, Upcoming. Tasquel opens on weeks. "Carry Over / One-Time / Repeating" means nothing to someone thinking in due dates.
- **Familiar.** The calendar button at the bottom, and later the "Later" list, which felt like Rocket Money's Upcoming.
- **Tour.** I skimmed it. I only took in "type it in your own words … tap the sparkles" (01a-tour-1..5).

## 2. Per goal

**Goal 1: Bills, Clients, Personal. Done easily** (one test-code snag).
- Steps: Edit → "+" (Add Category) → "Create New Category" → typed "Bills" → Return. The field stays open with "Added Bills · add another, or tap ✓", so Clients and Personal went in straight after (02e-0-after-return, 03a-added-two).
- Deleting Work, Fitness and Study: the red minus, then "Delete Work? … Past weeks keep their history…" → "Delete Category" (03c-delete-Work, 03f-bills-open).
- Snag: XCUITest called "Add Category" not hittable (see section 7).

**Goal 2: Add bills the way I'd say them. Done with trouble.** I used Smart Add (the sparkles) for each:
| I typed | It made (the "Added …" note) |
|---|---|
| Rent $1,850 on the 1st of every month | "Rent $1,850 · carry over · Fri, Jan 1, every month" ✔ |
| Credit card due the 15th | "Credit card · carry over · Fri, Jan 15, every month" ✔ (it guessed monthly) |
| Pay my contractor on the 1st and 15th | "Pay my contractor and 15th · carry over · until Fri, Jan 1". Name garbled, no repeat ✘ |
| Quarterly estimated taxes every 3 months, next January 15 | "Quarterly estimated taxes , next · … Fri, Jan 15, every 3 months". Right date, junk ", next" in the name |
| Car insurance every 6 months, next February 10 | "Car insurance , next · … Wed, Feb 10, every 6 months". Same junk |
| Phone bill every 30 days, next December 27 | "Phone bill , next · … Sun, Dec 27, every month". Every 30 days became every month |

- Evidence: run log lines, 04d-smart-add-rent-later, 05c-contractor, 05g-bills-all.
- After rent only, a dialog asked: "Hide "Rent $1,850" Until… / Fri, Jan 1, then every month. [1 Week Before] [Don't Hide]" (04d). It never asked again for the other five.
- **Fixes.** Tapping a name lets you edit it, so I removed the junk (08a–08e).
- **Contractor.** The Repeat menu in the date popover offers only "Every Year / Every Month (on the 1st Friday) / Every Month (on the 1st) / Every 2 Weeks / Never" (06b-repeat-menu). There is no "1st and 15th".
  - So I made two tasks: the old one set to Every Month on the 1st (07a, 07b), plus Smart Add "Pay contractor on the 15th of every month".
  - Both got an orange "Duplicate" badge even though their dates differ (08g-bills). I had to rename them "Pay contractor 1st" and "Pay contractor 15th" (09c).
- **Final next dates:** Rent Jan 1, Contractor 1st Jan 1, Contractor 15th Jan 15, Credit card Jan 15, Taxes Jan 15, Car insurance Feb 10, Phone Dec 27.
- Smart Add here is the simulator stand-in, so a real phone may parse better.

**Goal 3: A calendar of bills. Done easily** (after about 3 looks).
- **Try 1:** tapping the day strip drops down "Dates / Goals / Once / Carry / Later".
  - "Dates" said "Nothing due this week" (09d).
  - **"Later"** = "7 coming up, soonest first", with each bill, its card, date, "in N weeks" and repeat, plus "Go". This is Rocket Money's Upcoming (10a-later-tab).
- **Try 2:** the calendar button ("Go to Week") marks dated days with purple rings: Dec 27; Jan 1, 15, 27; Feb 1, 10, 15, 27; Mar 1 (10d, 11b-go-to-week-scrolled).
  - Selecting a week shows chips "Clients (1) / Bills (3)" (29a, reached by an accidental tap).
  - Rings carry no names or amounts.
- **Try 3:** stepping week by week with Bills open (11d-week-*). Which bills each week showed:
  - Weeks of Dec 21 and Dec 28: all 7 (all were added without hiding).
  - Weeks of Jan 4 and Jan 11: Contractor 15th, Car ins, Taxes, Credit card.
  - Week of Jan 18: Phone (Jan 27), Car ins.
  - Week of Jan 25: Phone, Car ins, Contractor 1st and Rent ("Next Mon", i.e. Feb 1).
  - Week of Feb 1: Car ins, Contractor 1st, Rent.
  - Week of Feb 8: Contractor 15th, Car ins, Credit card ("Next Mon", Feb 15).
- The first car insurance sits in every week for 8 weeks: clutter. Later repeats appear only the week before they're due, which is good.

**Goal 4: Invoices, 2nd and 4th Monday. Done easily.**
- Smart Add "Send invoices on the 2nd and 4th Monday of every month" made "Send invoices Monday · carry over · Mon, Dec 28, every month on the second and fourth Monday" (12a). The only fault was the stray "Monday" in the name, which I renamed.
- The date popover reads "Mon, Dec 28, then every 2nd & 4th Monday", and the menu has "Every Month (on the 2nd & 4th Monday)" checked (13b, 13c).
- The previewed week of Jan 11 showed "Send invoices Mon" (13f). Impressive.

**Goal 5 (Fri Dec 18): Drop only the Dec 27 phone payment. Needed Help; no real skip for a monthly bill.**
- Tries:
  1. Swipe left: only a trash button (14c).
  2. Long-press: nothing (15a).
  3. The options pill: Type / After this week / Day / Time / Move / Done, no skip (15b).
  4. Swipe right: only Move (16a).
  5. The date popover: Repeat / Reminder / Date (remove) / Cancel / Set, no skip (17a).
- **Help #1:** Settings ▸ Help ▸ "How to Use Tasquel", Q&A tab (18a). Nothing on skipping one payment.
- **Help #2:** Search Help for "skip" found 1 entry: "…on a Repeating task, **Skip** beside the trash takes it out of this week only." (19a). So Skip is for weekly Repeating tasks, not my monthly bill. Help answered, but the answer was "not for you."
- **Workaround:** I moved the date to Jan 27. It kept "Wed, Jan 27, then every month" (20a, 20b). I was afraid deleting it would lose January.
- **Next two weeks, as the app shows them** (20d, Later): Send invoices Mon Dec 28; Pay contractor 1st and Rent, Fri Jan 1. Then the Jan 15 trio, Phone Jan 27 and Car ins Feb 10.

**Goal 6: Tidy the saved names. Done easily.**
- Settings ▸ Saved Categories ("Offered in Add Category") ▸ Edit → trash on Study → "Remove Study? It won't be offered in Add Category any more. Categories already in your weeks stay." → "Remove Saved Category" (21a, 22b, 22d).
- I read "place names" as these saved category names. I found no other list of names.

**Goal 7 (Mon Dec 28): Done easily.**
- A **Last Week** sheet opened by itself: "Since the Week of Dec 14 · 0 done · 8 carried over". It has tabs Done / Goals / Carried / Left.
  - Carried says "Unfinished last week, so they're in this week too", with Go and Drop for every bill (23a).
  - Odd wording: none of these were due yet, so "unfinished" made me think I'd missed something.
- Today's invoices: in Clients, "Today" (24b).
- Rent and Contractor 1st: "Fri" (Jan 1). The Dates tab says "2 due this week".
- Phone: shows "Jan 27 · in 4 weeks", so December's payment is gone (24d, 24f).
- Marked the invoices sent with one tap on the circle: struck through, "1 of 1 complete" (24c).

**Goal 8: Year-end statements waiting in the week of Jan 11. Done easily.**
- Next week twice → Clients → Smart Add "Send year-end statements to clients by Jan 12" → "…carry over · until Tue, Jan 12" (25c, 25d).
- It did not appear in this week or in the week of Jan 4 (25e, 25f). That's what I wanted.

**Goal 9 (Fri Jan 15): Back from my sister's. Done, but with a dealbreaker.** See section 10.

**Goal 10: Speed. Done easily.**
- Open the Bills card (1 tap), tap Credit card's circle (2 taps) (27d). On the first open of a week, add 1 tap to close Last Week.
- Day strip → circle in "Dates" is also 2 taps.
- Rocket Money, as I remember it (may be out of date): it often marks bills paid by itself from my linked bank account (0 taps), or open bill → "Mark as paid" (about 2–3 taps). On manual taps the two are equal.

**Help opened four times:**
1. Q&A, for skipping a payment: no answer.
2. Search "skip": answered, but only for weekly tasks.
3. Settings ▸ Reminders "?" → Dates tab: answered how bill reminders work (29c).
4. Q&A, "Can a task repeat every month?": its rule is broken by what happened to my invoice (see section 11).

## 3. Translation table
| Rocket Money | Tasquel |
|---|---|
| Bills calendar | "Go to Week" calendar: rings on due days, plus chips per week ("Bills (3)"). No names or amounts on days |
| Upcoming list | Day strip drop-down ▸ **Later** ("N coming up, soonest first"); **Dates** for this week |
| Bill amount | Only typed into the name ("Rent $1,850"). No amount field, no totals: **missing** |
| Monthly / quarterly / yearly bill | Date + Repeat (Every Month on the Nth or Nth weekday, Every Year). 3 and 6 months only via Smart Add; the Repeat menus I opened didn't list them |
| Twice-monthly bill (1st and 15th) | **Missing.** Two tasks, flagged "Duplicate" if they share a name |
| Every 30 days | **Missing** (became monthly) |
| Mark as paid | Tick the circle |
| Overdue | "Jan 1 · late" in orange; stays until ticked |
| Skip one payment | **Missing for monthly bills.** Workarounds: move the date, or Last Week's "Drop" |
| Bill reminders | Settings ▸ Reminders: Expiration Reminders on, "Remind 1 Day Before", "At 9:00 AM". Per task: Time + Alert. (Couldn't see a notification arrive here.) I'd expect a 9 AM alert the day before each bill, still firing while it's late |
| Paycheck tracking | **Missing** |
| Cancel subscriptions | **Missing** (only a dated task) |
| Bank link, auto "paid" | **Missing** |
| Bill categories | Cards (Bills, Clients, Personal) |

## 4. What I'd miss from Rocket Money (ranked)
1. **Trust that every bill shows up.** Losing the Jan 11 occurrence: *dealbreaker*.
2. **Twice-monthly and every-N-days schedules:** *annoying*. Rocket Money handles my contractor and my phone; here I need workarounds.
3. **Skip one payment without deleting the bill:** *annoying*.
4. **Amounts and a monthly total due:** *annoying*. I'm a bookkeeper; "how much is due before the 15th" is the question.
5. **Auto-detect paid from the bank:** *nice to have* (and a privacy trade-off).
6. **Bill names on calendar days:** *nice to have*.
7. **Paycheck tracking:** *nice to have* in this app.

## 5. What Tasquel gives me that Rocket Money doesn't (ranked)
1. **Late bills stay put and turn orange** until I tick them (rent and contractor on Jan 15). That's exactly my rule, when it works.
2. **Client work and bills on one weekly board.** Invoices on the 2nd and 4th Monday, statements parked in a future week. Rocket Money can't hold "Send invoices."
3. **Smart Add understood "2nd and 4th Monday of every month."** Honestly better than I expected.
4. **The Last Week sheet** after time away (when it's complete).
5. **No bank login or ads, and data stays on the device.**

It's a small list for bills specifically. The value is mostly in item 2.

## 6. Ideas for the next update
- **Never skip a missed occurrence** of a monthly or Nth-weekday repeat while I'm away. Show it late, and list it in Last Week's "Left Behind" (4.1; goal 9).
- **"Skip this one"** in the date popover or swipe actions for dated repeats ("Skip Dec 27, next Jan 27") (4.3; goal 5).
- **More repeats in the menu:** "Twice a month (1st & 15th)", "Every N days", "Every 3 / 6 months" (4.2; goal 2).
- **"Duplicate" only for the same name and the same date.** The 1st and 15th contractor payments, and January's late rent next to February's, aren't duplicates (goals 2 and 9).
- **Smart Add: drop leftover words** (", next", "Monday", "and 15th") from names. When it can't do "1st and 15th", offer two tasks (goal 2).
- **Optional amount on a dated task,** with a total in Dates/Later ("$3,700 due in the next 2 weeks") (4.4).
- **Ask "show it 1 week before?" for every dated repeat,** or make it a setting. Car insurance sat in 8 weeks of lists (goal 3).
- **Names under the calendar rings,** or a tap on a day listing what's due (4.6; goal 3).
- **Last Week wording:** don't call bills that weren't due yet "Unfinished last week" (goal 7).

## 7. Anything that looked broken or wrong
- **Jan 11 invoice never appeared** (details in section 11). *High confidence it's the app.* After Dec 28 my tests only viewed the invoices, and the repeat stayed "every month on the second and fourth Monday".
- **Smart Add name leftovers, "1st and 15th" not repeating, "every 30 days" made monthly** (05b–05f, run log). *High confidence it's the parser.* It is the simulator stand-in.
- **"Duplicate" badge on different-dated payments** (08g; projected 28b-jan25). *High confidence.*
- **"Add Category" not hittable in Edit mode** (02a, 01c txt). "Done Editing" has frame {246.3, 788, 135.7×52}, which covers the "+" at {246.3, 788, 52×52}, even though the screenshot shows them apart. VoiceOver touch may hit "Done Editing". *Medium confidence* it's a real accessibility issue, not just a test artifact.
- **Hide dialog only after the first Smart Add, never again** (04d vs 05c). *Medium confidence* it's unintended.
- **Future-week labels count from today:** in the week of Jan 25, Car insurance reads "Feb 10 · in 8 weeks" (11d-week-jan25). *Minor.*
- **Wording:** VoiceOver values say "expires in 16 days" for bills, and Settings has "Expiration Reminders". Bills don't expire. *Minor.*
- **Not app bugs (my test code):** test13 left the Repeat menu open; test29's first tap hit the Go to Week button under the floating bar (trap 15).

## 8. Verdict
I'd use Tasquel next to Rocket Money for client work and the weekly routine, not instead of it for bills. After a week I'd still be using it, because invoices and statements fit well. What sends me back is the missing Jan 11 invoice. One bill quietly skipped while I was away means I can't trust it with rent. Fix that and add a twice-a-month repeat, and I'd move my bills over.

## 9. Test file
`/private/tmp/claude-501/s/563786447371/scratchpad/switcher-study-2026-12-12/Dana/project/TasquelUITests/SwitcherTests.swift` (test00–test30; the run script is `/private/tmp/claude-501/s/563786447371/scratchpad/switcher-study-2026-12-12/Dana/run.sh`).

## 10. Over the weeks
- **Fri Dec 18.**
  - Expected: nothing new. Found: the same 7 bills, "Week of Dec 14" with the 18th highlighted; Clients had the invoice (14a, 14b).
  - Fine.
- **Mon Dec 28.**
  - Expected: rent and contractor flagged for Fri, invoices today, phone gone.
  - Found: everything expected (goal 7). Last Week ran "Since the Week of Dec 14" and silently passed over the week of Dec 21 I never opened. Harmless.
- **Fri Jan 15.**
  - Expected: Last Week covering Dec 28 to now; rent and contractor 1st late; the Jan 11 invoices late; statements late; the Jan 15 trio due today; nothing doubled.
  - Found:
    - "Since the Week of Dec 28 · 1 done · 7 carried over"; Done tab: Send invoices (Dec 28); Left Behind: "Nothing left behind" (26a, 26b-lastweek-Done, 26b-lastweek-Left Behind).
    - Rent and Contractor 1st: "Jan 1 · late" in orange ✔ (26e).
    - Contractor 15th, Taxes and Credit card: "Today" ✔.
    - Statements: "Tue · late" ✔ (26g).
    - **Send invoices for Jan 11: missing** ✘. Clients shows "0 of 1"; Later's next is Mon Jan 25 (26i).
    - Nothing doubled today. But the previewed week of Jan 25 shows January's late rent and contractor next to February's, all four badged "Duplicate" (28b-jan25).
    - Nothing told me about the week of Jan 4 or the skipped invoice.

## 11. Collisions
1. **Ticked repeat + days away = a missed occurrence.**
   - What I did: ticked Dec 28's "Send invoices" (2nd and 4th Monday), then didn't open the app from Dec 28 to Jan 15.
   - Expected: the Jan 11 invoice waiting, late. Help says "An Every Month date gone by unchecked, like a bill, carries over, late, until it's done."
   - What happened: the Jan 11 occurrence never existed. Next is Jan 25. Last Week said "Nothing left behind."
   - Evidence:
     - Before (Dec 28 previews): 25f (week of Jan 4: "Send invoices Next Mon"), 25d (week of Jan 11: "Send invoices Mon").
     - After (Jan 15): 26g (no invoice), 26i (Later: Jan 25), 27a (week of Jan 4: Clients "0 of 0 complete"), 27b (search "invoice": only "Next week" and "Week of Dec 28"), 29a (calendar: no ring on Jan 11, rings on 12, 15, 25, 27).
   - *High confidence it's the app.*
2. **Previews disagree with what happens.**
   - On Dec 28 the week-of-Jan-11 preview promised an invoice that never came (25d vs 26g).
   - The Dec 28 preview of the week of Jan 4 left out rent and contractor 1st (24g). On the real day they were there, late (26e). The preview seems to assume bills get paid on time.
   - *High confidence for the invoice; the rent difference is a preview assumption.*
3. **The twice-monthly workaround collides with duplicate detection.** Two "Pay contractor" tasks on Jan 1 and Jan 15 were badged "Duplicate" (08g). *High confidence.*
4. **One-time Hide dialog vs later bills.** Only the first Smart Add offered "1 Week Before". I left it unanswered and it behaved as "Don't Hide". Every later bill got no choice, so all of them showed in every week until due (05g, 11d-week-dec21). *Medium confidence.*
5. **Moving the phone bill's date** (my skip workaround) kept "every month" and January. There was no collision there (20b, 20d).
