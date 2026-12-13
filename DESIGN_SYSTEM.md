# Think Fit — Design System

Implemented in `autoload/theme_manager.gd`; screens are built in code.

## Colours

| Role | Colour |
|---|---|
| Brand blue | `#4968F2` |
| Background | `#F5F6FC` |
| Ink / soft ink | `#1D2440` / `#5B6478` |
| Arithmetic | `#4385F5` |
| Memory | `#9464E8` |
| Logic | `#F5A447` |
| Critical Thinking | `#25B5A1` |
| Focus | `#F16D79` |
| Spatial | `#35B6D4` |

## Components

- `make_label(text, size, colour, bold)`, `make_button(...)`, `make_chip(...)`, `card_style(...)`, `button_style(...)`, `dept_color(dept_id)`.
- Rounded cards/buttons (16–20px radii), 52px minimum button height, generous spacing, scrollable screens with 16–18px margins.
- Bottom navigation: Home, Train, Learn, Progress, Profile (64x56 targets).
- Splash: brand-blue background, "think fit." wordmark, tagline, error302 Studios credit; animated unless reduced motion is on.

## Principles and gaps

- Colour is never the only feedback: symbols/text (✓, ★, mistake counts) accompany colour.
- The engine default font is used. A licensed font (e.g. Inter/Nunito Sans) still needs to be bundled and its licence recorded.
- Dark theme and app-wide text scaling are not yet implemented; settings exist in Profile but are only partially applied.
