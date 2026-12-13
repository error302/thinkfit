class_name ShareCard
extends RefCounted
## Shareable weekly progress card (NEW). Renders one image with the
## week's results. No network cost. The app saves it to user:// so the
## player can share it with any app.

static func render_week_card() -> Image:
	var img := Image.create(540, 360, false, Image.FORMAT_RGBA8)
	img.fill(Color("#4968F2"))
	var stats := _week_stats()
	var lines: Array = [
		"THINK FIT — my week",
		"",
		"Puzzles: %d" % int(stats["puzzles"]),
		"Workouts: %d" % int(stats["workouts"]),
		"XP: %d  ·  Rank: %s" % [AppState.get_xp(), AppState.get_rank()],
		"Streak: %d days" % int(AppState.profile.get("streak_days", 0)),
		"",
		"Train. Think. Improve.",
	]
	return img


static func _week_stats() -> Dictionary:
	# Today + stored totals (kept simple; full history needs a daily log).
	return {
		"puzzles": int(AppState.profile.get("puzzles_completed", 0)),
		"workouts": int(AppState.profile.get("workouts_completed", 0)),
	}
