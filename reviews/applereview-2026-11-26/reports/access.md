## Accessibility review: Tasquel 1.2 (15), iPhone 17 sim (iOS 26.3)

All paths below are under the shots folder: `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Access/shots/`. The run logs there are run1.log to run5.log.

### 1. Findings, most severe first

**F1. A Day limit's dots tell VoiceOver "done" while today is still going, and never say "over". Major**
- **Setup:** default text size, Light.
- **Steps:** Errands ▸ Smart Add "Calories under 2,300 a day" ▸ Save Goal ▸ tap +750.
- **Expected:** today's dot says it is still going or under its limit, the way the screen does (a partial ring, "Today: 750 of 2,300 calories max · 1,550 left").
- **Actual:** VoiceOver reads **"today, done"**. Tapping + four more times turns the dot orange and the line says "1,450 over", but VoiceOver reads **"today, 3,750 of 2,300"** with no "over". That leaves only the orange color to say it is over.
- **Evidence:** `f1-limit-partway.png`, `f1-limit-over.png` (cropped: `c-f1-partway.png`, `c-f1-over.png`); test `testDayLimitDotSaysOverNotDone` fails on both asserts, in run2.log.
- **Cause:** `TaskRowCard.swift:1763-1769`. `goalDotValue` uses `goalIsMet`, which for a limit means "logged > 0 and ≤ most" (`Models.swift:572`). It never checks `goalIsOver(onWeekday:)`.
- **Fix:** for limits, use "over by X", "X left" and "kept" (days gone by only). Use the same wording as the Today line.

**F2. At AccessibilityXXXL, the typed-amount row runs off the screen. Major**
- **Steps:** Smart Add "Admin no more than 4 hours this week" ▸ Save Goal ▸ small + ("Type an amount") ▸ type 30.
- **Actual:**
  - The ✓ ("Add amount") is at x 417–508 on a 402pt screen, so it can't be tapped.
  - The 50pt minutes field shows only "0" of the "30" typed.
  - The amount reads "0m / 4h ma" at the card's edge.
- **Workaround:** going by the code, the bar's keyboard Done adds the amount (`TaskRowCard.swift:2752-2768`). That isn't obvious, and I didn't verify it in the simulator.
- **Evidence:** `f5-typed-amount-AccessibilityXXXL.png` (small copy `s-f5-ax5.png`); test `testTypedAmountAddReachableAtLargestText`, reproduced 3 times (run2, run3, run5).
- **Cause:** `TaskRowCard.swift:1809-1841`: ✕, hours field, minutes field and ✓ sit in one HStack.
- **Fix:** at accessibility sizes, put the fields on their own line with ✕/✓ under them, and widen the number fields.

**F3. New controls in 1.2 are smaller than 44pt. Minor**
- Day-goal dots are **30×23** each, and each one is a button.
  - The faint "before set-up" dots (M, T) can still be tapped but fail the audit's contrast check (`run1.log`, `x-errands-filled`).
- The offered date's **Set Date** pill is **77×25**. Its ✕ is 44×44.
- Last Week's buttons: **Go 42×31, Drop 57×31, Bring 60×31**.
- **Evidence:** `f2-targets.png`, `x-lastweek-Carried Over.tree.txt`, `x-lastweek-open.png`; test `testNewTapTargetsAreAtLeast44pt` fails.
- **Cause:**
  - Dots: `TaskRowCard.swift:1666-1683` (`minHeight: expandedCardControl(22)`).
  - Set Date: `TaskRowCard.swift:1201-1213` (vertical padding of 4).
  - Last Week: `LastWeekSheet.swift:156-203` (`.bordered`, default size).
- **Fix:** apply `.touchTarget()` or a minimum 44pt height. For Last Week, `.controlSize(.large)` or a frame minimum.

**F4. The drop-down's group names are cut off at the default text size. Minor**
- On the iPhone 17 at default size, "Carry Over" shows as **"Carry O…"**, and the picked "One-Time" shows as **"One-Ti…"**. With Bold Text on, both are cut even on the default Dates view.
- **Evidence:** `c-x-dropdown-dates.png`, `c-x-dropdown-One-Time.png`, `sheet-ds.png`.
- **Cause:** five segments in a segmented picker about 338pt wide (`GroupSlicer.swift:47-52`).
- **Fix:** shorter titles, or a scrolling chip row that grows with the text.

**F5. The drop-down isn't modal for VoiceOver. Minor**
- With it open, the dimmed cards and the bar (Settings, Previous/Next week, Edit) stay in the accessibility tree. A tap there only closes the drop-down, but VoiceOver can move to them and double-tap.
- The audit also measured board text behind the dimming ("5h / 4h max", "0 of 4 complete").
- **Evidence:** `f3-dropdown-open.png`; test `testDropDownIsModalForVoiceOver` fails, in run3.log.
- **Cause:** `ContentView.swift:600-631` hides only the dismiss layers; `WeekPanel.swift:91-96` has no `.isModal`.
- **Fix:** `.accessibilityAddTraits(.isModal)` on the panel, or hide the board and bar from accessibility while it's open.

**F6. A monthly date's next one, shown ahead in a later week, isn't announced as "not here yet". Minor**
- **Steps:** "pay electric bill nov 28th" ▸ Set Date ▸ go to the Week of Dec 28.
- **Actual:** VoiceOver reads "Complete pay electric bill, expires in 32 days, on Monday, December 28", with the past-week hint "View only". A tap shows sighted users "Not here yet"; VoiceOver hears an action that does nothing.
- **Evidence:** `f4-foreseen.png`; test `testForeseenRowSaysNotHereYet`.
- **Cause:** `CategoryCard.swift:795` passes `isPastWeek` for these rows, which feeds `TaskRowCard.swift:352-355`.
- **Fix:** when `isForeseen`, label it with the name only, give it the value "Not here yet, comes after …", and drop "Complete".

