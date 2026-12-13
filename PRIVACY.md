# Think Fit — Privacy

Status of the current build:

- **No account, no sign-in, no analytics, no advertising SDK, no network calls.**
- All progress (profile name entered locally, XP, statistics, settings, active puzzle) is stored only on the device in Godot user storage (`user://thinkfit_save.json` plus a backup file).
- The only identifiers are a locally generated profile id (`local_<timestamp>`) stored in the save file; nothing is transmitted.
- Optional export writes `user://thinkfit_export.json` on the device for the player. "Reset all progress" deletes the save files.
- No precise location, contacts, camera, microphone or device-identifier access is requested or used.

Before any future release with ads, purchases, analytics or accounts: publish a privacy policy matching actual SDK behaviour, complete Play Store Data Safety and Families/child-safety declarations, and obtain consent where required. Do not transmit puzzle answers or performance records without a justified, disclosed purpose.
