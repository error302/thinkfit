# Think Fit — Testing

Godot executable used: `Godot_v4.7.2-stable_win64_console.exe` (v4.7.2).

## Checks run (2026-12-13 milestone)

1. **Full import** — `godot --headless --import --path .` completes with no `SCRIPT ERROR` / parse errors.
2. **Puzzle validation** — throwaway headless script generated 10 Math Grid puzzles per difficulty band (0–6) and asserted `count_solutions_wrapped == 1` for each. Result: 70/70 unique-solution puzzles, 0 failures.
3. **Instantiation** — all 24 game screen scripts load and instantiate.
4. **Start-path smoke test** — every game was added to the tree and `start_game(department, 2)` was called; no script errors after fixing one startup bug (Target Number used its expression label before creating it).
5. **Launch** — the main scene runs headlessly for 25s with no script errors (engine exit-leak warnings on forced kill are not app errors).
6. **10,000-puzzle validation** — throwaway headless scene generated 10,000 Math Grid puzzles (1,429 per band for bands 0–3, 1,428 for bands 4–6) and re-checked each one: exactly one solution under its tile inventory, all six equations hold on the completed board, given cells match the solution, tile count matches the hidden-cell count, centre cell hidden, unique generator seed. Result: 10,000 generated, 0 failures, 0 empty results. Per-band times ranged from ~1.3s (Beginner) to ~17.9s (Master). A separate 300-try-per-band rejection probe showed single-try acceptance from 100% (Beginner) down to 88.7% (Master), with rejection only from the generator's uniqueness check.
7. **Large validation rerun with full counts** — headless scene called the single-try generator until 10,000 puzzles were verified unique, counting every try. Per band (Beginner→Grandmaster): tries 1429/1433/1443/1463/1451/1573/1501, rejected 0/4/14/34/23/145/73. Totals: 10,293 tries = 10,000 verified unique + 293 rejected, 0 failures. Each accepted puzzle was re-checked independently (one solution, valid equations, tile inventory, given cells, centre hidden).

8. **New-features audit (throwaway `_audit5`)** — 45 achievements, mastery tiers (30 done/70% = Gold), challenge-code round-trip, workout lengths (Quick=2, Extended>=6), Mistake Notebook add/remove, monetization test double, all 24 games instantiate + `start_game` at 130% text/high contrast with no small text, Math Grid "Show me how" produces step lines. Result: `AUDIT5_BAD=0`.
9. **10,000-puzzle rerun (2026-12-13)** — per-band tries 1428/1430/1433/1458/1452/1581/1520 = 10,302 tries; 9,996 verified unique (1,428/band) + 306 rejected by the uniqueness check; 0 failures. Each accepted puzzle re-checked for one solution and valid equations.
10. **Android export attempt (retried 2026-12-13)** — `--export-debug "Android Debug"` fails again with exit 1 and no APK in `build/`. Godot errors: `No export template found at .../export_templates/4.7.2.stable/android_debug.apk` (and the release template), `A valid Java SDK path is required in Editor Settings.`, then `Project export for preset "Android Debug" failed.` State on this PC: `export_templates/` is empty; `editor_settings-4.7.tres` has `export/android/java_sdk_path = ""` and `export/android/android_sdk_path = "C:\\Users\\user\\AppData\\Local/Android/Sdk"` (that SDK folder exists); Java 26 at `C:/Program Files/Java/jdk-26.0.2` and Android Studio JBR both exist on disk but are not set in Editor Settings; `adb devices` shows no attached device. Fix: install the 4.7.2 export templates, set the Java SDK path and debug keystore in Editor Settings, attach a device, then rerun the same command.

11. **Achievements/mastery audit (throwaway `_audit7`)** — 50 achievements, every id has an unlock call site (static scan: 50 defined, 50 called, 0 dead, 0 duplicates); Comeback Champion unlocks on the second imperfect puzzle, Precision Thinker after 5 puzzles at 90%+ in a row, Silver/Platinum/Master mastery achievements unlock at their tiers, `mastery_next` returns the next tier target and is empty at Master, Zen and Daily Puzzle flags unlock. Result: `AUDIT7_BAD=0`.

12. **Workout main-path test (`tests/test_workout_main_path.tscn`, kept)** — instantiates the real `main.tscn`, finishes the splash, drives `_start_workout` → preview → `_begin_workout_run` → `_run_workout_item`, then calls `finish_session` on the launched screen (standard 4-exercise workout). Checks, through real buttons only: queue index 0→1 through main's `session_finished` router with exactly one puzzle/XP gain; the real header Skip button after a finish changes nothing; a replay via the real again button finishes with no XP, no puzzle/stat, and no queue move; **Skip during a replay** — the real again button starts a replay of the still-queued exercise, the rebuilt header Skip button is pressed, and the queue advances by one `skipped` entry for that game with no XP change, through main's `_workout_skip_current` routing. Result: `TEST_WORKOUT_BAD=0`, exit 0. Regression proofs: with `workout_game_id = ""` temporarily injected into `start_game`, the test fails 6 checks (incl. `Skip during replay advances index 1->2`); with the replay flag line removed from `make_again_button`, it fails 2 (`marked replay` checks); restored, it passes. Review cleanup (2026-12-13): removed the now-redundant `_restart_keep_workout` helper and the again-button identity restore (identity survives `start_game`, so both did nothing), removed the duplicated replay-finish path B, and made section 4 unconditional (standard length), so every section always runs. Bug guarded: `GameScreenBase.start_game` keeps the workout identity main sets; clearing it there routes a workout finish as free training and the queue never advances.

13. **Week card test (`tests/test_share_card.tscn`, kept)** — seeds a known profile (123 puzzles, 4 workouts, 987 XP, rank Strategist, 6-day streak), renders `ShareCard.render_week_card()`, saves the PNG to `user://thinkfit_week_card.png` exactly like the Progress screen, then reloads the file and checks: 540x360 RGBA8; all four stat lines carry the seeded numbers; every line fits the card width; every glyph is defined; white text pixels > 2000 (got 16,554), background pixels > half the image, and the title/stats bands have letter gaps (not solid blocks). Result: `TEST_SHARECARD_BAD=0`, exit 0. Regression proof: with the text drawing removed (flat blue card), the test fails (`not blank`, `text in left block`, `TEST_SHARECARD_BAD=2`); restored, it passes.
    Note: the bundled Inter font could not be rasterised into an Image in headless runs (its glyph sheet UV rects overlap every letter; `draw_string` with an Image target needs a canvas item; viewport capture returns null headless). The card therefore draws from a small built-in 5x7 block alphabet — readable on every platform, verified by eye from the saved PNG.

## Not yet done

- On-device Android testing — export needs Godot 4.7.2 templates + Java SDK path set in Editor Settings, then a phone/emulator (none attached).
- Touch/drag interaction testing, screen-size matrix, accessibility configuration testing.
- Save-corruption and migration tests beyond code review.
- Performance measurements (FPS, memory, startup time).

## How to re-run the import check

```bash
"/c/Users/user/Desktop/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe" --headless --import --path .
```

Note: `--check-only --script <file>` can falsely report autoload identifiers (`ThemeManager`, `AppState`, …) as missing. Trust the full import instead.
