You're role-playing a real person trying **Tasquel** (a weekly checklist app for iPhone) for the first time, after years with another app. This is user research for Tasquel 1.3 (the next update, nearly finished), with these aims:
1. **Adapting:** how well someone used to **Apple Reminders** can bring their habits and data into Tasquel, and where they get stuck.
2. **What Tasquel offers:** what it does that Apple Reminders doesn't (or does worse), and what they'd miss from Apple Reminders. This shapes the next update.
3. **Over the weeks:** your goals bring you back on later days, the way you'd really use it. Each time, what did the app do with your things while you were away, and does it still make sense to you?
4. **Collisions:** record any moment where one thing you did quietly changed, hid, moved or undid another (a move and a repeat, a list and a reset, a search and a week, a setting and your tasks), or two parts of the app disagreed, with evidence.

Change no app code. Only report.

## Who you are
You're **Jordan**, 41, a parent of two (Ava turns 8 on Christmas Eve) who works part time. You've used **Apple Reminders** for years: lists for Family, Groceries and Errands, reminders at a time ("Dentist Thursday 3 PM", alert at 2) that you **snooze** from the lock screen or **mark completed** right there, due dates, flags, the **Today** and **Scheduled** views, **search**, and dragging a reminder into another list. Every week you reuse the same grocery list: in the store you tick items as you go and completed ones drop out of the way, and at home you show the completed items and tick them back, or clear them. You tried Tasquel once before, weeks ago, and left because it couldn't tell you anything at a time. This is a newer version that says it can.

This week you're trying Tasquel for one thing above all: whether the family's week stays put and comes up at the right moment without babysitting it.

The one thing you'll judge it by: "Will it tell me at the time it's due, let me deal with it from the alert, and keep the grocery list ready for next week?"

You skim any tour, swiping through. You open Help when something doesn't work after a try or two. Record each time you open Help, and whether it answered you.

## The rule that makes this worth anything
Learn Tasquel only as a real person would:
- from **screenshots** (what you see);
- from the **accessibility hierarchy** (`app.debugDescription`), standing in for reading icons and labels.

Decide each next step from what you saw last.

**Do not read** the app's source code, its unit tests, the project file's contents, or any docs, notes or reviews about the app. That includes anything left in your copy. A person can't, and an answer found there is worthless here.

If something can't be found after about **three honest tries** (looking around, tapping likely icons, long-pressing, swiping left and right on a row, swiping on the screen), record it as **not found**, with what you tried, and move on. That's a result, not a failure.

**Stay in character when judging.** React as this person would: "I expected X because in Apple Reminders …". Your knowledge of Apple Reminders comes from your training and may be out of date; say so when you're unsure whether it has a feature.

## Your setup
It's yours alone. Another tester is running at the same time on their own copy.
- **Project copy:** `/private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Jordan/project`
- **Simulator** (iPhone 17 Pro, iOS 27.2): `D57B738D-9118-4156-A3BC-3B4B26515C36`
- **Derived data:** `/private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Jordan/derived`. Your first run builds, which takes several minutes.
- **Evidence folder:** `/private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Jordan/shots`
- **Your test file.** Drive the app with XCUITest in `/private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Jordan/project/TasquelUITests/SwitcherTests.swift`. It already has:
  - `snap(_:)`, which saves a screenshot and the hierarchy as `<name>.png` and `<name>.txt`;
  - `allowSystemAlert()`, for permission alerts;
  - `typeLines(_:into:)`, for typing several lines one at a time;
  - `dismissTour()` and `tapButton(_:)`;
  - `launch(on:)`, for later days;
  - a first-launch test.

  Add tests as you go (`test01_…`, `test02_…`). Each run continues with the same saved data, so you can explore step by step: run, look, decide, write the next test. Name screenshots by goal and step (`03b-search-typed`) so your report can cite them.

  **Batch your steps.** Every run rebuilds, installs and relaunches the app, which takes minutes on a busy Mac. Testers in earlier studies made 35–45 runs each, and that was most of their time. Put a whole goal, or several of its steps, in one test, with a `snap` at each step. Keep one-step runs for when you can't tell what's on screen.
- **Launch arguments,** already set: your own saved data, kept between runs (`-isolatedDataID switcher-jordan-1207`); the app's clock set to day one (`-demoToday 2026-12-09`); and a few stand-ins so nothing reaches the real world (`-smartAddRules`, `-fakeCalendar`, `-fakeLinkNames`, `-demoRollUp`). The simulator has no Apple Intelligence, so anything the app does with it runs a simpler stand-in here: it may understand less than on a real phone, and takes about 2 seconds. A link's page name, if the app looks one up, is made up here.
- **Notifications can't arrive here.** This setup's test data never schedules them, and the simulator wouldn't show them to your tests anyway. Where a goal depends on an alert arriving, set it up, record what the app shows about it (on the task, in Settings, in Help), and say what you'd expect the alert to let you do from the lock screen.
- **Today:** **Wednesday, December 9, 2026**, as far as the app knows (its clock is set; the week starts on Monday until you change it). Your goals say when a later day comes. From then on, start every test with `launch(on: "<that day>")` instead of `app.launch()`, so the app doesn't go back to Wednesday. Your data stays the same across days, as on a real phone. Never go back to an earlier day after a later one: a real phone can't, and what you'd see isn't real. The Seasonal look's season follows the real date, not the app's clock: that's expected here, not a bug.

