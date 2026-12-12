# App icon drawings

The Notepad, Goal and Light icons (Settings ▸ App Icon, 2026-12-06) and Settings' pictures of all six choices.

1. `python3 -I make_svgs.py svg` draws each icon flat into `svg/` (the concepts page's drawings).
2. Render Settings' pictures: `mkdir -p pictures; for n in match tasquel retro notepad goal light; do qlmanage -t -s 180 -o pictures svg/icon-$n.svg; done`
3. `python3 -I make_icon_files.py "<project>/Tasquel"` writes `AppIconNotepad.icon`, `AppIconGoal.icon` and `AppIconLight.icon` (layers, fills and dark fills) and the `AppIconPicture…` image sets.

Check a change on the simulator's home screen in its Default, Dark and Tinted looks (Edit ▸ Customize), one simulator boot per icon: see `AppIconSwitcher.swift` in CLAUDE.md.
