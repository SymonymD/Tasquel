## iPad review: Tasquel 1.3 (17)

I tested on the iPad Pro 13-inch (M5) and the iPad Pro 11-inch (M5), both on iOS 26.3. Every run used `-demoData -demoToday 2026-12-16 -smartAddRules`. I resized the app window by dragging its corner from the test (iPadOS windowed apps), which covered the Split View and Slide Over widths. I found no crash or hang. Both findings below showed up on both iPads, so each was seen at least twice.

### Findings

**1. A Tab typed in the Add Task field is saved inside the task's name: Minor**
- **Device:** both iPads, portrait. The iPad's on-screen keyboard has a ⇥ key, and a hardware keyboard's Tab does the same.
- **Steps:** open Errands ▸ Add Task, type `Milk`, press Tab, type `Eggs`, press Return.
- **Expected:** the rename fields treat Tab as Return (`RenameField.submitted`: "Tab on a hardware keyboard: done too"). The Add Task field should do the same, or at least never store a tab.
- **Actual:** the task is named `"Milk\tEggs"` and shows as "Milk      Eggs" with a wide gap. Searching for "Milk Eggs" will not match it.
- **Evidence:**
  - `shots/tab-in-add-field.png` and `shots/tab-in-add-field-added.png`
  - the 11-inch's copies in `shots/ipad11/`
  - `testTabInAddTaskFieldIsNotInTheName` fails on both iPads; the log prints `REVIEW: names with Milk: ["\"Milk\\tEggs\""]`
- **Likely cause:** `Tasquel/TaskRowCard.swift:3826–3835`. `TypedLines.init` splits only on `\.isNewline`, so a Tab is neither a line end nor removed. The add path is `.onChange(of: newTitle)` → `submitTyped` at `TaskRowCard.swift:4893`. The sub-task and item add fields share `TypedLines`, so they very likely have the same bug; I did not test them.
- **Fix:** in the add fields, treat `\t` as a line end the way `RenameField.submitted` does (Tab adds the line). At the least, replace tabs with spaces before saving.

**2. The options panel from a narrow window stays when the window is widened, stretched across the whole width: Minor**
- **Device:**
  - 13-inch: windowed app at 375pt wide, widened to 1032pt
  - 11-inch: 375pt widened to 834pt
- **Steps:**
  1. Make the Tasquel window narrow (Slide Over or phone width).
  2. Open Errands ▸ Add Task, type `Water plants`, tap the type and mode button. The phone's options panel appears in the keyboard's place, which is correct for compact width.
  3. Drag the window wider (or move the Split View divider).
- **Expected:** in a regular-width window the options are a popover (CLAUDE.md, New task field: "On iPad (regular width)… the options are the popover"). The panel should become the popover, or close with the words kept.
- **Actual:** the phone panel stays up, stretched across the full window:
  - Add Task is 984pt wide on the 13-inch and 786pt on the 11-inch;
  - each type and mode button is about 490pt wide;
  - it covers the lower part of the cards.

  It still works, and tapping the type and mode button again puts it away. The next time the options open, they come up as a popover.
- **Evidence:**
  - `shots/resize-panel-2-wide.png`
  - `shots/ipad11/resize-panel-1-narrow.png` and `shots/ipad11/resize-panel-2-wide.png`
  - `testResizeWideWithOptionsPanelUp` fails on the 11-inch: `("786.0") is not less than ("600.0")`. On the 13-inch run the log shows `Add Task … (24.0, 972.0, 984.0, 50.0)`.
- **Likely cause:** `Tasquel/TaskRowCard.swift:5305`. `optionsArePopover` is read only when the options open (`toggleOptions`, line 5307). Nothing watches `horizontalSizeClass` while `optionsPanelUp` is true, and no code anywhere reacts to a size-class change.
- **Fix:** add `.onChange(of: optionsArePopover)` in the add row. When the window turns regular with the panel up, either call `closeOptionsPanel()` and then set `showOptions = true` (the keyboard first), or just close the panel.

