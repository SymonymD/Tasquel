## Report: Theo (logic test, Tasquel 1.2, build 16)

Theo lived from Wed Jun 10 to Fri Jul 31, 2099 on one phone. Each scenario's test replays the scenarios before it without checking, then runs its own steps with every check on. All six scenarios ran, with no change to app code.

**Bottom line:** none of the harness invariants failed. My own checks found 3 bugs, all new in 1.2. Two are collisions between links and the copy rules, and both lose a link without a word. The third is minor: Undo takes back an ✕.

### 1. Per scenario

**1. Links everywhere** (Jun 10 to Jun 22; 33 checks)
- **What Theo did:**
  - Made the cards Clients, Admin and Reading.
  - Pasted a Figma link alone. It was named "Acme rebrand" from its address and carries over.
  - Pasted "Acme brief <doc>", and a Moodboard list of two Instagram links. Both items are named "Instagram".
  - Pasted the Figma link a second time: marked Duplicate. Added two "Brief" tasks with different links: not marked.
  - Pinned two tasks. A third pin was refused.
  - At the new week, copies kept their links and pins.
  - Paged to next week and renamed the Nova copy there "Nova brief". Pasted Lyra's statement of work (a Google Doc) alone into next week; it is named "Google Docs".
  - Back in this week, renamed the original and changed its link, changed Acme's link, and pasted Orion's statement of work alone. It is also named "Google Docs".
  - The renamed copy kept its own name and followed the new link. Acme's copy followed its new link.
- **Failed, step 10 (next week):**
  - The Moodboard copy's items both hold the first link (finding B).
  - Orion's doc is missing (finding A).
- **Failed, step 11 (Mon Jun 22):**
  - Orion's doc never came along (finding A).
  - This week's Moodboard has the first link twice (finding B).

**2. Typed deadlines** (Jun 22 to Jun 29; 36 checks)
- **What Theo did, and what the app did:**
  - "Send invoice by Friday": Carry Over until Fri Jun 26.
  - "Proposal next Thursday" (Return): Jul 2, stays in this week.
  - "Portfolio review in two weeks": Jul 6.
  - "Tax docs due 6/30" was offered. Set Date gave "Tax docs", Carry Over until Jun 30.
  - "Renew domain 7/15" was offered and he tapped ✕. The name keeps "7/15".
  - "Dentist on Monday", typed on a Tuesday: One-Time next Monday, and the screen followed.
  - "Call the printer tomorrow", typed on a Sunday: next week's Monday, and the screen followed.
  - The drop-down showed the right tasks on Jun 22, Sat Jun 27 (the invoice marked ran out) and Sunday.
  - At the new week, Last Week listed the invoice as Left Behind. Bring brought it without its date.
- **Failed, step 8:** he swipe-deleted a task, tapped ✕ on another task's offered date, then Undo. The offered date came back (finding C).

**3. Launch week** (Jun 29 to Jul 6; 18 checks; nothing failed)
- **What Theo did:**
  - Made a Just this week "Launch" card.
  - Added by Smart Add: "Ship landing page by Friday", "QA pass tomorrow", and a link with "by Friday" in the words.
  - Added a press-kit link with Return.
  - All of these were One-Time and the card stayed Just this week.
  - Turned Just this week off on Wednesday. A new task added after that carries over.
  - At the new week, the card came back.
- **Surprise:** the tasks added while the card was Just this week stayed One-Time, the two links included. They showed up as Left Behind. Bringing a carried task into Launch can't be done: Bring always goes to the card of its name.

**4. Planning ahead** (Sun Jul 12; 27 checks; nothing failed)
- **What Theo did:**
  - Added tasks to next week and to the week after.
  - Smart Add "tomorrow" while next week was showing put the task on next week's Monday, as it should.
  - Renamed, checked off and dated tasks carried into this week. Both later weeks followed.
  - Swipe-deleted next week's copy, which then left the week after as well.
  - Renamed another task (the Undo stayed), then Undo. The copy came back in both weeks and the rename stayed.

