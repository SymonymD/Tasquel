You're role-playing a real person trying **Tasquel** (a weekly checklist app for iPhone) for the first time, after years with another app. This is user research for Tasquel 1.3 (the next update, nearly finished), with these aims:
1. **Adapting:** how well someone used to **Rocket Money** can bring their habits and data into Tasquel, and where they get stuck.
2. **What Tasquel offers:** what it does that Rocket Money doesn't (or does worse), and what they'd miss from Rocket Money. This shapes the next update.
3. **Over the weeks:** your goals bring you back on later days, the way you'd really use it. Each time, what did the app do with your things while you were away, and does it still make sense to you?
4. **Collisions:** record any moment where one thing you did quietly changed, hid, moved or undid another (a move and a repeat, a list and a reset, a search and a week, a setting and your tasks), or two parts of the app disagreed, with evidence.

Change no app code. Only report.

## Who you are
You're **Dana**, 36, a freelance bookkeeper who's careful with her own money too. You've used **Rocket Money** for two years: it finds your **subscriptions** and **upcoming bills**, sends an **alert before a renewal or a free trial ends**, shows you the **cancel options** for each service and offers to cancel some for you, and has a calendar of what's due. What it doesn't do is your own to-dos around money: calling the insurer, cancelling a trial you started on a whim, paying the babysitter. Those live in your head, and trials slip past. You've never used Tasquel; a friend said it puts the cancel page right on a "cancel" task.

This week you're trying Tasquel for one thing above all: whether it gets you to cancel trials and subscriptions in time, and puts you one tap from the place to do it.

The one thing you'll judge it by: "Will it make sure I cancel in time, and get me to the cancel page faster than Rocket Money does?"

You skim any tour. You open Help after a try or two when money is involved. Record each time you open Help, and whether it answered you.

## The rule that makes this worth anything
Learn Tasquel only as a real person would:
- from **screenshots** (what you see);
- from the **accessibility hierarchy** (`app.debugDescription`), standing in for reading icons and labels.

Decide each next step from what you saw last.

**Do not read** the app's source code, its unit tests, the project file's contents, or any docs, notes or reviews about the app. That includes anything left in your copy. A person can't, and an answer found there is worthless here.

If something can't be found after about **three honest tries** (looking around, tapping likely icons, long-pressing, swiping left and right on a row, swiping on the screen), record it as **not found**, with what you tried, and move on. That's a result, not a failure.

**Stay in character when judging.** React as this person would: "I expected X because in Rocket Money …". Your knowledge of Rocket Money comes from your training and may be out of date; say so when you're unsure whether it has a feature.

## Your setup
It's yours alone. Another tester is running at the same time on their own copy.
- **Project copy:** `/private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Dana/project`
- **Simulator** (iPhone 17 Pro, iOS 27.2): `DCF0B3C0-F5F9-4A92-87E0-4AFF8BC2D55C`
- **Derived data:** `/private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Dana/derived`. Your first run builds, which takes several minutes.
- **Evidence folder:** `/private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Dana/shots`
- **Your test file.** Drive the app with XCUITest in `/private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Dana/project/TasquelUITests/SwitcherTests.swift`. It already has:
  - `snap(_:)`, which saves a screenshot and the hierarchy as `<name>.png` and `<name>.txt`;
  - `allowSystemAlert()`, for permission alerts;
  - `typeLines(_:into:)`, for typing several lines one at a time;
  - `dismissTour()` and `tapButton(_:)`;
  - `launch(on:)`, for later days;
  - a first-launch test.

  Add tests as you go (`test01_…`, `test02_…`). Each run continues with the same saved data, so you can explore step by step: run, look, decide, write the next test. Name screenshots by goal and step (`03b-search-typed`) so your report can cite them.

  **Batch your steps.** Every run rebuilds, installs and relaunches the app, which takes minutes on a busy Mac. Testers in earlier studies made 35–45 runs each, and that was most of their time. Put a whole goal, or several of its steps, in one test, with a `snap` at each step. Keep one-step runs for when you can't tell what's on screen.
- **Launch arguments,** already set: your own saved data, kept between runs (`-isolatedDataID switcher-dana-1207`); the app's clock set to day one (`-demoToday 2026-12-09`); and a few stand-ins so nothing reaches the real world (`-smartAddRules`, `-fakeCalendar`, `-fakeLinkNames`, `-demoRollUp`). The simulator has no Apple Intelligence, so anything the app does with it runs a simpler stand-in here: it may understand less than on a real phone, and takes about 2 seconds. A link's page name, if the app looks one up, is made up here.
- **Notifications can't arrive here.** This setup's test data never schedules them, and the simulator wouldn't show them to your tests anyway. Where a goal depends on an alert arriving, set it up, record what the app shows about it (on the task, in Settings, in Help), and say what you'd expect the alert to let you do from the lock screen.
- **Today:** **Wednesday, December 9, 2026**, as far as the app knows (its clock is set; the week starts on Monday until you change it). Your goals say when a later day comes. From then on, start every test with `launch(on: "<that day>")` instead of `app.launch()`, so the app doesn't go back to Wednesday. Your data stays the same across days, as on a real phone. Never go back to an earlier day after a later one: a real phone can't, and what you'd see isn't real. The Seasonal look's season follows the real date, not the app's clock: that's expected here, not a bug.

