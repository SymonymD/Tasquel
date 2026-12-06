# Less Clutter in a Card: Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A card opens to its tasks rather than a wall of list items. Add Task sits at the top, new tasks land there, and the field being typed in grows while it has the keyboard.

**Architecture:** Store rules in `ChecklistStore` decide where a task goes and when lists fold, with unit tests. `ExpandedCategoryContent` (CategoryCard.swift) and `AddTaskRowCard` (TaskRowCard.swift) handle the layout and the order while typing. ContentView's close paths call the fold. The typing size reuses the open card's font helpers with a `scale`.

**Tech Stack:** SwiftUI, iOS 26+, Swift Testing (unit), XCTest UI tests, Xcode 27.2.

**Spec:** `docs/plans/2026-12-04-less-clutter.md`

## Global Constraints

- The user chose approach A: new tasks land on top, drag still moves anything anywhere, existing cards keep their order, and no "added on" date is stored.
- Pinned tasks stay above everything else (`Category.orderedTasks` already shows them first).
- A fold follows today's rule: it's saved, later weeks' untouched copies follow (`fold(_:from:folded:in:)`), it isn't an edit, and it keeps a delete's Undo.
- Only lists fold. List items aren't moved: Add Item stays at the bottom of a list.
- Copies the week makes itself keep their source's order: carried, repeating and synced copies, next dates (`placeNextDates`, `markUnpaidBills`) and week-start moves (`keepDatesAfterWeekShift`).
- Typing scale: 1.15 (the same step as `expandedCardScale`), and 1 at accessibility text sizes.
- Tests and throwaway data never go online. UI runs go on "Tasquel 27" (04495860-54BA-40BE-B8AA-B9E3718C1458) only, never overlapping a compile. Commands carry `caffeinate -dims`.
- Nothing is committed until the user asks.

## Review Focus

1. **A list item found by search, inside a folded list.** Showing it from search or the drop-down must open the list, or the item stays hidden. (Task 3)
2. **Closing a card while typing in its Add Item field.** The typed item is added before the list folds. (Task 3)
3. **Closing a card in next week's unsaved preview.** It must not save the week just to fold its lists. (Task 3)
4. **Reopening a card within a moment of closing it.** The delayed fold mustn't fold lists that are already back on screen. (Task 3)
5. **A delete's Undo across a close.** A delete, then closing the card, then Undo: the delete is undone and the fold stays. (Task 3)

---

### Task 1: New tasks land on top (store)

**Files:**
- Modify: `Tasquel/ChecklistStore.swift`: `addTask(categoryID:title:mode:type:)` (~2953), `addTask(_:toWeekStarting:categoryNamed:…)` (~2997), `addTask(_:categoryID:)` (~3021), `placeMoved(_:into:of:)` (~3119), `bringIntoCurrentWeek` (~3254), the user's date move (~2043)
- Modify: `Tasquel/ParsedTask.swift`: `placeParsedTask(_:categoryID:weekStart:)` (~104) and its `addTask` calls (~196–215)
- Modify: `Tasquel/TaskRowCard.swift`: `AddTaskRowCard`'s line pass (`submitTyped`, `addTask(_:keepTyping:)` ~4778/4830)
- Test: `TasquelTests/LessClutterTests.swift` (new)

**Interfaces:**
- Produces: `private func insertNew(_ task: ChecklistTask, into ci: Int, of wi: Int, after anchor: UUID? = nil)`. It inserts right after `anchor`'s task when that's in the card, else at index 0.
- Produces: `addTask(_ task: ChecklistTask, categoryID: UUID, after anchor: UUID? = nil) -> UUID?`.
- Produces: `addTask(_:toWeekStarting:categoryNamed:isEdit:keepsUndo:onTop: Bool = false)`. `onTop` is true from `placeParsedTask` and from the user's date move (~2043); every app-made caller keeps false and appends as today.
- Produces: `placeParsedTask(_:categoryID:weekStart:after: UUID? = nil)`.

