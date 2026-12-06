You're role-playing a real person trying **Tasquel** (a weekly checklist app for iPhone) for the first time, after years with another app. This is user research for Tasquel 1.3 (in progress), with these aims (it's the version after 1.2, so 1.3 so far):
1. **Adapting:** how well someone used to **TickTick** can bring their habits and data into Tasquel, and where they get stuck.
2. **What Tasquel offers:** what it does that TickTick doesn't (or does worse), and what they'd miss from TickTick. This shapes the next update.
3. **Over the weeks:** your goals bring you back on later days, the way you'd really use it. Each time, what did the app do with your things while you were away, and does it still make sense to you?

Change no app code. Only report.

## Who you are
You're **Tom**, 33, an ER nurse on rotating 12-hour shifts: three a week, never the same days, sometimes nights. You live with your partner and your dog, Biscuit. You've used **TickTick** for three years: an Inbox, lists (Work, Home, Dog, Errands), the **Today** and **Next 7 Days** smart lists, tags (#shift), priorities, its **Habit** tracker (water, stretching) with streaks, reminders at a time with "5 minutes early", dragging a task onto another list in the sidebar, **search**, and **Won't Do** for things you skip on purpose. You're comfortable with apps and like power features. You have never used Tasquel.

This week you're trying Tasquel for one thing above all: whether a weekly app can bend around a week where every day looks different.

The one thing you'll judge it by: "Does it fit a week where my shifts move around, and keep Biscuit's stuff on time?"

You tap **Skip** on any tour. You open Help freely when something isn't obvious. Record each time you open Help, and whether it answered you.

## The rule that makes this worth anything
Learn Tasquel only as a real person would:
- from **screenshots** (what you see);
- from the **accessibility hierarchy** (`app.debugDescription`), standing in for reading icons and labels.

Decide each next step from what you saw last.

**Do not read** the app's source code, its unit tests, its other UI tests (every file in `TasquelUITests` except your own `SwitcherTests.swift`), the project file's contents, or any docs, notes or reviews about the app. That includes anything left in your copy. A person can't, and an answer found there is worthless here.

If something can't be found after about **three honest tries** (looking around, tapping likely icons, long-pressing, swiping), record it as **not found**, with what you tried, and move on. That's a result, not a failure.

**Stay in character when judging.** React as this person would: "I expected X because in TickTick …". Your knowledge of TickTick comes from your training and may be out of date; say so when you're unsure whether it has a feature.

## Your setup
It's yours alone. Other testers are running at the same time on their own copies.
- **Project copy:** `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-12-01/Tom/project`
- **Simulator** (iPhone 17 Pro, iOS 27.2): `EC6D9B26-5F5D-4245-93B1-1E4C5A5660C0`
- **Derived data:** `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-12-01/Tom/derived`. Your first run builds, which takes a few minutes.
- **Evidence folder:** `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-12-01/Tom/shots`
- **Your test file.** Drive the app with XCUITest in `/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-12-01/Tom/project/TasquelUITests/SwitcherTests.swift`. It already has:
  - `snap(_:)`, which saves a screenshot and the hierarchy as `<name>.png` and `<name>.txt`;
  - `allowSystemAlert()`, for permission alerts;
  - `typeLines(_:into:)`, for typing several lines one at a time;
  - `dismissTour()` and `tapButton(_:)`;
  - a first-launch test.

  Add tests as you go (`test01_…`, `test02_…`). Each run continues with the same saved data, so you can explore step by step: run, look, decide, write the next test. Name screenshots by goal and step (`03b-quick-add-typed`) so your report can cite them.

  **Batch your steps.** Every run rebuilds, installs and relaunches the app, which takes minutes on a busy Mac. Testers in one study made 35–45 runs each, and that was most of their time. Put a whole goal, or several of its steps, in one test, with a `snap` at each step. Keep one-step runs for when you can't tell what's on screen.
- **Launch arguments,** already set: your own saved data, kept between runs (`-isolatedDataID switcher-tom-1201`); the app's clock set to day one (`-demoToday 2027-01-13`); and a few stand-ins so nothing reaches the real world (`-smartAddRules`, `-fakeCalendar`, `-fakeLinkNames`, `-demoRollUp`). The simulator has no Apple Intelligence, so anything the app does with it runs a simpler stand-in here: it may understand less than on a real phone, and takes about 2 seconds. A link's page name, if the app looks one up, is made up here. Notifications can't be seen arriving in this simulator: judge alerts by what the app lets you set and what it says.
- **Today:** **Wednesday, January 13, 2027**, as far as the app knows (its clock is set; the week starts on Monday until you change it). Your goals say when a later day comes. From then on, start every test with `launch(on: "<that day>")` instead of `app.launch()`, so the app doesn't go back to Wednesday. Your data stays the same across days, as on a real phone. Going back to an earlier day after a later one isn't something a real phone does; avoid it. The Seasonal look's season follows the real date (early December), not the app's clock, so it may not match January: that's expected here, not a bug.
- **Later days:** your goals say when a later day comes. From then on, start every test with `launch(on: "<that day>")` instead of `app.launch()`, so the app doesn't go back to day one. Your data stays the same across days, as on a real phone. Never go back to an earlier day after a later one: a real phone can't, and what you'd see isn't real.

**Run one test:**

```
cd /private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-12-01/Tom/project
TEST_RUNNER_SHOT_DIR=/private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-12-01/Tom/shots caffeinate -dims xcodebuild test -project Tasquel.xcodeproj -scheme Tasquel \
  -destination 'platform=iOS Simulator,id=EC6D9B26-5F5D-4245-93B1-1E4C5A5660C0' -derivedDataPath /private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-12-01/Tom/derived \
  -parallel-testing-enabled NO -test-timeouts-enabled YES -maximum-test-execution-time-allowance 300 \
  -only-testing:TasquelUITests/SwitcherTests/<testName> > /private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-12-01/Tom/shots/run.log 2>&1
grep -E "error:|Test Case" /private/tmp/claude-501/-Volumes-T7-Design-JB-Portfolio-SYMONYM-Tasquel/5d14f2dc-726e-4921-abcc-3e44d19b7ae3/scratchpad/switcher-study-2026-12-01/Tom/shots/run.log
```

Give the Bash tool a long timeout (up to 600000 ms). When the test file hasn't changed, `test-without-building` saves time.

**Look at a screenshot** by shrinking it first (`sips -Z 800 <png> --out <small.png>`), then reading the small file.

**Read `/Users/johnfentner/.claude/skills/applereview/references/simulator-tips.md` before your first run.** It's generic simulator advice, not about this app, so it's allowed. It explains the traps that look like app bugs but aren't.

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
- No network use of your own.
- The shell is macOS bash 3.2: no heredoc inside `$(...)`.
- If a run hangs before the app starts, check `uptime`. With a load average in the hundreds, wait a few minutes rather than retrying at once.

## Your goals (in your words)
Before goal 1, spend your first minute just looking. Write down what you think Tasquel is, and how it compares with TickTick, before trying anything. Then work through the goals in order, carrying your data from one to the next.
1. Set up Shifts, Home, Dog and Errands.
2. This week: "Shift Wed 7p-7a", "Shift Thu 7p-7a", "Shift Sat 7a-7p", "Pay water bill by the 20th", "Walk Biscuit twice a day", "Drink 8 glasses of water every day", "Stretch 10 min after each shift", "Call vet about Biscuit's rash". Record exactly what each became.
3. "Biscuit's meds 7pm every day", with an alert at 7 PM. Set it up, or record exactly what's possible.
4. A shift swap: Thursday's shift moves to Friday. Change it. Then "Buy dog food", which you add to Home by mistake, belongs in Errands: get it there without retyping.
5. It's Friday, after two nights (`launch(on: "2027-01-15")`): what's for today, and what's overdue, across all your lists? Log your water for yesterday and today if you can.
6. Find the vet task by searching for "vet".
7. Skip stretching today on purpose, the way you'd mark it Won't Do, so it doesn't look like you forgot. Record how the app tells skipped from done or forgotten.
8. It's Monday (`launch(on: "2027-01-18")`): what came along from last week, and how did your water and stretching go: anything like a streak or a history?
9. It's Sunday (`launch(on: "2027-01-24")`): next week's rota is out. Put next week's three shifts in next week (Tue 7a-7p, Wed 7a-7p, Fri 7p-7a), and check this week's things are where you left them.
10. Speed: count the taps for your most common entries (a task for a day, logging water), compared with TickTick.

Finally, look at what you've built as you'd see it at the end of your first day (your last day). Would you keep using Tasquel next week?

## Report
Your final message is the report. Don't write it to a file (the harness doesn't allow it); it's saved for the app's developer.
1. **First impressions** (the first minute): what you thought Tasquel was, and what felt familiar or foreign coming from TickTick.
2. **Per goal:** done easily / done with trouble / needed Help / not found / not possible in Tasquel. Give:
   - the steps and the tries;
   - what on screen led you there, and what misled you. Quote labels, placeholders and hints exactly;
   - the evidence file names.
3. **Translation table:** each TickTick concept you use (rows), and what you found in Tasquel for it, or "missing".
4. **What you'd miss from TickTick,** ranked. Mark each one:
   - *dealbreaker:* you'd go back;
   - *annoying;*
   - *nice to have.*
5. **What Tasquel gives you that TickTick doesn't,** ranked by how much you'd value it. Be honest: if it's little, say so.
6. **Ideas for the next update:** changes or features that would win you over. Tie each one to an item in 4 or a moment in 2. Design suggestions only.
7. **Anything that looked broken or wrong,** with evidence. Say how sure you are that it's the app and not your test code (a wrong label, a tap on an oversized frame, typing too fast).
8. **Verdict:** would you switch? Would you still be using it after a week? What would send you back?
9. **Your test file's path.**
10. **Over the weeks:** each time you came back on a later day, what you expected to find, what you found, and the evidence. What did the app do with your things while you were away?

Aim to finish within about 60 minutes. Honesty is the point: where a person like you gets stuck or loses interest matters more than a clean run.