### Checked and fine
- **Add row options popover (portrait):** opens as a popover with the keyboard down first. Add Task adds the task, and the keyboard comes back to the field.
- **Rotating with that popover open:** the popover stays fully on screen, and the words and the Repeating pick are kept (both iPads).
- **Bottom row of a long card, landscape, keyboard up:** the task options popup and its date calendar are fully on screen, and Done and Set can be tapped (both iPads). The half-typed add-field text is added when the popup opens, as designed.
- **Custom… reminder:** the add row's Reminder page in landscape has its date and time pickers and Set on screen.
- **Four-column grid:** opened five cards in turn from every column, then rotated. Open cards stay half width and inside the window, and closing one re-lays out the rest without overlap.
- **Window widths:**
  - 725–732pt gives four columns; 660, 408 and 375–380pt give two (the ~720pt line holds);
  - the header mark clears the window controls.
- **Narrow window:** the options appear as the phone-style panel in the keyboard's place, fully inside the window. Add Task adds the task and the keyboard comes back.
- **Narrowing the window with the popover open:** the popover stays inside the window and Add Task still works.
- **Search from the header in landscape (and in a narrow window):** the result sits above the keyboard, and Go opens its card with the task on screen.
- **Swipe right ▸ Move:** the menu of cards is on screen and the task moves.
- **Settings in landscape:**
  - the App Icon carousel is one row of six that slides;
  - Help's search keeps results above the keyboard and keeps the query after rotating to portrait.
- **One window:** confirmed by spec and Info.plist (no New Window), so two-window sync does not apply.

### Test files
`/Volumes/T7/Scratch/applereview-2026-12-16/IPad/project/TasquelUITests/ReviewIPadTests.swift` (class `ReviewIPadTests`, iPad only):

| Test | Covers |
|---|---|
| `testTabInAddTaskFieldIsNotInTheName` | Finding 1 |
| `testResizeWideWithOptionsPanelUp` | Finding 2 |
| `testOptionsPopoverRotatesWithTheWords` | Checked and fine |
| `testBottomRowOptionsWithKeyboardLandscape` | Checked and fine |
| `testCustomReminderInPopoverLandscape` | Checked and fine |
| `testGridOpenCardsInEachColumnAndRotate` | Checked and fine |
| `testSearchGoesToTaskLandscape` | Checked and fine |
| `testSwipeMoveOnIPad` | Checked and fine |
| `testSettingsIconsAndHelpSearchLandscape` | Checked and fine |
| `testNarrowWindowAddRowOptions` | Checked and fine |
| `testWindowWidthsAroundTheColumnLine` | Checked and fine |
| `testResizeNarrowWithOptionsPopoverOpen` | Checked and fine |

Things to know before re-running them:
- The `resizeWindow` helper drags the window corner through springboard coordinates. The window size persists across launches and even across an uninstall, so the 13-inch simulator is now left with a narrow window.
- Run the full-size tests before the resize tests, as the two batches were run here; the resize tests set their own width first.

Logs:
- 13-inch: `shots/run2.log` to `shots/run5.log`
- 11-inch: `shots/ipad11/runA.log` and `shots/ipad11/runB.log`

### Couldn't check in a simulator (phone and iPad checklist)
- With a hardware keyboard, press Escape in the Add Task field and in Search. The app's Escape command takes priority on every text field (`TextInputHooks.swift:91–95`), but only the rename fields respond to it. Does Escape do anything in the add field, and does it still close sheets like Add Category and Settings while a field has focus?
- With a hardware keyboard, press Tab in the Add Task, sub-task and Add Item fields. Does it add the line, or leave a gap as in finding 1?
- Use the floating (small) keyboard with the Add Task field. Where does the bar with the type and mode button, ✨ Smart Add and Done sit, and does it cover the bottom bar?
- With a Magic Keyboard trackpad, two-finger swipe a task left and right (Skip, the trash, Move, Uncheck All). Does the swipe catch, and does hover highlight the bar's buttons?
- Drag a task by its handle down a long open card in landscape. Does auto-scroll feel controllable?
- In real Split View and Slide Over, move the divider while typing. Does the field stay above the keyboard?