- [ ] **Step 1: Write the failing tests** in `LessClutterTests` (a `makeIsolatedStore()` with a card holding a pinned `P`, then `A` and `B`):
  - `newTaskGoesFirstAmongUnpinned`: `addTask(categoryID:title: "C")` → `orderedTasks.map(\.title) == ["P", "C", "A", "B"]`.
  - `pastedLinesKeepTheirOrder`: `x = addTask(X)`, then `addTask(Y, categoryID:, after: x)` → `["P", "X", "Y", "A", "B"]`.
  - `movedTaskLandsOnTop`: `moveTask(categoryID: card1, taskID: B, to: card2)` with card2 `[Q]` → card2 `["B", "Q"]`.
  - `broughtTaskLandsOnTop`: a past week's unfinished task, `bringIntoCurrentWeek(… mode: .carryOver)` → first in this week's card.
  - `passedDayTaskLandsOnTopOfNextWeek`: `placeParsedTask` with a weekday that has gone by (TestClock midweek) → first in next week's card.
  - `nextDateKeepsItsPlace`: a monthly date whose next one is placed by `placeNextDates` → last in its card (app-made, not moved).
  - `laterWeekFollowsTheNewOrder`: a saved next week, a new carry-over task added this week → next week's untouched copy is first there after sync.
