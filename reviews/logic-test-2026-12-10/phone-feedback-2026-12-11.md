# Phone feedback, 2026-12-11 morning (on the A–H build)

The user's words, item by item, with my reading where the words leave it open.

1. "cut hair first saturday every month" (added Fri Dec 11; first Saturday of January is Jan 2, "in 3 weeks").
   a. BUG: in later weeks, from the month of the first "first Saturday" on, the line's type/mode button is missing.
   b. Smart Add gave "cut hair" with the mark "every first Saturday". The user: the task should be "Cut hair Saturday",
      with only "Jan 2 · in 3 weeks" under it on the current week.
   c. BUG: with Don't Hide, in the week of Jan 2 the task moved below the one other task in APP TESTING (see 4).
2. After 1 Week / 1 Month Before on a monthly or yearly task, when the row swoops off, a note "Moved to …" stands
   in its place for 3 seconds, then goes.
3. Smart Add of any goal never opens the goal's editor.
4. The order of tasks in a card never changes from week to week. (Answers the open Groceries-order question.)
5. "Scouts on the 2nd and 4th Monday": Smart Add gave "Scouts", "Jan 2 · in 3 weeks", as a List whose first item is
   "4th Monday". The user's sentence ends at "It should be a". My reading (stated default): one repeating
   checkbox on the 2nd and 4th Monday of each month. Replaces decision 11's (a).
6. Keep the iPad four-column layout (the SPIKE of 2026-12-10 in CategoryGridLayout.swift) as the real thing.

## Progress

Built 2026-12-11 morning, uncommitted on release-1.3. Unit 966/966 (+1 known issue).

1. a. Rows shown ahead (`withNextDates`, `isForeseen`) have their type and mode button (`foreseenIcons`; a tap
      says "Not here yet"). Cause: foreseen rows had no icons at all.
   b. The name keeps its weekday: "cut hair Saturday", "Scouts Monday" (`RelativeDate.named`, added after the
      model reads the name). The date mark no longer says the repeat: "Sat" in its week, "Jan 2 · in 3 weeks"
      before (`repeatMark` / `markWord` removed). Only the month's-weekday repeats get the name; every other
      Tuesday and the rest are unchanged (ask if they should too).
   c. Fixed through 4. Also: one of a line shown at a time (the week of Dec 28 showed Jan 2's and Feb 6's).
2. `noteMoved`: "Moved to the week of Dec 21" in the row's place for 3 s, then it closes up. Hide Until only.
3. Smart Add never opens a goal's editor; the keyboard stays for the next task. Help's Goal entry says to open
   the settings with the sliders. A goal with no amount still puts the keyboard on its Target, as before.
4. `ChecklistStore.placeLikeBefore`: a task the app puts in another week takes its line's place there, as the
   card was in the week it comes from: next dates, late bills, previews ahead, Hide Until and date moves,
   brought back from a past week. Typed tasks still go first (`insertNew`).
5. Two a month: `dateRepeatWeek` holds both places (24 = 2nd and 4th, 25 = 2nd and last). One checkbox,
   "Scouts Monday", Dec 14, then Dec 28, Jan 11, Jan 25… The model reads only "Scouts". No Hide Until question
   (each comes back the week before, like Every 2 Weeks), and not a bill. "every first and third monday" with a
   name is now read too (it was left as words).
6. Four columns on iPad, portrait and landscape (two under ~720pt). `middleFrames` is the layout; the old
   lanes (`laneFrames`) are gone, and their unit tests were replaced.

Tests, 2026-12-11: unit 966/966 (+1 known issue). UI on iOS 26.3, the touched classes (MonthlyWeekday,
PhoneFeedback, Goal, AppleReview12Fix, PhoneCheck1128, SmartAdd, ConflictsStudy, WeekPanel): 98 run, all pass
after test fixes. The four that failed were tests, not the app: three tapped `Edit goal`.firstMatch, an older
goal's sliders under the keyboard (now `app.goalSliders(for:)`), and `testLimitPlannedDaysAndPastDayAmount`
still expected "Podcast episode Mon, Wed, Fri" to be a goal with a −/+ row, stale since H (days tasks, Dec 10).
Phone: Debug build installed 07:17, stack check passed 07:34 (no new crash logs). The full UI suite is still
to run before a commit.

2026-12-11 evening: the user confirmed item 5, "a checkbox on the 2nd and 4th monday of the month", as built.

## Evening, 2026-12-11

