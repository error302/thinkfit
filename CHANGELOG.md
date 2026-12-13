# Think Fit — Changelog

## Unreleased — Phase 1 + 2 + catalogue milestone (2026-12-13)

- Initialized Godot 4 project (`project.godot`, 540x960 portrait, GL Compatibility), splash screen and five-tab app shell.
- Autoloads: `SaveManager` (atomic versioned JSON save with backup/corruption fallback), `AppState` (profile, XP/ranks, 12 achievements, per-department stats, adaptive level), `AudioManager` (procedural sound), `ThemeManager` (brand/department design system).
- Math Grid flagship: exact rational arithmetic (`MathExpression`), MRV constraint solver with multiset tile inventory and exactly-one-solution counting (`MathGridSolver`), seeded generator with uniqueness rejection across 7 difficulty bands (`MathGridGenerator`), playable screen with tile placement, hints, undo/redo and active-puzzle save/resume.
- All 24 mini-games across the six departments, each on the shared `GameScreenBase` lifecycle and reporting results to `AppState`.
- Home (daily-workout card, resume card, training zones, personal record), Train (24-game catalogue), Learn (12 lessons), Progress (statistics + achievements), Profile (name, settings, export, reset).
- Verified: clean headless import; 70/70 generated Math Grid puzzles have exactly one solution; all 24 games start without script errors; main scene launches headlessly.
- Daily workout queue (`autoload/workout_manager.gd`, `scenes/workout/workout_preview_screen.gd`, `scenes/workout/workout_summary_screen.gd`): 4-exercise mixed offline queue from weakest/least-played departments at adaptive difficulty, saved in `profile["daily_workout"]`; Home card shows progress/done; games gain `Skip →` / `Next exercise →` / `End workout` in workout mode; exactly-once results and once-only `record_workout_completed()`; completion summary screen. Verified headlessly: queue of 4 distinct departments, result recorded once, replay rejected, skips advance, workout counted once, preview/summary build clean.
- Review cleanup of the workout change: dropped the redundant `recorded` map/`can_accept()`/`get_workout()` wrappers and stored `xp_total`/`status` mirrors (index-as-guard, XP derived from results, existing `profile_changed` signal reused), extracted shared `WorkoutScreenBase` layout for preview/summary, replaced the long selection loop with a scored `sort_custom`, and removed the ignored `start_workout(difficulty)` argument. Verified headlessly: clean import, workout-flow test passes, main scene launches.
- Week card finished: `ShareCard.render_week_card()` now draws the week's puzzles, workouts, XP, rank and streak as readable block text on the blue card and saves a real PNG from Progress; new kept headless test `tests/test_share_card.tscn` proves the file is created and not blank (fails on a flat card). The bundled font cannot be rasterised headless, so the card uses a small built-in block alphabet.
- Known gaps: no Android export yet; workout length choices (Quick/Standard/Extended/Custom/Untimed) and spaced-review selection not yet offered; 12 of the spec's 40+ achievements; English only; text-scale/high-contrast settings only partially applied. See `DEVELOPMENT_STATUS.md`.

## Features milestone (2026-12-13)

- 45 achievements + per-department mastery tiers.
- Workout lengths (Quick/Standard/Extended/Custom/Untimed) + spaced review.
- Daily Puzzle, Endless Challenge, Zen Mode.
- Mistake Notebook, Math Grid "Show me how", friend challenge codes, printable packs, week card.
- Bundled Inter font (OFL), Kiswahili starter pack, monetization test double.
- Android Debug preset; first export attempt recorded in TESTING.md (templates/Java missing).

## Achievements/mastery milestone (2026-12-13)

- 50 achievements: added Comeback Champion, Precision Thinker, and Silver/Platinum/Master mastery milestones on the existing stats.
- Progress screen now also shows the next mastery tier for each department.
- Verified headlessly (throwaway `_audit7`, result `AUDIT7_BAD=0`); see TESTING.md.

## Workout main-path test milestone (2026-12-13)

- Kept headless test `tests/test_workout_main_path.tscn`: drives a workout through the real main scene (splash → preview → game → finish/skip/replay), not `WorkoutManager` alone. Result `TEST_WORKOUT_BAD=0`; see TESTING.md.
- Bug fix found by the test: `GameScreenBase.start_game` cleared the workout identity main had just set, so a workout finish routed as free training and the queue never advanced (XP still granted, workout never completable through the real flow). `start_game` now keeps the identity.
- Replay Skip coverage in the same test: the real again button starts a replay of the still-queued exercise and the rebuilt header Skip button skips it through main's routing (one `skipped` queue entry, no XP). The test now drives real buttons only (no direct signal/manager calls, no private-flag pokes); a temporary cleared-id regression makes it fail, as recorded in TESTING.md.
- Review cleanup: removed the redundant restart helper and identity restore (both no-ops once `start_game` keeps the identity), the duplicated replay-finish test path, and the conditional replay-Skip section; the test now runs all four sections every time. Net −79 lines in production/test code. See TESTING.md.
