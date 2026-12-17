## Accessibility review: Tasquel 1.3 (iPhone 17 sim 0B5E2CF4…, iOS 26.3, `-demoData -demoToday 2026-12-16 -smartAddRules`)

I ran the automated audit on 20 screen states, at the default size and at AccessibilityXXXL, in all five looks. I read the accessibility trees and measured contrast from screenshot pixels. Every finding below reproduced at least twice.

### Findings

**1. The new task bar's Done and lit ✨ Smart Add fail contrast in System and Light: Major (WCAG)**
- **Device:** iPhone 17, look light (also System in light mode).
- **Steps:** Open a card ▸ Add Task ▸ type "Dentist on Thursday".
- **Expected:** Text at 4.5:1 or better. Neither is large text: Done is 17pt semibold, Smart Add 15pt semibold.
- **Actual:**
  - Done is system blue (0,136,255) on the keyboard-bar gray: **2.59:1**.
  - The lit "Smart Add" words on their blue-tinted capsule: **2.07:1**.
  - The lit type and mode capsule uses the same blue tint.
  - Other looks: Seasonal Smart Add 3.1:1 and Done 4.1:1; Dark Smart Add 3.8:1. Retro passes (15:1).
- **Evidence:** `testBarTextContrastInLightLook` (fails with 2.585 and 2.066, same in two runs); shots `f-bar-contrast-light.png`, `s-typing-light.png`, `s-typing-seasonal.png`, `s-typing-dark.png`. The audit also flags "Contrast failed: Smart Add" in every bar state.
- **Cause:** `Theme.accent` is `.blue` (Theme.swift:177). It's used for Done (TaskRowCard.swift:5084) and Smart Add (TaskRowCard.swift:5420/5438).
- **Fix:** For text on the bar, use the deeper blue already kept for small text (`Theme.pastDayDateLight` #0060DF, Theme.swift ~209), and a deeper Seasonal accent. Or make the lit capsule's fill lighter.

**2. VoiceOver stops on two blank elements around the Add Task field: Minor (Rejection-risk class: unlabeled elements)**
- **When:** Any state with the card open (rest, focused, typing, options), in every look and text size.
- **Expected:** VoiceOver goes Errands ▸ "1 of 4 complete" ▸ Add task ▸ Groceries.
- **Actual:** There's an unlabeled element 338×8pt just above the field and another 338×12pt just below it. The audit reports "Element has no description" and "Hit area is too small" for both. VoiceOver says nothing on each.
- **Evidence:** `testAddTaskFieldHasNoBlankVoiceOverStops` (fails: 2 blanks at y=217 and y=259; 3 runs); shot `f-blank-stops.png`; the `s-*.tree.txt` files.
- **Cause:** TaskRowCard.swift:4527 and :4531. The scroll markers `Color.clear…id(panelFieldID/panelEndID).accessibilityHidden(true)` sit inside the open card. The app's own comment (TaskRowCard.swift:173, :4517) says the card's `accessibilityHidden(false)` undoes `accessibilityHidden(true)`.
- **Fix:** Use `.hiddenFromVoiceOver()` on both markers.

**3. At accessibility text sizes the new task's options sheet has no Cancel: Minor (Voice Control and Switch Control)**
- **Device:** iPhone 17, AccessibilityXXXL.
- **Steps:** Open Errands ▸ Add Task ▸ type "Dentist on Thursday" ▸ tap the type and mode button.
- **Expected:** A Cancel back to typing, as the panel's bar has at normal sizes. The existing task's popup at the same size has Done.
- **Actual:**
  - The options open as a full-height sheet (by design, `optionsArePopover`, TaskRowCard.swift:5305).
  - The keyboard and the bar are gone, so there's no Cancel, Close or Smart Add.
  - Add Task, which adds the task, is the only button.
  - A swipe down does dismiss the sheet and keeps the words, so it can be recovered. But "tap Cancel" in Voice Control has nothing to match, and a sighted large-text user sees no way back.
- **Evidence:** `testOptionsSheetHasCancelAtLargestText` (dismiss buttons=[]; 2 runs plus the `-uiState` survey); shots `f-ax-options-sheet.png`, `s-options-ax.png`, `f-ax-options-sheet-swiped.png`.
- **Fix:** Add a Cancel toolbar button or a top-row button in `optionsPicker(inPanel: false)` when it's shown as a sheet.

**4. App Icon names are under 4.5:1: Polish**
- **Where:** Settings ▸ App Icon. The names of icons that aren't picked ("Tasquel", "Light", …) are caption text in `Color.secondary`: **3.44:1** on white. The audit flags "Contrast failed: Light".
- **Cause:** SettingsSheet.swift:648. The app's own `Theme.textSecondary` (6.4:1) exists for exactly this case.
- **Evidence:** shot `s2-appicon.png`.

### Checked and fine
- The bar's labels:
  - The type and mode button reads "New task options: Goal, Repeating, …", following the reading.
  - Smart Add's value is "Words read" when lit; it is disabled with the hint "Type a task first" when empty.
  - Done and Cancel have hints.
- The Smart Add card is one element, "Smart Add preview: … Return adds it this way."; the quip isn't read.
- Options panel:
  - Selected is set only on the picked type, mode and days; days read "One of its days".
  - TYPE and AFTER THIS WEEK are marked as headers in code.
  - Reminder says its alert; Time says time and alert.
- A dimmed Reminder's value is "Needs a day, a date or a time", and a tap announces why. A weekly goal shows no Time or Reminder (by design).
- With the options panel up at the default size, the bar's Cancel, Smart Add and type button can be hit, and Cancel brings the keyboard back with the words kept.
- Search:
  - The field is labeled "Search", and Close Search is there.
  - Each result is one button (name plus card and week).
  - At AXXXL the results wrap and stay readable.
- The App Icon carousel: each icon has a label, and the picked one has Selected plus a ring, so it doesn't rely on color.
- Swipe actions are VoiceOver custom actions in code: Delete, Skip, Move to <card> for each card, Uncheck All (SwipeToDelete.swift:147). Move Up/Down exist in edit mode.
- A passed time is spoken as "time passed" (TaskRowCard.swift:1687), so it doesn't rely on orange alone.
- Reduce Motion in code: the panel fades instead of sliding (AddRowAccessory.swift:94), Smart Add's growth eases without the bounce (AddRowAccessory.swift:284), and the row icons fade.
- At AXXXL, the bar's controls are capped at xxxLarge and stay in one row. The Reminder page, the task popup and the panel all scroll, and Add Task stays pinned and reachable.
- Retro passes contrast throughout, and Dark's Done passes (5.2:1).
- Audit false positives I set aside:
  - The day-strip numbers (Dynamic Type and contrast).
  - Clipped zero-width Smart Add text inside the button.
  - Search results measured below the visible list.
  - Keyboard prediction cells.

### Test files
- `/Volumes/T7/Scratch/applereview-2026-12-16/Access/project/TasquelUITests/ReviewAccessFindingsUITests.swift`
  - Findings: Finding 1 is `testBarTextContrastInLightLook`, Finding 2 is `testAddTaskFieldHasNoBlankVoiceOverStops`, Finding 3 is `testOptionsSheetHasCancelAtLargestText`. All three fail now.
  - Fine areas: `testBarLabelsSayWhatTheyAre`, `testOptionsPanelTraits`, `testOptionsPanelBarButtonsAreHittable`, `testWeeklyGoalOptionsHaveNoTimeOrReminder`, `testDimmedReminderSaysWhy`. All pass.
- `/Volumes/T7/Scratch/applereview-2026-12-16/Access/project/TasquelUITests/ReviewAccessSurveyUITests.swift`: the audit, tree and screenshot survey of every `-uiState` state, at both sizes and in all looks. It only collects issues and never fails.
- `/Volumes/T7/Scratch/applereview-2026-12-16/Access/project/TasquelUITests/ReviewAccessSurvey2UITests.swift`: the same survey for search, the drop-down and App Icon.
- Logs (`run-survey.log`, `run-findings2…5.log`), screenshots and trees are in `/Volumes/T7/Scratch/applereview-2026-12-16/Access/shots`.

### Not covered (ran out of time)
- I didn't toggle Reduce Transparency, Increase Contrast, Bold Text or Button Shapes in the Settings app. The task popup is translucent glass with rows showing through (`s-taskoptions.png`), so it's worth checking under Reduce Transparency.
- I didn't check the Skip countdown or Bring Back with VoiceOver.
- I didn't measure Help's pictures for contrast.
- The App Icon items show as a Button nested in a Button in the tree (SettingsSheet.swift:619–664). VoiceOver may stop on each one twice; check it on a device.

### Phone checklist (can't check in a simulator)
- With VoiceOver on, swipe through an open card: do you hear silence just above and below Add Task?
- With VoiceOver, use the rotor's Actions on a task row: are Delete, Skip, Move to… and Uncheck All all there, and does each work?
- Turn on Voice Control and say "tap Done", then "tap Add Task" with the options panel up: does it pick the right control or show numbers?
- At the largest text size, open a new task's options: is it obvious how to get back to typing?
- With Reduce Motion on, type "run 5 miles a week": does ✨ grow without the bounce, and does the panel fade in rather than slide?
- With Reduce Transparency on, open a task's type and mode popup: is it opaque and easy to read?
- In bright light with the System look, can you read the bar's blue Done and ✨ Smart Add?
