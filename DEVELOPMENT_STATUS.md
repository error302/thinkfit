# Think Fit — Development Status

Last updated: 2026-12-13 (features + modes milestone).

## Working and verified

- Godot 4.7.2 project imports cleanly headlessly (no script errors).
- App launches headlessly: splash → Home/Train/Learn/Progress/Profile shell.
- Math Grid: seeded generator + exact rational solver; and 10,000-puzzle validation (2026-12-13): 1,429 puzzles per band 0–3 and 1,428 per band 4–6, 10,000 generated, 0 failures — each puzzle re-checked for exactly one solution, valid equations, correct tile inventory and unique seed; rejection probe (300 tries/band) accepted 88.7%–100% on a single try, rejected only by the uniqueness check. See `TESTING.md`.
- All 24 games load, instantiate, and run through `start_game` without script errors (one Target Number startup bug found and fixed by this check).
- Offline save with temp-file atomic write, backup rotation and corrupt-save fallback; XP/ranks/achievements/adaptive level persist through `AppState`.
- Daily workout queue: `WorkoutManager` (autoload) builds a 4-exercise mixed queue for `today` from the weakest/least-played departments at each department's adaptive difficulty, saves queue + results + index in `profile["daily_workout"]`, and regenerates on a new date. Home card shows not-started / in-progress (`Exercise N of M · XP`) / done. `WorkoutPreviewScreen` lists the queue; each game in workout mode shows a `Skip →` header button and `Next exercise →` / `See summary →` + `End workout` on the result panel (via `GameScreenBase`). Results are accepted exactly once per queued index (the index only moves forward, plus a game-id match); replays after finishing are labelled "Play again (not in workout)" and leave workout mode so they cannot enter the queue. When all items are resolved, `record_workout_completed()` runs once (profile `finished` flag) and `WorkoutSummaryScreen` shows done/skipped counts, accuracy, time, hints, XP, per-exercise lines and a suggested next department. All data is local JSON — works offline with no network or account.

## Implemented but not yet device-tested

- Touch/drag interactions, small-screen and large-screen layouts, sound audibility, vibration.
- Per-game difficulty scaling beyond the smoke test at difficulty 2.

## Not implemented yet (honest gaps vs the master specification)

- Android export preset exists; Java SDK path and debug keystore are set on this PC, but no APK/AAB built yet (4.7.2 templates still missing). Play Store assets still needed.
- True daily-workout queue — now implemented (see above); remaining spec extras: Quick/Standard/Extended/Custom/Untimed length choices, spaced-review injection and goal/lesson-aware selection are not yet offered.
- Achievements/mastery now defined (45 + tiers); on-device verification still pending.
- Kiswahili/other localization; dark theme; app-wide effect of text-scale and high-contrast settings.
- Ads/IAP/monetization adapters (none present — see `MONETIZATION.md`).
- Performance measurements, content authoring tools.
- Baseline assessment, spaced review, family pass-and-play and other later modes.

## Next steps

1. On-device playtest of Math Grid and one game per department; fix touch/layout issues.
2. Daily-workout queue is implemented; next: on-device playtest of the full workout flow (preview → 4 games → summary).
3. Add the Android export preset and build a debug APK.

## Added in the features milestone (verified headlessly)

- Achievements: 12 → 45. Per-department mastery tiers (None/Bronze/Silver/Gold/Platinum/Diamond/Master) from completed count + accuracy, shown on Progress.
- Workout lengths: Quick (2), Standard (4), Extended (7), Custom (1–10), Untimed (4, relaxed label). Spaced review puts Mistake Notebook departments first in the queue.
- Modes: Daily Puzzle (date-seeded Math Grid), Endless Challenge (difficulty climbs each level), Zen Mode (no timer). Entry points on Home and Train.
- Mistake Notebook: failed Math Grid sessions save an entry; one tap replays the same seed; finishing removes it.
- Math Grid "Show me how": step-by-step undo reasoning from the solver solution.
- Friend challenge codes: `TF1-GAME-DIFF-SEED-CHECKSUM`, offline round-trip verified.
- Printable packs: generates a 6-puzzle Math Grid text pack in `user://thinkfit_puzzle_pack.txt`.
- Shareable week card: draws the week's puzzles, workouts, XP, rank and streak as readable text on a blue PNG (`user://thinkfit_week_card.png`) from Progress; proved by `tests/test_share_card.tscn`.
- Font: Inter (OFL) bundled at `assets/fonts/Inter.ttf`, set as default font.
- Kiswahili: first language pack (`core/tr.gd`) + English/Kiswahili chooser in Profile. Full screen translation is still reviewed work.
- Monetization test double: `autoload/monetization_manager.gd` (fake purchase/ads, no SDK, no network).
- Android preset: `export_presets.cfg` (Android Debug, `com.error302studios.thinkfit`). Export on this PC failed: only the 4.7.2 templates are missing now (Java path + debug keystore set). No APK, no device. See TESTING.md item 10.
