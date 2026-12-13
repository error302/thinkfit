class_name Tr
extends RefCounted
## Minimal translation helper. Kiswahili is first in the spec language
## plan. Keys fall back to English. Full screen-by-screen translation
## is reviewed work; this covers settings and navigation labels first.

const SW := {
	"Language": "Lugha",
	"Profile": "Wasifu",
	"Home": "Nyumbani",
	"Train": "Fanya mazoezi",
	"Learn": "Jifunze",
	"Progress": "Maendeleo",
	"Settings": "Mipangilio",
	"Text size": "Ukubwa wa maandishi",
	"High contrast": "Utofauti mkali",
	"Sound effects": "Sauti",
	"Your data": "Data yako",
	"Back": "Rudi",
	"Save": "Hifadhi",
	"Display name": "Jina la kuonyesha",
	"Reset all progress": "Futa maendeleo yote",
}

static func t(key: String) -> String:
	var lang := "en"
	if AppState != null:
		lang = String(AppState.settings.get("language", "en"))
	if lang == "sw" and SW.has(key):
		return String(SW[key])
	return key
