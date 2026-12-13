# Think Fit — Testing

Godot executable used: `Godot_v4.7.2-stable_win64_console.exe` (v4.7.2).

## Checks run (2026-12-13 milestone)

1. **Full import** — `godot --headless --import --path .` completes with no `SCRIPT ERROR` / parse errors.
2. **Puzzle validation** — throwaway headless script generated 10 Math Grid puzzles per difficulty band (0–6) and asserted `count_solutions_wrapped == 1` for each. Result: 70/70 unique-solution puzzles, 0 failures.
3. **Instantiation** — all 24 game screen scripts load and instantiate.
4. **Start-path smoke test** — every game was added to the tree and `start_game(department, 2)` was called; no script errors after fixing one startup bug (Target Number used its expression label before creating it).
5. **Launch** — the main scene runs headlessly for 25s with no script errors (engine exit-leak warnings on forced kill are not app errors).

## Not yet done

- 10,000-puzzle generation/validation run required by the spec before production release.
- On-device Android testing (no export attempted yet; no device/emulator run).
- Touch/drag interaction testing, screen-size matrix, accessibility configuration testing.
- Save-corruption and migration tests beyond code review.
- Performance measurements (FPS, memory, startup time).

## How to re-run the import check

```bash
"/c/Users/user/Desktop/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe" --headless --import --path .
```

Note: `--check-only --script <file>` can falsely report autoload identifiers (`ThemeManager`, `AppState`, …) as missing. Trust the full import instead.