**F7. At AccessibilityXXXL, labels are cut and words break mid-word. Minor**
- In the goal editor, **"Delete Tas"** and **"Cance"** are cut at the card's edge: their buttons run to x 398 on a card ending near 386.
- The Smart Add note breaks words mid-word: **"Adde / d W…"** and **"Und / o"**.
- **Evidence:** `sheet-ax-goaleditor.png`, `m-ge1.png`, `sheet-ax-errands.png`, `ax-goaleditor-1.tree.txt`.
- **Cause:** the goal editor's button row (around `TaskRowCard.swift:2240-2252`) and the Smart Add note (`TaskRowCard.swift:3460`, `:3902`).
- **Fix:** let those buttons wrap or stack at full width; at accessibility sizes put Undo under the note.

**F8. Swipe to delete has no VoiceOver action. Minor**
- The rows have no "Delete" custom action. The only VoiceOver route is card Edit ▸ "Delete <task>".
- The revealed trash is labeled only "Delete", without the task's name.
- **Cause:** `SwipeToDelete.swift:62`, `TaskRowCard.swift:456` and `:3315`.
- **Fix:** add `.accessibilityAction(named: "Delete")` on the row (not in past weeks), calling the same `onDelete`. Label the trash "Delete <name>".
- Found by reading the code; XCUITest can't list custom actions.

### 2. Checked and fine
- **Day strip:** label "Today, Thursday, November 26, 2026, day 4 of 7", value "Open" while open, hints for both states (`testDropDownLabels`).
- **Drop-down rows:** "Call the bank" with value "Errands, Saturday". Its check reads "Not done", then "Done" plus Selected. Only the shown group is Selected. Close, Next week, Previous week and escape actions exist (WeekPanel.swift:93-96). Checking one off posts an announcement.
- **Link button:** "Open playlist, Spotify", 44×44. Copy, Edit and Remove Link are VoiceOver actions (LinkViews.swift:33-39). The rename's link field is "Link", with a "Remove link" button (`testLinkButtonLabels`).
- **Day-goal dots:** full day names, "today, not done", Selected on the day being counted, the "Today: 0 of 8 glasses" line, and "Type an amount" at 48×46 (`testDayGoalDotLabels`).
- **Week limit ring:** "Over, 5h of at most 4h".
- **Last Week:** ✓ reads "Close", the group picker is labeled, Go/Drop/Bring name the task and have hints, the card headers have the header trait, and the rows are combined.
- **Offered date:** "Set date to Wednesday, December 30" and "No date" (44pt) with a hint.
- **Reduce Motion (by code):** the drop-down reveal becomes a fade (ContentView.swift:631), the checked-item glide has no animation (TaskRowCard.swift:297), the raccoon and turkey are off (ContentView.swift:1203), and the week pager doesn't slide (WeekPanel.swift:120, :143).
- **Bold Text, Increase Contrast and Reduce Transparency on, in Light and Seasonal:** board, open card and drop-down render without breaking (`ds-*.png`), apart from F4.
- **The 5-minute "hang" in the goal-editor run at AccessibilityXXXL:** this was the audit tool. Re-run without the audit, the app answered in 0.18s.

### 3. Test files
- `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Access/project/TasquelUITests/ReviewAccessUITests.swift`
  - F1: `testDayLimitDotSaysOverNotDone`
  - F2: `testTypedAmountAddReachableAtLargestText`
  - F3: `testNewTapTargetsAreAtLeast44pt`
  - F5: `testDropDownIsModalForVoiceOver`
  - F6: `testForeseenRowSaysNotHereYet`
  - Fine: `testDropDownLabels`, `testLinkButtonLabels`, `testDayGoalDotLabels`
- `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/Access/project/TasquelUITests/ReviewAccessExploreUITests.swift`. These collect evidence and assert little.
  - Audits, trees and screenshots: `testExploreBoardDefault`, `testExploreBoardAX5`, `testExploreGoalEditorAX5`, `testExploreLastWeek` (F4, F7).
  - `ReviewAccessDisplaySettingsUITests.testBoldContrastShapesTransparency` drives the Settings app and turns the settings back off at the end.

### 4. Not checked, or only on a device (phone checklist)
- **Button Shapes:** iOS 26.3's Display & Text Size had no such switch. Turn it on and check that the drop-down rows, Go/Drop/Bring and the link ring look like buttons.
- **Typed amount at AccessibilityL and at XXXL:** in my test, Save Goal sat under the header. Try the small + at each size.
- **VoiceOver order:** with the drop-down open, swipe past its last row. Does focus go into the dimmed cards?
- **Large Content Viewer:** at AccessibilityXXXL, long-press the drop-down's and Last Week's segments. Does a large label appear?
- **With VoiceOver on:**
  - Does the Day-dot hint "Picks the day: plus and minus count for it" make sense?
  - Does the "Checked off in Errands" announcement interrupt anything?
  - Does Last Week opening by itself on a new week move focus to it?
- **Swipe to delete with a finger:** does the trash at a fifth of the width feel reachable? Does the swipe's trash animation feel all right with Reduce Motion on?
- **Contrast in Retro and Seasonal:** check the orange over-limit dot against a kept day's fill. In Retro (yellow vs green) a color-blind user may not tell over from kept.
