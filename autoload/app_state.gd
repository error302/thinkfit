extends Node
## Central player state + progression (spec sections 13, 17, 18, 21).
## Owns the profile, settings, statistics and achievement definitions.
## All changes persist through SaveManager.

signal profile_changed
signal settings_changed
signal achievement_unlocked(achievement_id: String)

const DEFAULT_SETTINGS := {
	"music_volume": 0.7,
	"sfx_volume": 1.0,
	"haptics": true,
	"reduced_motion": false,
	"text_scale": 1.0,
	"high_contrast": false,
	"sound_on": true,
	"language": "en",
}

const RANKS := ["Rookie", "Explorer", "Thinker", "Strategist", "Scholar", "Mastermind", "Grandmaster"]
const RANK_XP := [0, 100, 300, 700, 1500, 3000, 6000]

const ACHIEVEMENTS := {
	"first_puzzle": {"name": "First Steps", "desc": "Complete your first puzzle", "icon": "★"},
	"number_ninja": {"name": "Number Ninja", "desc": "Solve 10 Math Grid puzzles", "icon": "⚡"},
	"perfect_calc": {"name": "Perfect Calculation", "desc": "Finish a puzzle with no mistakes", "icon": "✓"},
	"daily_dedication": {"name": "Daily Dedication", "desc": "Complete a daily workout", "icon": "📅"},
	"personal_best": {"name": "Personal Best", "desc": "Beat a personal accuracy record", "icon": "🏆"},
	"memory_master": {"name": "Memory Master", "desc": "Complete 10 Memory Grid rounds", "icon": "🧠"},
	"logic_legend": {"name": "Logic Legend", "desc": "Complete 10 Logic puzzles", "icon": "⚙"},
	"eagle_eye": {"name": "Eagle Eye", "desc": "Complete 10 Focus rounds", "icon": "👁"},
	"master_detective": {"name": "Master Detective", "desc": "Solve 5 Detective Files cases", "icon": "🔎"},
	"spatial_architect": {"name": "Spatial Architect", "desc": "Complete 10 Spatial rounds", "icon": "◆"},
	"fifty_workouts": {"name": "Marathon Mind", "desc": "Complete 50 workouts", "icon": "🏃"},
	"grandmaster_puzzle": {"name": "Grandmaster Puzzle", "desc": "Solve a Grandmaster Math Grid", "icon": "👑"},
}

var profile: Dictionary = {}
var settings: Dictionary = {}
var session_hook: Callable = Callable()
var _display_sent := {"text_scale": 1.0, "high_contrast": false}


func _ready() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.01, float(DEFAULT_SETTINGS["sfx_volume"]))))
	load_all()


func load_all() -> void:
	var data := SaveManager.load_data()
	if data.is_empty():
		profile = _default_profile()
		settings = DEFAULT_SETTINGS.duplicate()
		_save()
		return
	profile = data.get("profile", _default_profile())
	settings = DEFAULT_SETTINGS.duplicate()
	settings.merge(data.get("settings", {}), true)
	_sync_display_sent()


func _default_profile() -> Dictionary:
	return {
		"id": "local_" + str(Time.get_ticks_msec()),
		"display_name": "Player",
		"xp": 0,
		"level": 1,
		"workouts_completed": 0,
		"puzzles_completed": 0,
		"best_accuracy": 0.0,
		"last_workout_date": "",
		"streak_days": 0,
		"achievements": {},
		"departments": {
			"arithmetic": _default_department(),
			"memory": _default_department(),
			"logic": _default_department(),
			"critical": _default_department(),
			"focus": _default_department(),
			"spatial": _default_department(),
		},
		"active_puzzle": {},
	}


func _default_department() -> Dictionary:
	return {"played": 0, "completed": 0, "correct": 0, "attempts": 0, "hints": 0, "best_accuracy": 0.0, "level": 1}


func _save() -> bool:
	return SaveManager.save_data({"profile": profile, "settings": settings})


func save() -> void:
	_save()
	# Tell screens to rebuild only when a display setting changed.
	# Other saves (name, workout) must not rebuild the screen.
	var now := {"text_scale": float(settings.get("text_scale", 1.0)), "high_contrast": bool(settings.get("high_contrast", false))}
	if not now == _display_sent:
		_display_sent = now
		settings_changed.emit()


func _sync_display_sent() -> void:
	_display_sent = {"text_scale": float(settings.get("text_scale", 1.0)), "high_contrast": bool(settings.get("high_contrast", false))}


func reset_all_data() -> void:
	SaveManager.erase_all()
	profile = _default_profile()
	settings = DEFAULT_SETTINGS.duplicate()
	_save()
	_sync_display_sent()
	profile_changed.emit()
	settings_changed.emit()


func get_xp() -> int:
	return int(profile.get("xp", 0))


func get_rank() -> String:
	var xp := get_xp()
	var rank := RANKS[0]
	for i in range(RANKS.size()):
		if xp >= int(RANK_XP[i]):
			rank = RANKS[i]
	return rank


