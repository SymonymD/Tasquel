# Plan: Tasquel 1.3 (17) review, 2026-12-16

- Real project: release-1.3 at 34afcb9 plus the uncommitted Dec 16 logic test fixes. Live version: 1.2 (16), release-1.2 at 8fd396f.
- Work root: /Volumes/T7/Scratch/applereview-2026-12-16 (diff: changes-since-1.2.diff). Runtime iOS 26.3, waves of about 3 simulators.
- Simulators:
  - 00BFE388-774F-43A8-9DB6-40E56F7B22F7
  - 7F9CF7B2-10AE-42D0-BD8A-025E709413FB
  - EC39FEDA-1095-4FDD-90E1-BDB883D1A987
  - 1E9275B9-71DF-4374-9F8D-22529F0368FB
  - 0B5E2CF4-348D-46E5-98D4-BEA5DF9E79A3
  - 381AC191-5D3B-44D9-864D-DAF52DF4937D
  - 072283C3-BED6-4AB5-B2B4-2712A956616F
  - 182420BC-F402-438E-AF40-DCF9F255F88A
  - C645CD1C-4F9C-49F0-AFD7-1A23CA439D7B
- The briefs were made by make_briefs.py (mb_head + mb_body + mb_tail) from the skill's reviewer-brief.md and roles.md. The 1.3 facts, never-tap list, launch arguments and already-known list are in mb_body.py; the briefs as sent are in briefs/.
- App facts for the next review: pin dates with -demoToday; -smartAddRules for ✨ in simulators; -uiState for new task field states; NaturalLanguage word classes missing on the 26.3 simulator; Debug simulators have the phone's 1 MB stack (PhoneStack).
- Baseline: the 2026-11-26 review's tests (tests/ there) in a copy tagged Baseline, log /Volumes/T7/Scratch/applereview-2026-12-16/Baseline/run.log.
