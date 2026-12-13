# Think Fit — Monetization

Status: **no monetization is implemented.** There are no ads, no in-app purchases, no SDKs and no network calls in the current build. The game is fully playable offline with no account.

## Planned model (from the master specification)

- Free forever: all six departments, core games, unlimited generated puzzles, daily workouts, basic statistics, essential learning explanations, offline play.
- Premium (initially a one-time upgrade): ad removal, extra authored collections, advanced statistics, custom workout programs, extra detective cases, visual themes.
- Ads, when added, only as optional rewarded or restrained interstitial placements — never during puzzles, memory challenges, explanations, or immediately after a mistake.
- A `MonetizationAdapter` with a development mock must precede any real SDK, with privacy/child-safety review before enabling production ads or purchases.

## Current build

- Cost to run at launch: KSh 0 recurring infrastructure (no backend).
- No purchase or ad code paths exist to test yet.
