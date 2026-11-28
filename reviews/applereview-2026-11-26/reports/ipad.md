## iPad reviewer report: Tasquel 1.2 (15)

**Devices:** iPad Pro 13" (M5) and 11" (M5), iOS 26.3, windowed-apps mode, light appearance, data from `-demoData` / `-isolatedDataID`. The Mac's load average ran 200–600 the whole time, so each run took about 3 minutes.

Shots folder (SHOTS): `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/IPad/shots`
Copy (COPY): `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/applereview-2026-11-26/IPad/project`

### 1. Findings

**F1. Two windows share one viewed week: paging in one window pages the other. Major**
- **Device:** 13", windowed apps.
- **Steps:**
  1. Launch, go Home, hold the Tasquel icon and pick **New Window** (iPadOS offers it because the generated Info.plist has `UIApplicationSupportsMultipleScenes = true`).
  2. Resize one window narrow.
  3. Tap its **Next week**.
- **Expected:** each window keeps its own week, as Notes and Calendar windows do. A natural use is this week beside next week.
- **Actual:** both windows jump to Week of Nov 30. Reproduced twice:
  - `e13.log`: `titles after Next week in the narrow window: ["Week of Nov 30@466", "Week of Nov 30@438"]`
  - `g13.log`: same result, with the other window still on screen. The other run hit restored windows and proved nothing.
- **Evidence:** test `ReviewIPadWindowUITests/testTwoWindowsKeepTheirOwnWeek` fails at "the other window stays on its own week". Screenshots: `SHOTS/twowin-3-side-by-side.png`, `SHOTS/twowin-4-after-next-in-one.png`.
- **Cause:** every `WindowGroup` scene gets the same `store` (`Tasquel/TasquelApp.swift:25-26`), and the viewed week is `store.selectedDate` (`Tasquel/ChecklistStore.swift:10`, read by `selectedWeek` at :154).
  - Other per-window UI state also lives in that shared store: `highlightedTaskID` (:27), `revealTaskID` (:30), `swipeRowTouch` (:77), `openSwipeRowID` (:79), `keyboardDoneRequests` (:106).
  - From the code (not tested), so the keyboard's Done, a swipe's trash and the reveal from the drop-down would likely act on both windows.
- **Fix:** simplest for 1.2 is to turn multiple scenes off (a scene manifest with `UIApplicationSupportsMultipleScenes` NO). Otherwise move `selectedDate` and the per-window fields into per-scene state (`@State` or `@SceneStorage` in ContentView).

**F2. On iPad, the Add Task field folds away after the type/mode popup. Minor**
- **Device:** 11" portrait and landscape, with the on-screen keyboard and in hardware-keyboard mode.
- **Steps:**
  1. Open Errands and tap +.
  2. Type "Call the plumber" and press Return. The field is empty again with the keyboard up.
  3. Tap the add row's type/mode button, pick One-Time, then tap outside (or Done).
- **Expected:** the field stays open with the keyboard for the next One-Time task. That is how the iPhone behaves, and the app's own `WeekPanelUITests` flow types straight on.
- **Actual:**
  - The keyboard goes down as the popup opens (on purpose, for iPad).
  - When the popup closes, nothing gives the keyboard back, so the empty field folds behind its + ("Add One-Time Task") and the user has to tap + again.
- **Reproduced:** 3 times (probe, b11, c11). The developer's own `WeekPanelUITests/testStripDropsDownTheWeek` fails on iPad at the same step ("Failed to tap 'Add task' TextField").
- **Evidence:** test `ReviewIPadUITests/testAddFieldStaysOpenAfterModePopup`. Screenshots: `SHOTS/addrow-1-popup.png`, `SHOTS/addrow-2-after-popup.png`.
- **Cause:** `Tasquel/TaskRowCard.swift:3801-3810` takes the keyboard away on regular width. Only `onAdd` (:3831-3838) hands it back; `onDone` (:3840) and a tap outside lead to `onChange(of: showOptions)` → `closeFieldIfIdle()` (:3636, :3749).
- **Fix:** remember that the iPad path took the field's keyboard, and set `isFocused = true` when `showOptions` goes false.

**F3. In a half-width lane, swipe to delete's trash covers the task's name. Minor**
- **Device:** 11" landscape, the four-column layout.
- **Steps:** open Work (its lane is about 530pt wide), add "Renew passport and book the flights home", then swipe the line left.
- **Expected:** the name stays readable. The spec keeps the line in place so you can see which task you're deleting.
- **Actual:** the trash is 242pt (a fifth of the 1210pt window), about half the line, and the name reads "…book the fligh". Reproduced 3 times.
- **Evidence:** `SHOTS/lane-trash-long-name.png`, `SHOTS/probe-lane-trash.png`. Test `ReviewIPadUITests/testSwipeTrashInLaneCoversName` fails: 242 > 115.9.
  - The test asserts the suggested fix rather than the spec's "a fifth of the window", which the app does meet.
- **Cause:** `Tasquel/SwipeToDelete.swift:80` sizes the trash from `recognizer.view?.window?.bounds.width` (:207).
- **Fix:** use a fifth of the line's own width (`recognizer.view?.bounds.width`), or cap it at about 96pt.