7. "jump rope every other tuesday" (added Fri Dec 11): Smart Add gave "jump rope", Carry Over, "Dec 15 · in 4
   days". The user: in the task's week "Tue" with the calendar icon, then the following week "Next Tue".
   Built:
   - A date in the week after the page's week says "Next Tue" (no time left); further off, "Dec 29 · in 2 weeks".
   - The rule it ran into: Every 2 Weeks came back only in its own week, so the week between had no task to
     show "Next Tue". Now a repeat with no Hide Until choice (Every 2 Weeks, two a month, every N days under 4
     weeks) comes back a week before its date: the task is there every week, "Next Tue", then "Tue".
   - My morning note to the user that two a month "appears the week before its date" was wrong for the build
     then (it came in its own week); it's true now.
   - Name unchanged ("jump rope"): the mark says the day. Only month weekdays add it to the name.
   Unit 966/966 (+1 known). Checked by screenshots: Dec 7 "Next Tue", Dec 14 "Tue", Dec 21 "Next Tue" (Dec 29's).

## 2026-12-12 morning

8. A user asked for a daily alarm on a task: "study for CFP every day at 4pm". The user's rule: every day,
   everyday or daily make a day-dot goal alerting at its time, its time editable in the goal settings;
   "water plants at 8am" stays a checkbox (its time and alert already alert every day until done).
   Built:
   - "every day", "each day", "daily" were read already (a day-dot goal, repeating, 4:00 PM, alert at the time).
   - "everyday" is now split into "every day" first, last, or before a time, number, punctuation or a word
     like "at"/"for"/"morning"; "buy everyday essentials" keeps it (`everydaySplit`).
   - Goal settings: Time (compact time + ✕, or Add Time at 9:00 AM) and Alert rows under Days, saved with
     Save Goal.
   Limit told to the user: alerts are scheduled 7 days ahead when the app runs; a week unopened stops them.
   Unit 971/971 (+1 known); `testDailyGoalTimeInItsSettings` passes.

9. The user: "when I have goal edit open and tap into a different task, or really anywhere else on the screen,
   the goal edit should hide". Built:
   - A tap anywhere outside the goal's row closes its settings as Cancel (nothing saved). Not while typing in
     one of its fields: that tap only ends the typing, by the card edit mode's rule. Not the Undo message's Undo.
   - The time's wheel is now in the settings, under the Time row ("5:00 PM ⌃ ✕"; a tap on the time opens or
     puts it away). As a pop-up, the tap that put the wheel away also reached the screen and closed the
     settings, losing the time just picked.
   - The wheel is 320 by 216 points squeezed into 272 by 150, and clipping stops only its drawing: its touches
     reached 33 points up over the Time row, so a tap on the time turned the hour. It sits under its neighbors
     now (`zIndex(-1)`). The options' Time page has the same overlap, harmlessly (the row it covers is its title).
   - Found on the way: `testDayMarkPopupOpensUnderTheMark` typed "Gift Friday 9am", which on a Saturday is a day
     gone by and goes to next week; it types "today" now.
   Unit 971/971 (+1 known). `testGoalSettingsCloseOnATapOutside` and `testDailyGoalTimeInItsSettings` pass; the
   goal and time UI classes before item 9: 89/90, the one failure that Saturday test.

10. The user: after a new task's "Added …" note disappears, "the space it occupied remains until the screen is
    scrolled". That was the Dec 5 rule (the faded note kept its place so a row couldn't move under a finger,
    after a UI test's tap meant for a goal's dot landed on its −), released only by the field opening or
    closing, the next add, a scroll or a trip away. Replaced outright: when its 8 seconds are up the note goes
    and its place with it, the rows sliding up (`AddNote.isFaded` and `CardGridScroll` removed; a trip away
    still ends it). Trade-off told to the user: a tap at that very moment on the row just under the note can
    land on the row moving up.
    Unit 971/971 (+1 known). Goal, phone-feedback and time-alert UI classes on the item 9 build: 51/52, the
    one failure `testClearingANameAndReturnDeletes` after 28 of the simulator's 60 s animation stalls.

11. The user: "[something] list" with Smart Add is a list, but with Return a checkbox; and "Don list" with Smart
    Add became a carry-over list called "Note". Root cause of "Note": the words go to the model as
    "Note: Don list", and with two words it named the task after the label; a list with nothing in it kept the
    model's name. Built:
    - A model's name with none of the words typed is replaced by the words as typed (`sharesAWord`, first in
      `dropInvented`), for any type.
    - Return reads a line ending in "list" or "checklist" after a word of its own with Smart Add
      (`endsInAList` in `readsOnReturn`), so it makes what ✨ makes. "Make a list of gifts", "Blacklist" and
      "list" alone stay as typed. Help's two Return sentences say so (and the time Return already read).
    Tests: `PhoneFeedbackListNameTests` (red first).

## Full UI suite, 2026-12-12 (items 1–11)

239 tests on iOS 26.3, three clones, 10:35–11:23: 229 passed, 8 skipped by design (iPad only, screenshot and promo
scripts, the phrasing probe), 2 failed, both reproduced alone and both the tests' own:
- `LinkUITests.testSmartAddLeavesTheLinkAlone`: "every Monday" on a Saturday is a day gone by, so the task went to
  next week, its row counting down, with no Smart Add note (since 2026-12-08). Pinned to Monday Dec 7.
- `SwitcherStudy1201UITests.testOptionsAddRowAndDeleteAtLargeText`: `swipeLeft` goes by the element's width; on a
  two-line name at the largest text it went past half the line, where the week takes over (the user's long swipe,
  2026-12-08), and the screen went to next week. A short pull from the line's end now.
Both pass after the fix. Unit 973/973 (+1 known).