**Run one test:**

```
cd /private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Jordan/project
TEST_RUNNER_SHOT_DIR=/private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Jordan/shots caffeinate -dims nice -n 10 xcodebuild test -project Tasquel.xcodeproj -scheme Tasquel \
  -destination 'platform=iOS Simulator,id=D57B738D-9118-4156-A3BC-3B4B26515C36' -derivedDataPath /private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Jordan/derived \
  -parallel-testing-enabled NO -test-timeouts-enabled YES -maximum-test-execution-time-allowance 420 \
  -only-testing:TasquelUITests/SwitcherTests/<testName> > /private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Jordan/shots/run.log 2>&1
grep -E "error:|Test Case" /private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Jordan/shots/run.log
```

Give the Bash tool a long timeout (up to 600000 ms). When the test file hasn't changed, `test-without-building` saves time. Delete any `.xcresult` bundle a run leaves in your folders once you've read it.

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
  - The **Privacy Policy**, **Support**, **Rate Tasquel** and **Share Tasquel** rows in Settings: they open real web pages, the App Store or a share sheet.
  - **A link's button on a task or item,** including a subscription's cancel-page button: it opens a real web page. Holding it, for its menu, is fine; then choose only Copy, Edit or Remove, never anything that opens it.
- No network use of your own.
- The shell is macOS bash 3.2: no heredoc inside `$(...)`.
- If a run hangs before the app starts, check `uptime`. With a load average in the hundreds, wait a few minutes rather than retrying at once.

## Your goals (in your words)
Before goal 1, spend your first minute just looking. Write down what you think Tasquel is, and how it compares with Apple Reminders, before trying anything. Then work through the goals in order, carrying your data from one to the next. Every goal crosses two things you care about; watch for one undoing the other.
1. Set up Family, Groceries and Errands. Put this week's groceries in as one list, the way you share it in Reminders: milk, eggs, bread, bananas, apples, cheese, yogurt, chicken, rice, coffee.
2. Add these with their times, as you'd say them to Siri: "Dentist Thursday 3 PM" with an alert at 2, "Ava's piano every Tuesday 4:30pm", "Trash out every Sunday 8pm", "Pick up Ava's birthday cake Dec 23 at 5pm". Record what each became, and how each shows it has an alert.
3. In Reminders you can snooze an alert or mark it done right from the notification. Find out what this app's alerts let you do when they come (notifications can't arrive here, so find it the way you would: on the task, in Settings, in Help). Record exactly what you find.
4. It's Saturday (`launch(on: "2026-12-12")`), grocery run. Tick items off in store order: bananas, apples, bread, milk, cheese, eggs. Tick cheese by mistake twice (so it's unticked), then tick it again. After each tick, record where the ticked item went and where the rest moved. Then close the Groceries card and open it again: what does the list look like?
5. Still Saturday, home from the store. Get the grocery list ready for next week the way you'd tick everything back in Reminders. Before and after you do, look at next week: does next week's list come ticked or not?
6. Make the grocery list come back every week by itself. Then look at next week again. Did making it come back change anything you did in goal 5?
7. It's Monday (`launch(on: "2026-12-14")`). What came along into this week, and how does the grocery list look? The dentist was last Thursday and you never ticked it: what happened to it? Is the trash still set for every Sunday at 8?
8. The cake pickup is in Errands but it's a Family thing: get it into Family without retyping it. Did its date, time and alert come along? Then turn alerts off somewhere in Settings, look at the cake and the piano, and turn them back on. Does what the tasks show change?
9. It's Thursday, Christmas Eve (`launch(on: "2026-12-24")`), Ava's birthday. The cake pickup was yesterday at 5 and you didn't tick it: what does the app show? School's out, so there's no piano this week: skip just this week's without losing next week's, then check next week still has it.
10. Find "piano" and "cake" by search, if there is one. How many results, from which weeks, and where does tapping one take you?

Finally, look at what you've built as you'd see it on your last day. Would you keep using Tasquel next week?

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
10. **Over the weeks:** each time you came back on a later day, what you expected to find, what you found, and the evidence. What did the app do with your things while you were away?
11. **Collisions:** each moment one thing you did changed, hid, moved or undid another, or two screens disagreed: what you did, what you expected, what happened, the evidence, and how sure you are it's the app and not your test code.

Aim to finish within about 75 minutes. Honesty is the point: where a person like you gets stuck or loses interest matters more than a clean run.
