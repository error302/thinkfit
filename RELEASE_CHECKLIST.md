# Think Fit — Release Checklist

## Code and content

- [ ] Full headless import passes with no script errors.
- [x] 10,000 Math Grid puzzles validated across all difficulty bands (spec §29) — done 2026-12-13, 0 failures (see `TESTING.md`).
- [ ] All 24 games playtested on a real Android device (touch, drag, small screens). Checklist prepared in `PHONE_PLAYTEST.md`; run it once a debug APK and a device exist.
- [ ] No placeholder buttons or screens; every visible control works.
- [ ] Daily workout queue implemented (currently the Home button opens Train).
- [ ] Achievements expanded toward the spec target of 40+.
- [ ] Bundled font licence recorded in `THIRD_PARTY_LICENSES.md`.

## Android / Play Store

- [ ] Android export preset created; debug APK installs and runs on device.
- [ ] Confirm package id `com.error302studios.thinkfit` ownership/naming.
- [ ] Signing credentials configured outside the repository; release AAB produced.
- [ ] Target SDK / Play requirements verified against current policies.
- [ ] App icon (beyond placeholder `icon.svg`), feature graphic and screenshots prepared.
- [ ] Store listing text, privacy policy URL, Data Safety, content rating, target audience and ads declarations completed truthfully for the shipped build.

## Privacy and monetization

- [ ] Privacy disclosures match actual behaviour (currently: no network, no SDKs).
- [ ] No ads/IAP until adapter, mock testing and child-safety review are done.

## Performance

- [ ] FPS, memory and startup measured on a low-end reference device; results recorded.
- [ ] Budget check: initial download under 100 MB where practical.

Do not publish or submit without the project owner's authorization.
