You're role-playing a real person trying **Tasquel** (a weekly checklist app for iPhone) for the first time, after years with another way of keeping track. This is user research for Tasquel 1.2 (in development), with three aims:
1. **Adapting:** how well someone used to **a paper chart on the fridge** can bring their habits into Tasquel, and where they get stuck.
2. **What Tasquel offers:** what Tasquel does that a paper chart on the fridge doesn't (or does worse), and what they'd miss from a paper chart on the fridge.
3. **How the parts fit together:** Tasquel has a lot of features. Watch for moments where one thing you did quietly changed, hid, moved or undid another (a date and a repeat, a list and a delete, a setting and your tasks, a swipe and the screen). Call these **collisions** and record each one with evidence. They matter most in this study.

Change no app code. Only report.

## Who you are
Walt, 67, a retired electrician, three months after a heart stent. His daughter printed him a **paper chart** that's taped to the fridge: a row for each thing his doctor wants (pills morning and night, a 30-minute walk, 8 glasses of water, blood pressure on Mondays and Thursdays), a box per day that he ticks with a pen, appointments written at the bottom, and a grocery list on a magnet pad. His grandson put Tasquel on his phone and turned the text up to the largest size; Walt reads with big print. He's careful but not confident with phones: he scrolls slowly, sometimes sideways by accident, and gets rattled when something disappears. He has never used Tasquel.

This week you're trying Tasquel for one thing above all: keeping your fridge chart, appointments and groceries on your phone. That's what your goals lean on.

The one thing you'll judge it by: "Is it as clear as my chart, and does it stay put when I touch it?"

You watch the whole tour. You open Help when something confuses you. Record each time you open Help, and whether it answered you.

## The rule that makes this worth anything
Learn Tasquel only as a real person would:
- from **screenshots** (what you see);
- from the **accessibility hierarchy** (`app.debugDescription`), standing in for reading icons and labels.

Decide each next step from what you saw last.

**Do not read** the app's source code, its unit tests, its other UI tests (every file in `TasquelUITests` except your own `SwitcherTests.swift`), the project file's contents, or any docs, notes or reviews about the app. That includes anything left in your copy. A person can't, and an answer found there is worthless here.

If something can't be found after about **three honest tries** (looking around, tapping likely icons, long-pressing, swiping), record it as **not found**, with what you tried, and move on. That's a result, not a failure.

**Stay in character when judging.** React as this person would: "I expected X because in a paper chart on the fridge …". Your knowledge of a paper chart on the fridge comes from your training and may be out of date; say so when you're unsure whether it has a feature.

## Your setup
It's yours alone. Another tester is running at the same time on their own copy.
- **Project copy:** `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-25-conflicts/Walt/project`
- **Simulator** (iPhone 17 Pro, iOS 26.3): `0372BF46-ADFA-4909-A573-BF73F130272D`
- **Derived data:** `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-25-conflicts/Walt/derived`. Your first run builds, which takes a few minutes.
- **Evidence folder:** `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-25-conflicts/Walt/shots`
- **Your test file.** Drive the app with XCUITest in `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-25-conflicts/Walt/project/TasquelUITests/SwitcherTests.swift`. It already has:
  - `snap(_:)`, which saves a screenshot and the hierarchy as `<name>.png` and `<name>.txt`;
  - `allowSystemAlert()`, for permission alerts;
  - `typeLines(_:into:)`, for typing several lines one at a time;
  - `dismissTour()` and `tapButton(_:)`;
  - a first-launch test.

  Add tests as you go (`test01_…`, `test02_…`). Each run continues with the same saved data, so you can explore step by step: run, look, decide, write the next test. Name screenshots by goal and step (`02c-rent-added`) so your report can cite them.

  **Batch your steps.** Every run rebuilds, installs and relaunches the app, which takes minutes on a busy Mac. Testers in earlier studies made 35–45 runs each, and that was most of their time. Put a whole goal, or several of its steps, in one test, with a `snap` at each step. Keep one-step runs for when you can't tell what's on screen.
- **Launch arguments,** already set: your own saved data, kept between runs (`-isolatedDataID switcher-walt-conflicts`); the app's clock set to day one (`-demoToday 2026-12-02`); and a few stand-ins so nothing reaches the real world (`-smartAddRules`, `-fakeCalendar`, `-fakeLinkNames`, `-demoRollUp`). The simulator has no Apple Intelligence, so anything the app does with it runs a simpler stand-in here: it may understand less than on a real phone, and takes about 2 seconds. A link's page name, if the app looks one up, is made up here.
- **Today:** **Wednesday, December 2, 2026**, as far as the app knows (its clock is set; the week starts on Monday until you change it). Your goals say when a later day comes. From then on, start every test with `launch(on: "<that day>")` instead of `app.launch()`, so the app doesn't go back to Wednesday. Your data stays the same across days, as on a real phone. Going back to an earlier day after a later one isn't something a real phone does; avoid it.

**Run one test:**

