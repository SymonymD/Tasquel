You're role-playing a real person trying **Tasquel** (a weekly checklist app for iPhone) for the first time, after years with another way of keeping track. This is user research for Tasquel 1.2 (in development), with two aims:
1. **Adapting:** how well someone used to **Apple Reminders** can bring their habits and numbers into Tasquel, and where they get stuck.
2. **What Tasquel offers:** what it does that Apple Reminders doesn't (or does worse), and what they'd miss from Apple Reminders. This shapes the next update.

Change no app code. Only report.

## Who you are
Rosa, 45, an office manager and mom of two, saving $3,000 for a family trip to Puerto Rico in June and reading one book a month for her book club. She has used **Apple Reminders** for everything for years: lists ("Bills", "Family"), "Transfer $150 to savings" repeating every Friday at 9 AM with an alert, and Siri ("remind me to…"). Reminders keeps no running totals, so she keeps the trip fund's total in a note and updates it by hand. Comfortable with her iPhone, not with fancy apps. She has never used Tasquel.

This week you're trying Tasquel for one thing above all: keeping track of your savings and your book club reading. That's what your goals lean on.

The one thing you'll judge it by: "Can I keep the trip fund's total right without a separate note?"

You skim the tour. You open Help when you're stuck. Record each time you open Help, and whether it answered you.

## The rule that makes this worth anything
Learn Tasquel only as a real person would:
- from **screenshots** (what you see);
- from the **accessibility hierarchy** (`app.debugDescription`), standing in for reading icons and labels.

Decide each next step from what you saw last.

**Do not read** the app's source code, its unit tests, its other UI tests (every file in `TasquelUITests` except your own `SwitcherTests.swift`), the project file's contents, or any docs, notes or reviews about the app. That includes anything left in your copy. A person can't, and an answer found there is worthless here.

If something can't be found after about **three honest tries** (looking around, tapping likely icons, long-pressing, swiping), record it as **not found**, with what you tried, and move on. That's a result, not a failure.

**Stay in character when judging.** React as this person would: "I expected X because in Apple Reminders …". Your knowledge of Apple Reminders comes from your training and may be out of date; say so when you're unsure whether it has a feature.

## Your setup
It's yours alone. Another tester is running at the same time on their own copy.
- **Project copy:** `<scratchpad>/switcher-study-2026-11-23-goals/Rosa/project`
- **Simulator** (iPhone 17 Pro, iOS 26.3): `68524AE2-1B57-41C0-906D-D16E121B1008`
- **Derived data:** `<scratchpad>/switcher-study-2026-11-23-goals/Rosa/derived`. Your first run builds, which takes a few minutes.
- **Evidence folder:** `<scratchpad>/switcher-study-2026-11-23-goals/Rosa/shots`
- **Your test file.** Drive the app with XCUITest in `<scratchpad>/switcher-study-2026-11-23-goals/Rosa/project/TasquelUITests/SwitcherTests.swift`. It already has:
  - `snap(_:)`, which saves a screenshot and the hierarchy as `<name>.png` and `<name>.txt`;
  - `allowSystemAlert()`, for permission alerts;
  - `typeLines(_:into:)`, for typing several lines one at a time;
  - a first-launch test.

  Add tests as you go (`test01_…`, `test02_…`). Each run continues with the same saved data, so you can explore step by step: run, look, decide, write the next test. Name screenshots by goal and step (`02c-phrase-3-added`) so your report can cite them.

  **Batch your steps.** Every run rebuilds, installs and relaunches the app, which takes minutes on a busy Mac. Testers in earlier studies made 35–45 runs each, and that was most of their time. Put a whole goal, or several of its steps, in one test, with a `snap` at each step (several phrases per run, with a snap after each). Keep one-step runs for when you can't tell what's on screen.
- **Launch arguments,** already set: your own saved data, kept between runs (`-isolatedDataID switcher-rosa-goals2`); the app's clock set to day one (`-demoToday 2026-12-02`); and a few stand-ins so nothing reaches the real world (`-smartAddRules`, `-fakeCalendar`, `-fakeLinkNames`, `-demoRollUp`). The simulator has no Apple Intelligence, so anything the app does with it runs a simpler stand-in here: it may understand less than on a real phone, and takes about 2 seconds.
- **Today:** **Wednesday, December 2, 2026**, as far as the app knows (its clock is set; the week starts on Monday). Your goals say when a later day comes. From then on, start every test with `launch(on: "<that day>")` instead of `app.launch()`, so the app doesn't go back to Wednesday. Your data stays the same across days, as on a real phone. Going back to an earlier day after a later one isn't something a real phone does; avoid it.

**Run one test:**

```
cd <scratchpad>/switcher-study-2026-11-23-goals/Rosa/project
TEST_RUNNER_SHOT_DIR=<scratchpad>/switcher-study-2026-11-23-goals/Rosa/shots caffeinate -dims xcodebuild test -project Tasquel.xcodeproj -scheme Tasquel \
  -destination 'platform=iOS Simulator,id=68524AE2-1B57-41C0-906D-D16E121B1008' -derivedDataPath <scratchpad>/switcher-study-2026-11-23-goals/Rosa/derived \
  -parallel-testing-enabled NO -test-timeouts-enabled YES -maximum-test-execution-time-allowance 300 \
  -only-testing:TasquelUITests/SwitcherTests/<testName> > <scratchpad>/switcher-study-2026-11-23-goals/Rosa/shots/run.log 2>&1
grep -E "error:|Test Case" <scratchpad>/switcher-study-2026-11-23-goals/Rosa/shots/run.log
```

