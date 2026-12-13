# Think Fit — Phone Playtest Checklist

Prepared 2026-12-13. **Do not start until both gates pass:**
a debug APK exists at `build/thinkfit-debug.apk`, and a phone or emulator is connected (`adb devices` shows it).

For every line: mark PASS, or note the fail (screen, steps, what you saw). Fix fails before release.

## Gate 0 — ready to start

- [ ] Godot 4.7.2 export templates installed (Editor > Manage Export Templates). This was the only export blocker left in `TESTING.md` item 10.
- [ ] APK built: `godot --export-debug "Android Debug" build/thinkfit-debug.apk` exits 0 and the file exists.
- [ ] Device connected and visible: `adb devices` lists one `device` (not `unauthorized`, not empty).
- [ ] APK installed: `adb install -r build/thinkfit-debug.apk` succeeds.
- [ ] App opens to the splash, then Home. No crash, no black screen.
- [ ] Airplane mode ON for the whole playtest. The app must work fully offline (no account, no network).

Record first: phone model ________ · Android version ________ · screen size ________ · app version 0.1.0

## Section A — all 24 games (Train tab)

For each game: open it from Train, play at least one full round with touch, finish or quit it, and confirm the result screen shows. Also confirm Back returns to Train with no freeze.

Play with real taps and drags. Headless tests never touched the drag games, so watch those most.

### Arithmetic
- [ ] Math Grid — place tiles by tap/drag, hint, undo/redo, "Show me how", New puzzle. Quit mid-puzzle, reopen: resume works.
- [ ] Target Number — combine numbers to hit the target. Buttons reachable with the thumb.
- [ ] Number Patterns — pick the next number in the sequence.
- [ ] Equation Lab — fix operators/values. Text readable, cells big enough to tap.

### Memory
- [ ] Memory Grid — memorise, rebuild the pattern. Watch the timer phase.
- [ ] Sequence Master — watch, then tap pads in order. Pad sounds play.
- [ ] Memory Palace — explore the room, answer questions.
- [ ] Route Recall — draw the route with a finger drag. Line follows the finger.

### Logic
- [ ] Block Escape — slide blocks by drag to free the escape block. Reset button works.
- [ ] Tower Master — drag/tap discs one at a time to the third peg.
- [ ] Logic Grid — use clues, match people/items/places.
- [ ] Resource Architect — plan deliveries under the limits.

### Critical thinking
- [ ] Detective Files — read evidence, pick the conclusion.
- [ ] Logic Lab — judge valid/invalid reasoning.
- [ ] Evidence Inspector — does the evidence support the claim?
- [ ] Decision Room — weigh trade-offs, choose with reasons.

### Focus
- [ ] Symbol Hunter — find every target symbol. Small symbols must stay tappable.
- [ ] Spot the Change — find the one difference between two scenes.
- [ ] Focus Switch — follow the sorting rule, survive the silent rule change.
- [ ] Signal Match — respond to the right signals only, fast.

### Spatial
- [ ] Shape Rotation — rotated shape vs mirrored shape.
- [ ] Tangram Studio — arrange pieces to fill the silhouette.
- [ ] Cube Challenge — read cube nets and folded cubes.
- [ ] Path Designer — connect the dots by dragging under the rules.

### Every game, same checks
- [ ] No clipped text at the edges. No button cut off by the screen edge.
- [ ] Sounds play (correct/wrong/click). Vibration, if on, is felt once per event, not stuck.
- [ ] Rotate the phone: app stays portrait, no stretch or black bars breaking layout.
- [ ] Background the app (Home button), wait 1 minute, return: game state intact, no restart.
- [ ] Kill and relaunch the app mid-game: progress/XP saved, no crash on load.

## Section B — daily workout flow