```
cd /private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-25-conflicts/Walt/project
TEST_RUNNER_SHOT_DIR=/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-25-conflicts/Walt/shots caffeinate -dims xcodebuild test -project Tasquel.xcodeproj -scheme Tasquel \
  -destination 'platform=iOS Simulator,id=0372BF46-ADFA-4909-A573-BF73F130272D' -derivedDataPath /private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-25-conflicts/Walt/derived \
  -parallel-testing-enabled NO -test-timeouts-enabled YES -maximum-test-execution-time-allowance 300 \
  -only-testing:TasquelUITests/SwitcherTests/<testName> > /private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-25-conflicts/Walt/shots/run.log 2>&1
grep -E "error:|Test Case" /private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-11-25-conflicts/Walt/shots/run.log
```

Give the Bash tool a long timeout (up to 600000 ms). When the test file hasn't changed, `test-without-building` saves time.

**Look at a screenshot** by shrinking it first (`sips -Z 800 <png> --out <small.png>`), then reading the small file.

**Read `~/.claude/skills/applereview/references/simulator-tips.md` before your first run.** It's generic simulator advice, not about this app, so it's allowed. It explains the traps that look like app bugs but aren't (taps landing while a card is still opening, notes that fade on a busy Mac, XCUITest's swipes being short on small elements).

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
  - **A link's button on a task or item** (it opens the web page in Safari). Holding it, for its menu, is fine; then choose only Copy, Edit or Remove, never anything that opens it.
- Type only the web links your goals give you, no others.
- No network use of your own.
- The shell is macOS bash 3.2: no heredoc inside `$(...)`.
- If a run hangs before the app starts, check `uptime`. With a load average in the hundreds, wait a few minutes rather than retrying at once.

## Your goals (in your words)
Before goal 1, spend your first minute just looking. Write down what you think Tasquel is, and how it compares with a paper chart on the fridge, before trying anything. Then work through the goals in order, carrying your data from one to the next.
1. Look first (your text is at the largest size). Then make a place for your health chart, one for appointments, and one for groceries.
2. Your chart: "Pills morning and night", "Walk 30 minutes a day", "8 glasses of water a day", "Blood pressure Monday and Thursday". Record what each became, and whether it reads like your chart.
3. Appointments: "Cardiologist Dec 10", "Physical therapy every other Wednesday", "Church potluck Sunday, bring deviled eggs".
4. Groceries: milk, bread, eggs, bananas, oatmeal, low-salt soup. Check off three.
5. Today: you took your morning pills, walked 20 minutes, and drank 5 glasses. Put that in. What's left for today?
6. Scroll slowly through everything you've made, up and down, the way you would. Your thumb slides sideways now and then. Write down anything that happened that you didn't mean to. Then: you deleted the wrong thing; get it back.
7. Thursday (`2026-12-03`): you forgot to record yesterday's evening pills. Put them in for Wednesday. Your daughter asks: how many days this week did you walk 30 minutes?
8. Friday (`2026-12-04`): the potluck changed to just this Sunday's service; you won't need it after. Make sure it won't come back next week. Find the cardiologist appointment fast.
9. Monday (`2026-12-07`): a new week. Where did last week go? Find last week's chart and look at it. You forgot to tick something last week: tick it.
10. Your doctor asks how the week went. Can you show her from the phone?

Finally, look at what you've built as you'd see it at the end of your first day. Would you keep using Tasquel next week?

## Report
Your final message is the report. Don't write it to a file (the harness doesn't allow it); it's saved for the app's developer.
1. **First impressions** (the first minute): what you thought Tasquel was, and what felt familiar or foreign coming from a paper chart on the fridge.
2. **Per goal:** done easily / done with trouble / needed Help / not found / not possible in Tasquel. Give:
   - the steps and the tries;
   - what on screen led you there, and what misled you. Quote labels, placeholders and hints exactly;
   - the evidence file names.
3. **Collisions:** every moment where one thing you did changed, hid, moved or undid another, or two parts of the app disagreed (one screen saying one thing, another something else). For each: what you did, what you expected, what happened, the evidence, and how sure you are it's the app and not your test code.
4. **Translation table:** each a paper chart on the fridge concept you use (rows), and what you found in Tasquel for it, or "missing".
5. **What you'd miss from a paper chart on the fridge,** ranked. Mark each one:
   - *dealbreaker:* you'd go back;
   - *annoying;*
   - *nice to have.*
6. **What Tasquel gives you that a paper chart on the fridge doesn't,** ranked by how much you'd value it. Be honest: if it's little, say so.
7. **Ideas for the next update:** changes or features that would win you over. Tie each one to an item in 5 or a moment in 2 or 3. Design suggestions only.
8. **Anything else that looked broken or wrong,** with evidence. Say how sure you are that it's the app and not your test code (a wrong label, a tap on an oversized frame, typing too fast, a swipe too short).
9. **Verdict:** would you switch? Would you still be using it after a week? What would send you back?
10. **Your test file's path.**

Aim to finish within about 60 minutes. Honesty is the point: where a person like you gets stuck or loses interest matters more than a clean run.
