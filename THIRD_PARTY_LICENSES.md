# Think Fit — Third-Party Licenses

Current build dependencies:

| Component | Licence | Notes |
|---|---|---|
| Godot Engine 4.7.2 | MIT | Engine/runtime only; not redistributed in this repository. |
| Engine default font | OFL (Godot default font licence) | Used because no custom font is bundled yet. |

- No third-party code, art, audio or fonts are included in the repository at this milestone. All sound effects are synthesized at runtime by `autoload/audio_manager.gd`; all UI is drawn with engine controls and `StyleBoxFlat`.
- Before bundling a font (e.g. Inter or Nunito Sans), add its licence file here and confirm mathematical glyph coverage.
- Record any future SDK/addon licences in this file before merging them.
