class_name ShareCard
extends RefCounted
## Shareable weekly progress card (NEW). Renders one image with the
## week's results as drawn text. No network cost; the app saves it to
## user:// so the player can share it with any app.
##
## The letters are drawn from a small built-in 5x7 block pattern. The
## bundled font cannot be rasterised into an Image headless (its glyph
## sheet UV rects ship as rotated atlas cells, and the engine's own
## draw_string needs a canvas item), so a tiny self-contained alphabet
## is the reliable path on every platform. Each letter is a grid of
## cells; one pen stroke per cell. The four stat lines are checked by
## tests/test_share_card.tscn, which also fails on solid-block bands.

const CARD_W := 540
const CARD_H := 360
const MARGIN_X := 36
const BG := Color("#4968F2")
const FG := Color.WHITE
const FG_SOFT := Color(1.0, 1.0, 1.0, 0.78)
const TITLE_SCALE := 4  # cell px per pattern cell for the title
const BODY_SCALE := 4
const SLOGAN_SCALE := 3
const CELL_GAP := 1  # pattern columns between two letters

# 5x7 patterns, rows top to bottom. '#' = painted, '.' = empty.
const GLYPHS := {
	"A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
	"B": ["11110", "10001", "10001", "11110", "10001", "10001", "11110"],
	"C": ["01110", "10001", "10000", "10000", "10000", "10001", "01110"],
	"D": ["11100", "10010", "10001", "10001", "10001", "10010", "11100"],
	"E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
	"F": ["11111", "10000", "10000", "11110", "10000", "10000", "10000"],
	"G": ["01110", "10001", "10000", "10111", "10001", "10001", "01111"],
	"H": ["10001", "10001", "10001", "11111", "10001", "10001", "10001"],
	"I": ["01110", "00100", "00100", "00100", "00100", "00100", "01110"],
	"K": ["10001", "10010", "10100", "11000", "10100", "10010", "10001"],
	"L": ["10000", "10000", "10000", "10000", "10000", "10000", "11111"],
	"M": ["10001", "11011", "10101", "10101", "10001", "10001", "10001"],
	"N": ["10001", "11001", "10101", "10011", "10001", "10001", "10001"],
	"O": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
	"P": ["11110", "10001", "10001", "11110", "10000", "10000", "10000"],
	"R": ["11110", "10001", "10001", "11110", "10100", "10010", "10001"],
	"S": ["01111", "10000", "10000", "01110", "00001", "00001", "11110"],
	"T": ["11111", "00100", "00100", "00100", "00100", "00100", "00100"],
	"U": ["10001", "10001", "10001", "10001", "10001", "10001", "01110"],
	"V": ["10001", "10001", "10001", "10001", "10001", "01010", "00100"],
	"W": ["10001", "10001", "10001", "10101", "10101", "10101", "01010"],
	"X": ["10001", "01010", "00100", "00100", "00100", "01010", "10001"],
	"Y": ["10001", "10001", "01010", "00100", "00100", "00100", "00100"],
	"Z": ["11111", "00001", "00010", "00100", "01000", "10000", "11111"],
	"0": ["01110", "10001", "10011", "10101", "11001", "10001", "01110"],
	"1": ["00100", "01100", "00100", "00100", "00100", "00100", "01110"],
	"2": ["01110", "10001", "00001", "00010", "00100", "01000", "11111"],
	"3": ["11110", "00001", "00001", "01110", "00001", "00001", "11110"],
	"4": ["00010", "00110", "01010", "10010", "11111", "00010", "00010"],
	"5": ["11111", "10000", "11110", "00001", "00001", "10001", "01110"],
	"6": ["00110", "01000", "10000", "11110", "10001", "10001", "01110"],
	"7": ["11111", "00001", "00010", "00100", "01000", "01000", "01000"],
	"8": ["01110", "10001", "10001", "01110", "10001", "10001", "01110"],
	"9": ["01110", "10001", "10001", "01111", "00001", "00010", "01100"],
	":": ["00000", "00100", "00100", "00000", "00100", "00100", "00000"],
	".": ["00000", "00000", "00000", "00000", "00000", "01100", "01100"],
	"-": ["00000", "00000", "00000", "01110", "00000", "00000", "00000"],
	"—": ["00000", "00000", "00000", "01110", "00000", "00000", "00000"],
	"·": ["00000", "00000", "00000", "00100", "00000", "00000", "00000"],
	" ": ["00000", "00000", "00000", "00000", "00000", "00000", "00000"],
}


static func lines_for(stats: Dictionary, xp: int, rank: String, streak: int) -> Array:
	return [
		{"scale": TITLE_SCALE, "color": FG, "text": "THINK FIT - MY WEEK"},
		{"scale": BODY_SCALE, "color": FG, "text": "PUZZLES: %d" % int(stats.get("puzzles", 0))},
		{"scale": BODY_SCALE, "color": FG, "text": "WORKOUTS: %d" % int(stats.get("workouts", 0))},
		{"scale": BODY_SCALE, "color": FG, "text": "XP: %d - %s" % [xp, rank.to_upper()]},
		{"scale": BODY_SCALE, "color": FG, "text": "STREAK: %d DAYS" % streak},
		{"scale": SLOGAN_SCALE, "color": FG_SOFT, "text": "Train. Think. Improve."},
	]


static func render_week_card() -> Image:
	var img := Image.create(CARD_W, CARD_H, false, Image.FORMAT_RGBA8)
	img.fill(BG)
	var stats := _week_stats()
	var rows := lines_for(stats, AppState.get_xp(), AppState.get_rank(),
		int(AppState.profile.get("streak_days", 0)))
	_draw_lines(img, rows)
	return img


static func _draw_lines(img: Image, rows: Array) -> void:
	# Top margin, one gap under the title, stats stay together.
	# One pattern cell = `scale` px; a letter is 5 cells wide, 7 tall.
	var y := 44
	for i in range(rows.size()):
		var row: Dictionary = rows[i]
		var scale := int(row["scale"])
		var text := String(row["text"])
		_draw_line(img, text, Vector2i(MARGIN_X, y), scale, row["color"] as Color)
		y += 7 * scale + 16
		if i == 0:
			y += 14


static func _draw_line(img: Image, text: String, pos: Vector2i, scale: int, color: Color) -> void:
	var x := pos.x
	var y := pos.y
	for ch in text:
		var key := String(ch).to_upper()
		var pat: Array = GLYPHS.get(key, GLYPHS[" "])
		for r in range(7):
			var bits := String(pat[r])
			for c in range(5):
				if bits[c] == "1":
					_fill_cell(img, x + c * scale, y + r * scale, scale, color)
		x += 5 * scale + CELL_GAP * scale


static func _fill_cell(img: Image, x: int, y: int, scale: int, color: Color) -> void:
	# One pattern cell, clipped to the card edges.
	for yy in range(scale):
		var py := y + yy
		if py < 0 or py >= img.get_height():
			continue
		for xx in range(scale):
			var px := x + xx
			if px < 0 or px >= img.get_width():
				continue
			img.set_pixel(px, py, color)


static func _week_stats() -> Dictionary:
	# Stored totals (kept simple; full history needs a daily log).
	return {
		"puzzles": int(AppState.profile.get("puzzles_completed", 0)),
		"workouts": int(AppState.profile.get("workouts_completed", 0)),
	}
