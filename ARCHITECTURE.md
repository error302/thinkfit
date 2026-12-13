# Think Fit — Architecture

## Stack

- Godot 4.7.2 (tested locally), GDScript, GL Compatibility renderer.
- Portrait 540x960 viewport, `canvas_items` stretch, aspect `expand`.
- Provisional Android package: `com.error302studios.thinkfit` (not yet exported).

## Layout

- `main.tscn` / `main.gd` — splash, app shell, bottom navigation, game router (`_launch_game` maps all 24 game IDs to screen classes).
- `autoload/save_manager.gd` — atomic JSON save (temp file, backup rotation, corrupt-save fallback), versioned schema (v1).
- `autoload/app_state.gd` — profile, settings, XP/ranks, achievements, per-department statistics and adaptive difficulty. Single persistence point via SaveManager.
- `autoload/audio_manager.gd` — procedural `AudioStreamWAV` tones (click, place, remove, correct, wrong, complete, achievement), optional handheld vibration.
- `autoload/theme_manager.gd` — brand/department colours, reusable labels, buttons, chips, card/button styleboxes.
- `core/puzzle_generation/` — `math_expression.gd` (exact rationals), `math_grid_solver.gd` (MRV backtracking, multiset inventory), `math_grid_generator.gd` (seeded generation + uniqueness rejection).
- `games/shared/game_screen_base.gd` — common lifecycle: `start_game(department, difficulty)`, `build_ui()`, `finish_session(...)` (exactly-once recording), header, result panel, stars.
- `games/<department>/<game>/<game>_screen.gd` — the 24 games. UI is built in code for responsive mobile layout; only `main.tscn` is a scene file.
- `scenes/` — Home, Train (catalogue of 24), Learn (12 lessons), Progress, Profile screens.

## Key decisions

- Code-built UI instead of one `.tscn` per screen: keeps one responsive layout system and avoids scene-file brittleness across screen sizes.
- Save format is a single JSON document under `user://` (`thinkfit_save.json`, `.bak.json` backup, `.tmp.json` staging).
- All sound is synthesized at runtime; the repo ships no audio assets.
- No backend, analytics, ads or IAP code exists yet (see `MONETIZATION.md`).

## Known limitations

- Daily workout queue (`autoload/workout_manager.gd` + `scenes/workout/`): queue and results live in `profile["daily_workout"]`; `GameScreenBase` gains workout mode (Skip/Next/End signals) and a shared `make_again_button` so replays cannot enter the queue.
- Daily workout queue was listed as a limitation — now implemented; remaining limits: localisation and full accessibility application of text-scale/high-contrast (see `DEVELOPMENT_STATUS.md`).
