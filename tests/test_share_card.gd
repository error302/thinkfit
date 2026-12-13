extends Node
## Headless proof for the week card: the saved PNG must exist and must
## not be the flat background colour. A blank card would read as one
## solid colour with no white text pixels at all.
##
## Checks:
## - render_week_card() returns a 540x360 image.
## - Saving the PNG to user:// succeeds and the file opens again.
## - The saved file holds many pixels near white (the drawn text) and
##   many pixels of the brand background (the flat fill).
## - The four stat lines carry the live profile numbers (seeded here).
## - Every line's letters stay inside the card (no clipped overflow).
## - No solid-block rows: text bands must have gaps (real letters,
##   not a filled rectangle). Regression guard for the glyph-sheet bug.
##
## Run as a scene headless (never --script): autoloads must be live.

const PATH := "user://thinkfit_week_card.png"
const BG := Color("#4968F2")
const W := 540
const H := 360

var _bad := 0


func _ready() -> void:
	_run()


func _run() -> void:
	await get_tree().process_frame
	_seed_profile()
	var stats := ShareCard._week_stats()
	_check(int(stats["puzzles"]) == 123, "week stats puzzles=123 (got %s)" % stats["puzzles"])
	_check(int(stats["workouts"]) == 4, "week stats workouts=4 (got %s)" % stats["workouts"])

	var img := ShareCard.render_week_card()
	_check(img.get_size() == Vector2i(W, H), "card size 540x360 (got %s)" % img.get_size())
	_check(img.get_format() == Image.FORMAT_RGBA8, "card format RGBA8 (got %s)" % img.get_format())

	# Text lines must carry the real numbers and rank.
	var rows := ShareCard.lines_for(stats, AppState.get_xp(), AppState.get_rank(),
		int(AppState.profile.get("streak_days", 0)))
	var texts: Array = []
	for r in rows:
		texts.append(String((r as Dictionary)["text"]))
	_check(texts.has("PUZZLES: 123"), "line PUZZLES 123 present: %s" % str(texts))
	_check(texts.has("WORKOUTS: 4"), "line WORKOUTS 4 present: %s" % str(texts))
	_check("XP: 987" in str(texts) and "STRATEGIST" in str(texts), "line XP/RANK present: %s" % str(texts))
	_check(texts.has("STREAK: 6 DAYS"), "line STREAK 6 DAYS present: %s" % str(texts))

	# Every line fits the card width (else the PNG would cut text off).
	# Width = letters * (5 cells + 1 gap) at the line's scale.
	for r in rows:
		var row := r as Dictionary
		var t := String(row["text"])
		var sc := int(row["scale"])
		var w := t.length() * (5 * sc + sc)
		_check(ShareCard.MARGIN_X + w <= W + 1, "line fits width: '%s' w=%d" % [t, w])

	# Every glyph the card uses must exist in the pattern (no blanks).
	var missing := ""
	for t in texts:
		for ch in String(t):
			var k := String(ch).to_upper()
			if not ShareCard.GLYPHS.has(k):
				missing += k
	_check(missing == "", "all glyphs defined (missing: %s)" % missing)

	# Save exactly like the Progress screen does.
	var err := img.save_png(PATH)
	_check(err == OK, "save_png err=OK (got %d)" % err)
	var back := Image.load_from_file(PATH)
	_check(back != null, "saved PNG reloads")
	if back != null:
		var white := 0
		var bg := 0
		var total := W * H
		for y in range(back.get_height()):
			for x in range(back.get_width()):
				var c := back.get_pixel(x, y)
				if c.r > 0.92 and c.g > 0.92 and c.b > 0.92 and c.a > 0.5:
					white += 1
				elif c.is_equal_approx(BG):
					bg += 1
		print("SHARECARD white_px=", white, " bg_px=", bg, " total=", total)
		_check(white > 2000, "not blank: white text px > 2000 (got %d)" % white)
		_check(bg > total * 0.5, "background fill kept: bg px > half (got %d)" % bg)
		# Text must sit in the left block, not only in some corner.
		var in_block := 0
		for y in range(back.get_height()):
			for x in range(0, 420):
				var c := back.get_pixel(x, y)
				if c.r > 0.92 and c.g > 0.92 and c.b > 0.92 and c.a > 0.5:
					in_block += 1
		_check(in_block > 2000, "text in left block (got %d)" % in_block)

		# Real letters, not solid blocks: in the title band some rows
		# must be mostly empty (gaps between letter strokes) and the
		# densest row must stay under 80% white.
		_check(_band_has_gaps(back, 30, 110), "title band has letter gaps (not solid)")
		_check(_band_has_gaps(back, 140, 210), "stats band has letter gaps (not solid)")

	print("TEST_SHARECARD_BAD=%d" % _bad)
	get_tree().quit(mini(_bad, 100))


func _band_has_gaps(img: Image, y0: int, y1: int) -> bool:
	var densest := 0.0
	for y in range(y0, min(y1, img.get_height())):
		var white := 0
		for x in range(img.get_width()):
			var c := img.get_pixel(x, y)
			if c.r > 0.92 and c.g > 0.92 and c.b > 0.92 and c.a > 0.5:
				white += 1
		densest = maxf(densest, float(white) / float(img.get_width()))
	return densest < 0.80


func _seed_profile() -> void:
	# One known state, so the checks do not depend on a saved profile.
	AppState.profile["puzzles_completed"] = 123
	AppState.profile["workouts_completed"] = 4
	AppState.profile["streak_days"] = 6
	AppState.profile["xp"] = 987


func _check(ok: bool, label: String) -> void:
	if not ok:
		_bad += 1
		print("FAIL: ", label)