- [ ] Home shows the daily workout card. Tap it: preview lists today's exercises.
- [ ] Length choices work: Quick / Standard / Extended / Custom (1–10). Change applies to the next workout.
- [ ] Start: first exercise opens. "Exercise x of y" (or equivalent) is clear.
- [ ] Finish exercise 1 by playing it: result counts ONCE. XP shown once.
- [ ] Next exercise opens from the result panel (Next/End buttons present).
- [ ] Skip header button mid-exercise: queue advances, entry shows "Skipped".
- [ ] Replay ("Play again") after a finish: same game again, but grants NO extra XP and does not move the queue. Skip during that replay still skips the queued exercise.
- [ ] Finish the last exercise: summary screen shows done states + skipped count.
- [ ] Reopen the workout the same day: finished state sticks, no double credit.
- [ ] Offline: whole flow works in airplane mode.

## Section C — text size and high contrast (Profile tab > Settings)

Settings live in Profile: "Text size" buttons 90% / 100% / 115% / 130%, and the "High contrast" toggle.

- [ ] At 130%: text grows on EVERY screen — Home, Train, all 5 tabs, a game screen, the workout preview, and Progress. Tab bar stays usable (no overlap, no cut-off labels).
- [ ] At 130% in a game: tiles, pads and buttons grow but stay inside the screen and stay tappable. Grids do not spill off the edge.
- [ ] At 90%: text shrinks everywhere, still readable, nothing overlaps.
- [ ] High contrast ON: ink goes black/strong on every screen and inside every game (fills, marks, disabled buttons included). Read all text in bright light.
- [ ] High contrast ON + 130% together: worst case. Every screen still fits, nothing is cut off.
- [ ] Change text size MID-GAME (background app, change, return): the open game rebuilds with the new size, no crash, workout identity kept (Skip still works).
- [ ] Restart the app: text size and high contrast persist.
- [ ] Reset both to 100% / OFF when done.

## Section D — small-screen layout

Design size is 540x960 portrait (`canvas_items` stretch, aspect expand). Test on the smallest phone you have; if only a large phone exists, note that gap as a fail risk.

- [ ] Smallest available screen: no horizontal scroll needed anywhere. No sideways cut-off.
- [ ] Home: daily card, resume card, zones all fully visible by scrolling vertically only.
- [ ] Train: all 6 department sections and 24 game cards reachable by vertical scroll. Card text wraps, never overflows the card.
- [ ] Header + Skip/Next buttons in games: reachable by thumb, not hidden behind the tab bar.
- [ ] Bottom tab bar (Home/Train/Learn/Progress/Profile): all 5 labels visible, tap targets big enough, not clipped by gesture bar/notch.
- [ ] Keyboard: open the name field in Profile — keyboard does not cover the Save button permanently; after closing, layout is intact.
- [ ] Notch / punch-hole camera: title and buttons are not hidden under it.
- [ ] Long text: set a long display name and the longest rank; Profile header and week card still fit.
- [ ] Week card from Progress ("Make my week card"): PNG saves, shares/opens in Gallery or Files, shows puzzles/workouts/XP/rank/streak as readable text, nothing cut off. (Headless proof exists; confirm on device.)

## Section E — shell sanity (quick pass)

- [ ] All 5 tabs open: Home, Train, Learn (12 lessons), Progress (stats + achievements), Profile.
- [ ] No dead buttons: tap every visible button on each tab once. Modes (Daily/Zen/Endless), printable packs, challenge code, export progress — each does something visible.
- [ ] Learn: all 12 lessons open and scroll.
- [ ] Progress: department cards, mastery tier + next-tier line, achievements count update after playing (play one game, check XP/stats moved once).
- [ ] Sound toggle OFF: silence. Haptics toggle: vibration follows it. Reduced motion: noted, no crash.
- [ ] Language → Kiswahili: labels that have translations switch; app stays usable (starter pack only — note any English leftovers, do not fail the build for them).
- [ ] Export progress writes `thinkfit_export.json` in app storage (check via file manager/adb if available).
- [ ] Reset all progress: confirm dialog/behaviour is sane, app returns to a clean state, no crash.

## Result record

- Date: ________ · Tester: ________ · Device: ________
- APK build date/hash: ________
- Fails found: ________
- Verdict: PASS / FAIL (list blocking fails)