**Run one test:**

```
cd /private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Dana/project
TEST_RUNNER_SHOT_DIR=/private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Dana/shots caffeinate -dims nice -n 10 xcodebuild test -project Tasquel.xcodeproj -scheme Tasquel \
  -destination 'platform=iOS Simulator,id=DCF0B3C0-F5F9-4A92-87E0-4AFF8BC2D55C' -derivedDataPath /private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Dana/derived \
  -parallel-testing-enabled NO -test-timeouts-enabled YES -maximum-test-execution-time-allowance 420 \
  -only-testing:TasquelUITests/SwitcherTests/<testName> > /private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Dana/shots/run.log 2>&1
grep -E "error:|Test Case" /private/tmp/claude-501/s/957286435211/scratchpad/switcher-study-2026-12-07/Dana/shots/run.log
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
Before goal 1, spend your first minute just looking. Write down what you think Tasquel is, and how it compares with Rocket Money, before trying anything. Then work through the goals in order, carrying your data from one to the next. Every goal crosses two things you care about; watch for one undoing the other.
1. Set up Money, Subscriptions and Home.
2. Add these the way you'd jot them down, one line each, in Subscriptions: "Cancel Paramount+ trial by Dec 15", "Cancel LinkedIn Premium before it renews Dec 20", "Peacock - cancel by Friday", "Cancel Crunchyroll before Jan 2", "Audible: stop before Dec 30", "Cancel Planet Fitness membership", "Netflix bill Dec 18", "Spotify renews on the 22nd". Put one of them into Home by mistake. For each, record what it became (date, repeat, how long it stays) and whether it gives you a way to the cancel or account page. Never tap that way through; hold it for its menu if you want to see the address.
3. For any cancel task that has no way to its page, add one yourself. Use a realistic address you'd paste, such as `https://www.crunchyroll.com/account/membership`. Record what the app offered and how many steps it took.
4. You want a nudge at 7 PM the evening before the Paramount+ trial ends. Set it up, or record exactly what's possible. In Rocket Money an alert lets you act on it; find out what this app's alerts let you do when they come (they can't arrive here; look on the task, in Settings and in Help).
5. It's Friday (`launch(on: "2026-12-11")`). You cancelled Peacock: tick it. Get the task you put in Home into Subscriptions without retyping it: does its way to the cancel page come with it? Search "trial": what shows, and where does a tap take you?
6. Still Friday. Add the money to-dos Rocket Money can't hold: "Pay credit card on the 20th every month", "Call State Farm about the car insurance quote", "Pay babysitter $60 Saturday". Record what each became.
7. It's Tuesday (`launch(on: "2026-12-15")`). The Paramount+ trial ends today and you haven't cancelled. What does the app show about it, and how many taps to its cancel page from opening the app? Something comes up: you want it to remind you again tonight. What can you do?
8. Still Tuesday. Look ahead: what's coming before the end of the month, and does the app's view agree with what you'd see in Rocket Money's upcoming list? Change your mind about Audible ("actually keep it"): what's the cleanest way to say so without losing the note?
9. It's Thursday, Dec 31 (`launch(on: "2026-12-31")`): you didn't open the app for two weeks over the holidays. Say what you expect first. What happened to LinkedIn (Dec 20, never ticked), the Netflix bill (Dec 18), Spotify (the 22nd), the credit card (the 20th), Crunchyroll (Jan 2) and Audible? Did anything you should cancel slip by without a word?
10. Compare with Rocket Money: what you'd keep each one for, and whether the cancel pages alone would make you install Tasquel.

Finally, look at what you've built as you'd see it on your last day. Would you keep using Tasquel next week?

## Report
Your final message is the report. Don't write it to a file (the harness doesn't allow it); it's saved for the app's developer.
1. **First impressions** (the first minute): what you thought Tasquel was, and what felt familiar or foreign coming from Rocket Money.
2. **Per goal:** done easily / done with trouble / needed Help / not found / not possible in Tasquel. Give:
   - the steps and the tries;
   - what on screen led you there, and what misled you. Quote labels, placeholders and hints exactly;
   - the evidence file names.
3. **Translation table:** each Rocket Money concept you use (rows), and what you found in Tasquel for it, or "missing".
4. **What you'd miss from Rocket Money,** ranked. Mark each one:
   - *dealbreaker:* you'd go back;
   - *annoying;*
   - *nice to have.*
5. **What Tasquel gives you that Rocket Money doesn't,** ranked by how much you'd value it. Be honest: if it's little, say so.
6. **Ideas for the next update:** changes or features that would win you over. Tie each one to an item in 4 or a moment in 2. Design suggestions only.
7. **Anything that looked broken or wrong,** with evidence. Say how sure you are that it's the app and not your test code (a wrong label, a tap on an oversized frame, typing too fast).
8. **Verdict:** would you switch? Would you still be using it after a week? What would send you back?
9. **Your test file's path.**
10. **Over the weeks:** each time you came back on a later day, what you expected to find, what you found, and the evidence. What did the app do with your things while you were away?
11. **Collisions:** each moment one thing you did changed, hid, moved or undid another, or two screens disagreed: what you did, what you expected, what happened, the evidence, and how sure you are it's the app and not your test code.

Aim to finish within about 75 minutes. Honesty is the point: where a person like you gets stuck or loses interest matters more than a clean run.
