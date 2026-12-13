# Think Fit — Puzzle Generation

## Math Grid engine (`core/puzzle_generation/`)

- `math_expression.gd` — exact rational arithmetic. Values are `[numerator, denominator]` pairs, denominator > 0, always reduced; `den == 0` yields an invalid empty result. No floating-point comparison is used for equation checking.
- `math_grid_generator.gd` — seeded generation:
  1. Build a completed 3x3 board from a 2x2 seed block; the bottom-right cell must satisfy both its row and column operator, otherwise the attempt is discarded.
  2. Hide a difficulty-dependent number of cells (2–3 at Beginner up to 5–7 at Master/Grandmaster; centre cell always hidden).
  3. Derive the tile inventory as a multiset of the hidden values.
  4. Verify with the solver that exactly **one** solution exists under that inventory; otherwise reject and retry with a new attempt seed (bounded attempts, 120).
- `math_grid_solver.gd` — MRV backtracking. Candidates come from the remaining tile multiset (identical tiles are indistinguishable). Partial equations are pruned via `solve_missing` consistency checks. `count_solutions_wrapped(puzzle, limit)` stops at the limit.

## Difficulty bands

0 Beginner (+/−, small integers), 1 Easy, 2 Medium, 3 Hard, 4 Expert (some halves), 5 Master, 6 Grandmaster (hidden-cell count and operand ranges rise). Values are band-checked after generation.

## Verification performed

Headless test generated 10 puzzles per band (70 total) and confirmed each accepted puzzle has exactly one solution. The 10,000-puzzle validation run (1,429 per band 0–3, 1,428 per band 4–6, 0 failures, unique seeds; per-band times ~1.3s–17.9s; single-try acceptance 88.7%–100%) completed on 2026-12-13. Full counts in `TESTING.md`.

## Other games

Logic Grid admits a clue set only when its permutation counter finds exactly one assignment. Other games generate parameters procedurally from the difficulty band; see `TESTING.md` for what has and has not been machine-verified.