func get_level() -> int:
	# One level per 100 XP, minimum 1.
	return 1 + get_xp() / 100


func get_department(dept_id: String) -> Dictionary:
	var departments: Dictionary = profile.get("departments", {})
	if not departments.has(dept_id):
		departments[dept_id] = _default_department()
		profile["departments"] = departments
	return departments[dept_id]


func department_accuracy(dept_id: String) -> float:
	var dept := get_department(dept_id)
	var attempts := int(dept.get("attempts", 0))
	if attempts <= 0:
		return 0.0
	return float(int(dept.get("correct", 0))) / float(attempts)


func adaptive_level(dept_id: String) -> int:
	# Bounded moving model from spec section 13: start at 1, rise with mastery,
	# never jump more than one band at a time.
	var dept := get_department(dept_id)
	if int(dept.get("completed", 0)) < 3:
		return 1
	var acc := department_accuracy(dept_id)
	if acc >= 0.85:
		return clampi(int(dept.get("level", 1)) + 1, 1, 7)
	if acc < 0.45:
		return clampi(int(dept.get("level", 1)) - 1, 1, 7)
	return clampi(int(dept.get("level", 1)), 1, 7)


func record_result(result: Dictionary) -> int:
	# result: department, correct, attempts, hints, completed, duration_sec, game_id
	var dept_id := String(result.get("department", "arithmetic"))
	var dept := get_department(dept_id)
	var correct := int(result.get("correct", 0))
	var attempts := int(result.get("attempts", 0))
	var hints := int(result.get("hints", 0))
	var completed := bool(result.get("completed", false))
	dept["played"] = int(dept.get("played", 0)) + 1
	dept["attempts"] = int(dept.get("attempts", 0)) + attempts
	dept["correct"] = int(dept.get("correct", 0)) + correct
	dept["hints"] = int(dept.get("hints", 0)) + hints
	if completed:
		dept["completed"] = int(dept.get("completed", 0)) + 1
	var accuracy := 0.0
	if attempts > 0:
		accuracy = float(correct) / float(attempts)
	if accuracy > float(dept.get("best_accuracy", 0.0)):
		dept["best_accuracy"] = accuracy
	dept["level"] = adaptive_level(dept_id)

	var xp_gain := 0
	if completed:
		profile["puzzles_completed"] = int(profile.get("puzzles_completed", 0)) + 1
		xp_gain += 20
		xp_gain += int(round(accuracy * 30.0))
		xp_gain -= hints * 2
		if attempts > 0 and correct == attempts:
			xp_gain += 10
			_unlock("perfect_calc")
		var today := Time.get_date_string_from_system()
		if String(profile.get("last_workout_date", "")) != today:
			profile["last_workout_date"] = today
			profile["streak_days"] = int(profile.get("streak_days", 0)) + 1
		if accuracy > float(profile.get("best_accuracy", 0.0)) and int(profile.get("puzzles_completed", 0)) > 1:
			profile["best_accuracy"] = accuracy
			_unlock("personal_best")
		_check_completion_achievements(dept_id)
	xp_gain = maxi(0, xp_gain)
	profile["xp"] = int(profile.get("xp", 0)) + xp_gain
	_save()
	profile_changed.emit()
	if session_hook.is_valid():
		session_hook.call(result)
	return xp_gain


func record_workout_completed() -> void:
	profile["workouts_completed"] = int(profile.get("workouts_completed", 0)) + 1
	_unlock("daily_dedication")
	if int(profile["workouts_completed"]) >= 50:
		_unlock("fifty_workouts")
	_save()
	profile_changed.emit()


func _check_completion_achievements(dept_id: String) -> void:
	_unlock("first_puzzle")
	var dept := get_department(dept_id)
	var completed := int(dept.get("completed", 0))
	match dept_id:
		"arithmetic":
			if completed >= 10:
				_unlock("number_ninja")
		"memory":
			if completed >= 10:
				_unlock("memory_master")
		"logic":
			if completed >= 10:
				_unlock("logic_legend")
		"critical":
			if completed >= 5:
				_unlock("master_detective")
		"focus":
			if completed >= 10:
				_unlock("eagle_eye")
		"spatial":
			if completed >= 10:
				_unlock("spatial_architect")


func unlock_achievement(achievement_id: String) -> void:
	_unlock(achievement_id)
	_save()
	profile_changed.emit()


func _unlock(achievement_id: String) -> bool:
	if not ACHIEVEMENTS.has(achievement_id):
		return false
	var owned: Dictionary = profile.get("achievements", {})
	if owned.has(achievement_id):
		return false
	owned[achievement_id] = Time.get_date_string_from_system()
	profile["achievements"] = owned
	achievement_unlocked.emit(achievement_id)
	return true


func has_achievement(achievement_id: String) -> bool:
	var owned: Dictionary = profile.get("achievements", {})
	return owned.has(achievement_id)


func unlocked_count() -> int:
	var owned: Dictionary = profile.get("achievements", {})
	return owned.size()