**F4. In a narrow window, the drop-down's group picker cuts off its words. Polish**
- **Device:** 13", window resized to 375pt.
- **What happens:** the picker reads "One-Ti…" and "Carry…". 375pt is also an iPhone SE's width, so it likely shows there too.
- **Evidence:** `SHOTS/narrow-3-dropdown-goals.png`, via `ReviewIPadWindowUITests/testNarrowWindow` (reproduced twice). Crops that are easier to read: `SHOTS/small/narrow-*-crop.png`.
- **Cause:** `Tasquel/GroupSlicer.swift`, non-Retro branch: five segments in a 343pt segmented `Picker`. Only Retro's version can shrink its words (`minimumScaleFactor`).
- **Fix:** let the segments shrink or size them by their text, or use shorter titles at compact width.

**F5. In windowed mode, the window controls overlap the header's mark. Polish**
- **What happens:** the window's ●●● controls sit on the turkey mark's left feathers. That mark is the "back to this week" button and where the turkey and the What's New pill come out.
- **Evidence:** `SHOTS/narrow-1-board.png`.
- **Fix:** inset the header for the window controls.

### 2. Checked and fine
- **Drop-down, full width:** at most 560pt, centered under the strip in portrait and landscape. It stays down when turned, keeps the group picked, a swipe inside it pages weeks in landscape, and a tap outside closes it (`testDropDownRotationAndSize`).
- **Drop-down, 375pt window:** fits, and all five groups are 49pt tall and tappable (`testNarrowWindow`).
- **Last Week:** a 580pt sheet in both orientations. It opens by itself with `-demoRollUp`, the drop-down's Last Week line reopens it in landscape, and the drop-down goes up (`testLastWeekSheetSize`).
- **Rotating while typing in Add Task** (portrait → landscape → portrait → landscape right): the words and the keyboard stay, and the field stays above the keyboard (`testRotateWhileTyping`).
- **Add row popup from the bottom card on 11" landscape:** the Day row, the Repeat menu (Every Week / Every 2 Weeks / Off) and Add Task are all on screen and tappable, and the task is added (`testRepeatMenuWithKeyboardInLandscape`).
- **Link button's hold menu in landscape:** Copy, Edit and Remove Link are on screen. Edit Link puts the keyboard on the link line, above the keyboard, and Return on the line saves. Also checked in hardware-keyboard mode (`testLinkMenuAndLinkLineLandscape`).
- **Half-width lane:**
  - The goal editor fits, and a Day goal's seven dots and "Today:" line stay in the lane.
  - Return ran Smart Add for a line with a date, and the offered date line (Set Date ✕) stays in the lane and can be tapped (`testLaneDayGoalAndOfferedDate`).
- **375pt window:** two-column grid, a 75pt trash, and Settings fits.

### 3. Test files
- `COPY/TasquelUITests/ReviewIPadUITests.swift`
  - F2: `testAddFieldStaysOpenAfterModePopup`
  - F3: `testSwipeTrashInLaneCoversName`
  - Fine areas: `testLastWeekSheetSize`, `testRotateWhileTyping`, `testDropDownRotationAndSize`, `testRepeatMenuWithKeyboardInLandscape`, `testLinkMenuAndLinkLineLandscape`, `testLaneDayGoalAndOfferedDate`
- `COPY/TasquelUITests/ReviewIPadWindowUITests.swift`
  - F1: `testTwoWindowsKeepTheirOwnWeek`. It uses 13" coordinates; run `xcrun simctl uninstall` first so no windows are restored from an earlier run.
  - F4 and F5 screenshots, plus the narrow-window checks: `testNarrowWindow`. It resizes the window by dragging its corner handle.
- **Simulator state left behind:**
  - The 11" (FC6AB3EA…) is now in hardware-keyboard mode: XCUITest's `typeKey` switched it, so its on-screen keyboard is hidden. Turn that off before re-running the keyboard-height checks there.
  - The 13" (416DB95B…) is in windowed-apps mode with Tasquel windows open.

### 4. Couldn't check in a simulator
- **Escape on a Magic Keyboard:** XCUITest's Escape never reached the app (a rename stayed open), so this is untested.
  - Does Escape cancel a rename and a link-line edit?
  - Does it close the drop-down and Last Week? Neither has Escape handling in the code.
- **Tab:** in a rename, does it move from the name to the link line and back?
- **Trackpad two-finger swipe on a task line:** does the trash appear?
  - `RowSwipePan` (`SwipeToDelete.swift:191`) leaves `allowedScrollTypesMask` at its default, so it probably won't.
  - Does click-and-drag with the pointer open it?
  - Do two-finger swipes page weeks?
- **Pointer hover:** do the day strip, the link button and the trash highlight? The app has no `hoverEffect` anywhere.
- **Link button with a pointer:** does a right-click open Copy, Edit and Remove Link?
- **Two windows side by side, on a real iPad:**
  - Does a check-off in one window show in the other?
  - Does Last Week open by itself in only one window?
  - Does the keyboard's Done in one window end typing in the other?
- **On an iPad running iOS 27.2:** how do the drop-down's reveal and the swipe through weeks inside it feel?
- **Stage Manager on an external display:** at very wide windows, are the grid and the drop-down well placed?