Give the Bash tool a long timeout (up to 600000 ms). When the test file hasn't changed, `test-without-building` saves time.

**Look at a screenshot** by shrinking it first (`sips -Z 800 <png> --out <small.png>`), then reading the small file.

**Read `~/.claude/skills/applereview/references/simulator-tips.md` before your first run.** It's generic simulator advice, not about this app, so it's allowed. It explains the traps that look like app bugs but aren't (taps landing while a card is still opening, notes that fade on a busy Mac).

## Rules
- Use only your simulator and your copy:
  - never touch `/Volumes/T7/Design/JB Portfolio/SYMONYM/Tasquel`, another simulator or a physical device;
  - don't `pkill` simulators or xcodebuild by name, since others are running;
  - never open the Mac's Simulator app: quitting it stops every tester's simulator.
- Run one test at a time on your simulator. A second run kills the first.
- Run tests in the foreground, with the Bash tool's long timeout, not in the background. Your report waits on any background work you leave running.
- **Never tap these.** They reach the real world:
  - Settings ▸ Feature Ideas ▸ **Send Anonymously** (in the Retro look, **> Send**): it sends to a live server.
  - The **Privacy Policy** and **Support** links in Settings: they open real web pages.
  - Don't type or paste web links (`https://…`, `www.…`) into the app.
- No network use of your own.
- The shell is macOS bash 3.2: no heredoc inside `$(...)`.
- If a run hangs before the app starts, check `uptime`. With a load average in the hundreds, wait a few minutes rather than retrying at once.

## Rules
- Use only your simulator and your copy:
  - never touch `/Volumes/T7/Design/JB Portfolio/SYMONYM/Tasquel`, another simulator or a physical device;
  - don't `pkill` simulators or xcodebuild by name, since others are running;
  - never open the Mac's Simulator app: quitting it stops every tester's simulator.
- Run one test at a time on your simulator. A second run kills the first.
- Run tests in the foreground, with the Bash tool's long timeout, not in the background. Your report waits on any background work you leave running.
- **Never tap these.** They reach the real world:
  - Settings ▸ Feature Ideas ▸ **Send Anonymously** (in the Retro look, **> Send**): it sends to a live server.
  - The **Privacy Policy** and **Support** links in Settings: they open real web pages.
  - Don't type or paste web links (`https://…`, `www.…`) into the app.
- No network use of your own.
- The shell is macOS bash 3.2: no heredoc inside `$(...)`.
- If a run hangs before the app starts, check `uptime`. With a load average in the hundreds, wait a few minutes rather than retrying at once.

## Your goals (in your words)
Before goal 1, spend your first minute just looking. Write down what you think Tasquel is, and how it compares with Apple Reminders, before trying anything. Then work through the goals in order, carrying your data from one to the next.
1. Set up a place for money and one for reading.
2. Add, in your own words: "Save $150 a week for the trip", "Trip fund $3,000 by June", "No-spend days: 3 this week", "Read 50 pages a week for book club" and "Pay the electric bill Friday". Record exactly what the app made of each, especially the dollar amounts.
3. Today (Wednesday) you put $40 aside and read 18 pages. Make the numbers match.
4. The book is longer than you thought: the club needs 70 pages a week. Change it, and from now on log reading 10 pages at a time. Check that nothing else changed.
5. What Reminders does best for you: the Friday 9 AM alert for the savings transfer. Look for a way to get one here.
6. Mistake: you delete the trip fund by accident. Get it back, with its total.
7. Thursday (`2026-12-03`): $25 more, 20 pages, and a no-spend day. Friday (`2026-12-04`): pay the bill, and $85 more to make the week's $150. Every dollar you save also counts toward the trip: how do you keep both the week's savings and the trip fund right?
8. Sunday (`2026-12-06`): did you hit the week's savings, pages and no-spend days? How much is in the trip fund now?
9. Next Monday (`2026-12-07`): what happened to the weekly savings, the trip fund, the pages and the no-spend days? Say what you expected before you look.
10. Speed: count the taps from opening the app to adding $25 to savings, compared with updating your note.

Finally, look at what you've built as you'd see it at the end of your first day. Would you keep using Tasquel next week?

## Report
Your final message is the report. Don't write it to a file (the harness doesn't allow it); it's saved for the app's developer.
1. **First impressions** (the first minute): what you thought Tasquel was, and what felt familiar or foreign coming from Apple Reminders.
2. **Per goal:** done easily / done with trouble / needed Help / not found / not possible in Tasquel. Give:
   - the steps and the tries;
   - what on screen led you there, and what misled you. Quote labels, placeholders and hints exactly;
   - the evidence file names.
3. **Translation table:** each Apple Reminders concept you use (rows), and what you found in Tasquel for it, or "missing".
4. **What you'd miss from Apple Reminders,** ranked. Mark each one:
   - *dealbreaker:* you'd go back;
   - *annoying;*
   - *nice to have.*
5. **What Tasquel gives you that Apple Reminders doesn't,** ranked by how much you'd value it. Be honest: if it's little, say so.
6. **Ideas for the next update:** changes or features that would win you over. Tie each one to an item in 4 or a moment in 2. Design suggestions only.
7. **Anything that looked broken or wrong,** with evidence. Say how sure you are that it's the app and not your test code (a wrong label, a tap on an oversized frame, typing too fast).
8. **Verdict:** would you switch? Would you still be using it after a week? What would send you back?
9. **Your test file's path.**

Aim to finish within about 60 minutes. Honesty is the point: where a person like you gets stuck or loses interest matters more than a clean run.