- [ ] **Step 2: Run them and see them fail**
  Run: `caffeinate -dims xcodebuild test -project Tasquel.xcodeproj -scheme Tasquel -destination id=CD09B513-9A34-4128-8273-FE816407817C -only-testing:TasquelTests/LessClutterTests`
  Expected: FAIL on the order assertions (the `after:`/`onTop:` arguments don't compile until Step 3; write those tests with them, and see the compile error first).
- [ ] **Step 3: Implement** `insertNew` and use it at the user-add sites listed above. In `AddTaskRowCard`, keep a `lineAnchor: UUID?` for one `submitTyped` pass: the ID placed by the previous line, cleared when the pass ends. Pass it to `placeParsedTask(…, after:)`.
- [ ] **Step 4: Run the tests and the whole unit suite**
  Run: the same command without `-only-testing`. Expected: `LessClutterTests` pass, and every other test passes except the known issue. Update any test that expected an append for a user add, naming each one in the report.
- [ ] **Step 5: No commit** (the user commits when they ask).

### Task 2: Add Task at the top of an open card

**Files:**
- Modify: `Tasquel/CategoryCard.swift`: `ExpandedCategoryContent.body` (~786–840): the add row's `VStack` goes above the `ForEach`, its `.padding(.top, 8 …)` becomes `.padding(.bottom, 8 * expandedCardScale)`. Also `listedTasks` (~776): tasks added while frozen go first (`added + frozen`), and the doc comments.
- Modify: `Tasquel/TaskRowCard.swift`: `AddTaskRowCard.body` (~4035–4055): `addNoteMessage` goes after `addRow`, under the field. `keepFieldInView`/`cardGridScroll` keep the field in view, not the new task below it. Update the comments that say "above the field".
- Test: `TasquelUITests/LessClutterUITests.swift` (new). Also update the position assertions in `SmartAddUITests` (`testMessageSitsUnderTheAddedTask`, `testFieldStaysInViewAfterTallAdd`, `testNextTaskTakesTheMessageAway`) and any other test that finds Add Task below the tasks.

**Interfaces:**
- Consumes: Task 1's on-top insert (a new task is first in `category.tasks` among unpinned).

- [ ] **Step 1: Write the failing UI tests** (`-demoData -demoFirstCard Fitness`, open Fitness):
  - `testAddTaskIsAtTheTop`: `app.addTaskField.frame.maxY < ` the first task name's `minY`.
  - `testNewTaskShowsUnderTheField`: type `"Buy stamps\n"`; "Buy stamps" `minY > field.frame.maxY`, and it's above every other task name in the card.
  - `testSmartAddNoteSitsUnderTheField` (`-smartAddRules`): Smart Add "run 3x per week"; the note's frame lies between the field and the new task.
- [ ] **Step 2: Run them and see them fail**
  Run: `caffeinate -dims xcodebuild test … -destination id=04495860-54BA-40BE-B8AA-B9E3718C1458 -parallel-testing-enabled NO -only-testing:TasquelUITests/LessClutterUITests`
  Expected: FAIL (the field is below the tasks).
- [ ] **Step 3: Implement** the moves above.
- [ ] **Step 4: Run** `LessClutterUITests`, `SmartAddUITests`, `AddTaskUITests`, `DuplicateUITests`, `KeyboardUITests`, `DesignConsistencyUITests`. Expected: all pass, with the updated SmartAdd position tests.
- [ ] **Step 5: No commit.**

### Task 3: Closing a card folds its lists

**Files:**
- Modify: `Tasquel/ChecklistStore.swift`: a new `foldLists(categoryID:)` beside `setListFolded` (~3382).
- Modify: `Tasquel/ContentView.swift`: `collapseCategory(_:)` (~2922) and `collapseAllCards()` (~1434), plus `showInCard(_:)` (~663) and `showTask` (~2439) for Review Focus 1.
- Test: `TasquelTests/LessClutterTests.swift`, `TasquelUITests/LessClutterUITests.swift`.

**Interfaces:**
- Produces: `func foldLists(categoryID: UUID)` on `ChecklistStore`. It folds every unfolded list in that card of the viewed week through `fold(_:from:folded:in:)` (in `weeksBeforeDelete` too), then calls `save(keepsUndo: true)` once. It does nothing in a past week or in a week that isn't saved yet (check `storedWeekIndex(startingOn:)`; never `editableSelectedWeekIndex()`, which saves a preview).
- Produces: in ContentView, `foldListsAfterClosing(_ keys: [CategoryLayoutKey])`. It maps each key to its category in `store.selectedWeek` (`categoryKeys(for:)`) and, 0.8 s later (the open content's fade, `keepsOpenContent`), calls `foldLists` for each card still closed.

- [ ] **Step 1: Write the failing tests:**
  - Unit `foldListsFoldsEveryList`: a card with two open lists and a checkbox → after `foldLists`, both lists `isListFolded`, the checkbox unchanged, and next saved week's untouched copies folded.
  - Unit `foldListsLeavesAPreviewUnsaved`: view next week (unsaved preview), `foldLists` → `weeks` count unchanged.
  - Unit `foldListsKeepsUndo`: delete a task, `foldLists`, `undoLastDelete()` → the task is back and the lists stay folded.
  - UI `testClosingACardFoldsItsLists` (Errands): Groceries' items show; close Errands; reopen → "Oat milk" doesn't exist, and `app.buttons["Expand list"]` does.
  - UI `testTypedItemIsKeptWhenTheCardCloses`: open Groceries' Add Item, type "Butter", close the card, reopen, expand → "Butter" exists.
  - UI `testQuickReopenKeepsTheListOpen`: close and reopen Errands within 0.3 s → "Oat milk" still exists.
  - UI `testSearchOpensAFoldedList`: fold Groceries, search "Oat", tap the result → "Oat milk" exists.
- [ ] **Step 2: Run them and see them fail** (the unit and UI commands above, `-only-testing` the new tests). Expected: FAIL (`foldLists` doesn't exist; lists reopen unfolded).
- [ ] **Step 3: Implement** `foldLists` and `foldListsAfterClosing`. Call it from `collapseCategory` and `collapseAllCards`, but not from Edit's collapse, which reopens the cards. In `showInCard`/`showTask`, when the revealed task is a folded list, call `store.setListFolded(… folded: false)` before `revealTaskID` is set.
- [ ] **Step 4: Run** the new tests, `CheckedItemsUITests`, `WeekPanelUITests` and the unit suite. Expected: all pass.
- [ ] **Step 5: No commit.**

### Task 4: What you're typing in grows

**Files:**
- Modify: `Tasquel/TaskRowCard.swift`:
  - the sizing block (~9–70): `typingScale`, and a `scale` parameter on `View.expandedCardFont` and `Font.expandedCardControl(_:)`;
  - the add field (~4192–4207), Smart Add (`smartAddButton` ~4380) and its options button (~4240);
  - the sub-task field (~582);
  - the task rename (~423);
  - the item rename (~3644).
- Modify: `Tasquel/TaskOptionsPicker.swift`: `TaskOptionsLabel` gains `scale: CGFloat = 1`.
- Test: `TasquelUITests/LessClutterUITests.swift`.

**Interfaces:**
- Produces: `let typingScale: CGFloat = 1.15`, and `func typingScale(_ typing: Bool, _ size: DynamicTypeSize) -> CGFloat` (1.15 while typing below `.accessibility1`, else 1).
- Produces: `Font.expandedCardControl(_ style: UIFont.TextStyle, scale: CGFloat = 1)` and `View.expandedCardFont(_:weight:design:scale:)`.

- [ ] **Step 1: Write the failing UI tests:**
  - `testAddFieldGrowsWhileTyping`: open the field, type "B" (one letter, so it stays when the keyboard goes); `h1 = field.frame.height`; tap the keyboard's Done; `XCTAssertGreaterThan(h1, field.frame.height * 1.08)`.
  - `testRenameGrowsWhileTyping`: the name's text height `h0`, tap it, `XCTAssertGreaterThan(app.textFields["Task name"].frame.height, h0 * 1.08)`.
  - `testNoGrowthAtAccessibilitySizes` (`-UIPreferredContentSizeCategoryName UICTContentSizeCategoryAccessibilityL`): the field's height while typing is within 2pt of its height after the keyboard goes.
- [ ] **Step 2: Run them and see them fail.** Expected: FAIL (heights equal).
- [ ] **Step 3: Implement.** Each field uses `scale: typingScale(isFocused, dynamicTypeSize)`. Smart Add and `TaskOptionsLabel` in the add row take the add field's scale. The size changes inside `withAnimation(reduceMotion ? nil : .snappy(duration: 0.2))` keyed on the focus.
- [ ] **Step 4: Run** the new tests and `SwitcherStudy1201UITests` (Accessibility L), `KeyboardUITests`, `SmartAddUITests`. Expected: all pass.
- [ ] **Step 5: No commit.**

### Task 5: Words, docs and the whole check

**Files:**
- Modify: `Tasquel/HelpSheet.swift`:
  - "Adding Tasks" (line 52): "Tap Add Task at the top of an open card… New tasks go first, under any pinned ones."
  - "Closing the Keyboard" (line 55): add "or tap anywhere outside the field".
  - The lists entry: add "A list folds when its card closes."
- Modify: `Tasquel/FeatureAnimations.swift` and `Tasquel/TourAnimations.swift`: where a drawn open card shows its add row below the tasks, draw it on top.
- Modify: `CLAUDE.md`:
  - "Add task row", "Folding lists" and "Keyboard Done" (with today's tap-outside and the What's New pill's 11pt and no "?");
  - `WhatsNew.swift`'s row (pill size).
- Modify: `docs/plans/2026-11-29-release-1.3.md`: a scope-log line.

- [ ] **Step 1:** Make the edits above. Check the tour drawings with the DesignTour screenshots (`run-tour.sh`, light and Retro).
- [ ] **Step 2:** Run the full unit suite and the full iPhone UI suite. Expected: the same 3 known failures as on 2026-12-04 (`testLongItemWrapsWithListsBelow`, `testRollUpOnNewWeek`, `testNextWeekFromTheAddRow`), nothing new. Re-run anything else once before calling it flaky.
- [ ] **Step 3:** Build and install on the phone, guarding on BUILD SUCCEEDED, then the stack check (open each card). Write the phone checks for the user: close and reopen Errands; add a few tasks; type and watch the field grow.
- [ ] **Step 4: No commit;** the user is asked.