**5. London and back** (Jul 13 to Jul 27; 24 checks; nothing failed)
- **What Theo did:**
  - Set Date on "Client workshop July 21" moved it, One-Time, into its date's week. The test followed the screen there.
  - Flew east on Sunday at 8 PM in New York, which is 1 AM Monday in London.
  - Typed "tomorrow" (gave Tuesday) and "on Monday" on a Monday (gave today).
  - "Gallery opening July 24" was read right in London.
  - Reminders were never in the past.
  - Flew back west across Monday midnight to Sunday evening in New York, then lived into Monday.
- **Result:** Last Week opened exactly once a week: Jul 13, Jul 20 in London and Jul 27 in London. It didn't open again on Sunday or Monday in New York.

**6. Drop and Bring** (Jul 27 to Jul 31; 19 checks; nothing failed)
- **What Theo did:**
  - Dropped the Moodboard, then brought back "Call Lyra" and Lyra's deck. The deck was a One-Time "Google Docs" task, and a carry-over "Google Docs" task is already here; it came in fine because that one is a copy.
  - Dropped "Renew domain", then Undo, which put back only that Drop.
  - Relaunched, then came back on Wednesday: Last Week didn't open again, and the state held.

**Real clock probe** (an extra test, nothing failed): "until June 30", "by June 30", "July 1" and "Friday, July 3" were all read as 2099 dates. "July 24" was read right in London and in Honolulu (the simulator's zone is New York). The only disagreement is in words: the header says "Week of Jun 22, 2099", because `displayTitle(now: Date())` compares with the real year, 2026. This can't happen on a real phone, only in tests or with `-demoToday`.

### 2. Findings

**A. A doc pasted alone this week never reaches next week when next week already has another doc pasted alone**
- **What Theo sees:** "the Orion statement of work I pasted Sunday is gone Monday." Both tasks are named "Google Docs". Google Docs pages are never looked up for a name (`isWorthAsking`), so the names never change.
- **Expected:** an unfinished Carry Over task comes along. Two "Google Docs" tasks with different links aren't the same task: the spec says "Duplicate marks group by link too".
- **Got:** only next week's doc is there. Orion's stays in last week. Last Week lists it in neither Carried Over nor Left Behind, so it goes without a word.
- **Repro:** `Repro: a Google Doc pasted alone this week never reaches next week, where another Doc pasted alone is also named “Google Docs”`
- **Cause:** `Week.copy(of:comingAs:card:from:lines:)` and `ChecklistTask.isNamesake` (TaskLines.swift:22–25, 197–210) match by name, day and mode, never by link. The Duplicate mark (Models.swift:1083–1087) groups by link. New in 1.2: TaskLines is step 1 and links are step 3.
- **Collision:** CLAUDE.md "One rule for copies" (a hand-typed task of its name, day and mode "does what the copy would have done") against Link smarts (Duplicates group by link; a link alone is named for its site).
  - Option 1, the namesake test also needs the same link: Theo gets both docs next week, neither marked Duplicate. This matches the Duplicate mark.
  - Option 2, keep matching by name only: then the Duplicate mark would have to mark same-named tasks whatever their links, which undoes the link rule.
- **How sure:** high. This is the add row's own path, used in the planning way Theo really works. Harness invariant 7 doesn't catch it because it allows "a namesake took its place".

**B. Two list items with one name and different links end up with the first link twice**
- **What Theo sees:** "both Instagram items in my Moodboard open the same post." This happens in next week's saved copy, and stays once that week becomes this week.
- **Expected:** copies keep each item's link (`carriedCopy` does).
- **Got:** `[moodA, moodA]`.
- **Repro:** `Repro: a list of two Instagram links (both items named “Instagram”): next week's saved copy has the first link twice`
- **Cause:** `keepDuplicates(of:in:)` (ChecklistStore.swift:2328–2338) builds the links by item title, first one wins, and writes them onto every copy item of that title. It runs from `following` and `followingRepeating`. New in 1.2.
  - Probably the same, untested: `following` drops items checked in the source by title. Checking one "Instagram" item would then drop both from next week's copy.
- **Collision:** "items are followed by name" (Links, `keepDuplicates`) against the same-named items that links create. Several links pasted at once make a list named for their sites, and duplicate items also group by link.
  - Option 1, follow items by link when they have one (or by ID or position): Theo keeps both posts.
  - Option 2, keep following by name: lists of links from the same site break every time a later week is saved.
- **How sure:** high. The only steps are pasting a list, saving next week, and paging back to it.

**C. An ✕ on an offered date, made after a delete, comes back with that delete's Undo**
- **What Theo sees:** "I dismissed the 7/10 date, undid a delete, and it's offered again."
- **Expected:** CLAUDE.md "Destructive actions": a change made during the Undo window either ends the Undo or "is made in that snapshot too".
- **Got:** the offer is back.
- **Repro:** `Repro: ✕ on an offered date, made after a delete, is taken back by that delete's Undo`
- **Cause:** `dismissOfferedDate` (ChecklistStore.swift:1570–1583) saves with `keepsUndo: true` but doesn't change `weeksBeforeDelete`, as a rename does through `changeInUndo`. `offerDate` (line 1534) has the same pattern, but it always comes right after an add, which ends the Undo. New in 1.2.
- **Collision:** "✕ … Not an edit" (so it keeps the Undo) against Undo putting back the whole snapshot.
  - Option 1, make the ✕ in the snapshot too: the Undo still works and the ✕ holds.
  - Option 2, end the Undo on ✕: simpler, but it costs the Undo.
- **Severity:** low (a 5-second window). **How sure:** high.

### 3. Spec silent
- When Just this week is turned off midweek, should the tasks added while it was on (links and "by Friday" deadlines included) take Carry Over, the card's default now and the link rule? Today they stay One-Time and land in Left Behind.
- ✕ leaves the date's words in the name ("Renew domain 7/15", "Quote for Nova 7/10"), carried for weeks, while Set Date takes them out. Is that intended?
- An offered date that's never answered is still saved on every carried copy after its day: the row hides it, but the data keeps it. Last Week lists "Gallery opening July 24" as carried over with the date still in its name. Should an offer whose day has gone by be dropped?
- Theo can't bring a carried task into the Launch card. Is that left to the 1.3 Move to…?

### 4. Invariants
- **Invariant 7** allows "a namesake took its place" by name alone. That hides finding A. It should also need the same link, or the namesake to be in the task's line.
- **Add:** a copy's items keep their own links, so items with different links in the source never share one link in the copy (finding B).
- **Add:** after an Undo, every change saved since the delete with `keepsUndo` is still there (finding C).

### 5. Coverage
**Reached:**
- links with Carry Over by default, with carried and following copies, a renamed copy (`hasOwnTitle`), Duplicates, pins, lists, saved later weeks, Just this week and Smart Add deadlines;
- Smart Add and Return dates with Carry Over, running out, Last Week Left Behind and Bring, and the drop-down's Dates and Later;
- offered dates (Set Date and ✕) with Undo;
- a day gone by with the screen following, and "tomorrow" on a Sunday;
- Just this week turned off midweek and the week after;
- later saved weeks following renames, check-offs and dates, with swipe to delete, a rename and Undo;
- time zones with Last Week once a week, Smart Add days, reminders, and Set Date moving a task to its date's week;
- Drop and Bring with Undo and a relaunch;
- the real clock against written dates.

**Not reached:** goals, Repeating mode, monthly and yearly repeats or bills, week-start changes, holidays, page-name lookups (skipped: they would go online), and a pin arriving by sync into a later card that already has two.

### 6. Test file and last full run
`/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/logic-test/Theo/project/TasquelTests/PersonaTheoTests.swift`

The last full run had 10 tests: 6 scenarios, the real clock probe and 3 repros.
- **Scenarios:** 157 checks (the harness's per-step invariants and relaunch checks, plus my own expectations). 0 invariant failures; 5 of my own checks failed (4 in scenario 1, 1 in scenario 2).
- **Probe and repros:** 6 more harness checks, all passed. The 4 repro expectations fail as intended, as the fixes' failing tests.
- **Total:** 9 issues.
