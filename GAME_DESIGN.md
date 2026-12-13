# Think Fit — Game Design

Six departments, four games each (24 total). Every game uses `GameScreenBase` (`start_game`, hints, mistakes, `finish_session`, result panel, stars) and reports results to `AppState`.

## Arithmetic (blue #4385F5)
- **Math Grid** — flagship mathematical crossword. Completed-board generation, hidden cells (centre always hidden), exact tile inventory, unique-solution solver, teaching hints, undo/redo, active-puzzle save/resume.
- **Target Number** — combine dealt numbers with + − × ÷ (no remainder) to hit a reachable target, evaluated left-to-right as the on-screen instructions state.
- **Number Patterns** — arithmetic/geometric/square/Fibonacci-like/descending sequences; player types the next term.
- **Equation Lab** — missing operator, balance (`a + x = total`), percentage, and order-of-operations questions.

## Memory (purple #9464E8)
- **Memory Grid**, **Sequence Master** (visual pad playback), **Memory Palace** (two authored rooms, timed study then questions), **Route Recall**.

## Logic & Problem-Solving (orange #F5A447)
- **Block Escape** (sliding blocks, exit gap), **Tower Master** (Hanoi-style), **Logic Grid** (clue sets admitted only when the permutation counter finds exactly one solution), **Resource Architect** (visit houses within a fuel budget derived from a greedy route).

## Critical Thinking (teal #25B5A1)
- **Detective Files** (authored cases with explanations), **Logic Lab**, **Evidence Inspector**, **Decision Room** (trade-off scenarios).

## Focus & Attention (coral #F16D79)
- **Symbol Hunter**, **Spot the Change**, **Focus Switch** (changing sorting rule), **Signal Match** (respond to target signals only).

## Spatial Reasoning (cyan #35B6D4)
- **Shape Rotation**, **Tangram Studio** (place pieces on the target grid), **Cube Challenge**, **Path Designer**.

Difficulty is an integer band 0–6 (Beginner…Grandmaster for Math Grid). Most games scale counts/ranges with the band.
