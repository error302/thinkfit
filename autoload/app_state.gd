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
	"first_puzzle": {"name": "First Steps", "desc": "Complete your first puzzle", "icon": "STAR"},
	"number_ninja": {"name": "Number Ninja", "desc": "Solve 10 Math Grid puzzles", "icon": "BOLT"},
	"perfect_calc": {"name": "Perfect Calculation", "desc": "Finish a puzzle with no mistakes", "icon": "OK"},
	"daily_dedication": {"name": "Daily Dedication", "desc": "Complete a daily workout", "icon": "CAL"},
	"personal_best": {"name": "Personal Best", "desc": "Beat a personal accuracy record", "icon": "CUP"},
	"memory_master": {"name": "Memory Master", "desc": "Complete 10 Memory rounds", "icon": "BRAIN"},
	"logic_legend": {"name": "Logic Legend", "desc": "Complete 10 Logic puzzles", "icon": "GEAR"},
	"eagle_eye": {"name": "Eagle Eye", "desc": "Complete 10 Focus rounds", "icon": "EYE"},
	"master_detective": {"name": "Master Detective", "desc": "Solve 5 Detective Files cases", "icon": "CASE"},
	"spatial_architect": {"name": "Spatial Architect", "desc": "Complete 10 Spatial rounds", "icon": "GEM"},
	"fifty_workouts": {"name": "Marathon Mind", "desc": "Complete 50 workouts", "icon": "RUN"},
	"grandmaster_puzzle": {"name": "Grandmaster Puzzle", "desc": "Solve a Grandmaster Math Grid", "icon": "CROWN"},
	"explorer_100xp": {"name": "Getting Going", "desc": "Earn 100 XP", "icon": "STAR"},
	"thinker_300xp": {"name": "Thinker Rising", "desc": "Earn 300 XP", "icon": "STAR"},
	"strategist_700xp": {"name": "Strategist", "desc": "Earn 700 XP", "icon": "STAR"},
	"scholar_1500xp": {"name": "Scholar", "desc": "Earn 1,500 XP", "icon": "STAR"},
	"mastermind_3000xp": {"name": "Mastermind", "desc": "Earn 3,000 XP", "icon": "STAR"},
	"hundred_puzzles": {"name": "Century Solver", "desc": "Complete 100 puzzles", "icon": "100"},
	"five_hundred_puzzles": {"name": "Puzzle Veteran", "desc": "Complete 500 puzzles", "icon": "100"},
	"perfectionist_5": {"name": "Flawless Five", "desc": "Finish 5 puzzles with no mistakes", "icon": "OK"},
	"streak_3": {"name": "Three-Day Streak", "desc": "Play on 3 different days", "icon": "FIRE"},
	"streak_7": {"name": "Week of Thinking", "desc": "Play on 7 different days", "icon": "FIRE"},
	"streak_30": {"name": "Monthly Mind", "desc": "Play on 30 different days", "icon": "FIRE"},
	"ten_workouts": {"name": "Routine Builder", "desc": "Complete 10 workouts", "icon": "CAL"},
	"hundred_workouts": {"name": "Workout Legend", "desc": "Complete 100 workouts", "icon": "CAL"},
	"all_departments": {"name": "All-Rounder", "desc": "Complete a puzzle in every department", "icon": "GLOBE"},
	"dept_25_each": {"name": "Department Master", "desc": "Complete 25 puzzles in each department", "icon": "MEDAL"},
	"sharp_80": {"name": "Sharp Shooter", "desc": "Reach 80% accuracy in a department", "icon": "TARGET"},
	"sharp_90": {"name": "Eagle Accuracy", "desc": "Reach 90% accuracy in a department", "icon": "TARGET"},
	"no_hints_10": {"name": "Independent Mind", "desc": "Complete 10 puzzles without a hint", "icon": "COMPASS"},
	"speedy": {"name": "Quick Thinker", "desc": "Complete a puzzle in under 30 seconds", "icon": "CLOCK"},
	"zen_player": {"name": "Calm Mind", "desc": "Finish a puzzle in Zen mode", "icon": "LEAF"},
	"endless_5": {"name": "Endless Runner", "desc": "Clear 5 levels in Endless Challenge", "icon": "INF"},
	"endless_15": {"name": "Endless Champion", "desc": "Clear 15 levels in Endless Challenge", "icon": "INF"},
	"daily_puzzle_1": {"name": "Early Bird", "desc": "Solve a Daily Puzzle", "icon": "SUN"},
	"daily_puzzle_7": {"name": "Daily Habit", "desc": "Solve 7 Daily Puzzles", "icon": "SUN"},
	"mistake_fixer": {"name": "Mistakes into Lessons", "desc": "Correct a Mistake Notebook entry", "icon": "BOOK"},
	"mistake_10": {"name": "Learned from Errors", "desc": "Correct 10 Mistake Notebook entries", "icon": "BOOK"},
	"math_grid_50": {"name": "Grid Regular", "desc": "Solve 50 Math Grid puzzles", "icon": "GRID"},
	"copilot_creator": {"name": "Code Maker", "desc": "Create a challenge code", "icon": "KEY"},
	"friend_match": {"name": "Friendly Rival", "desc": "Solve a friend challenge code", "icon": "HANDS"},
	"hard_solver": {"name": "Hard Mode Hero", "desc": "Complete a puzzle at Hard difficulty or above", "icon": "FIRE"},
	"master_solver": {"name": "Master Solver", "desc": "Complete a puzzle at Master difficulty or above", "icon": "CROWN"},
	"bronze_all": {"name": "Bronze Everywhere", "desc": "Reach Bronze mastery in every department", "icon": "BRONZE"},
	"gold_one": {"name": "Going for Gold", "desc": "Reach Gold mastery in any department", "icon": "GOLD"},
	"silver_one": {"name": "Silver Lining", "desc": "Reach Silver mastery in any department", "icon": "SILVER"},
	"platinum_one": {"name": "Platinum Standard", "desc": "Reach Platinum mastery in any department", "icon": "PLATINUM"},
	"diamond_master": {"name": "Diamond Mind", "desc": "Reach Master mastery in any department", "icon": "DIAMOND"},
	"comeback_champion": {"name": "Comeback Champion", "desc": "Complete a puzzle after a puzzle with mistakes", "icon": "RISE"},
	"precision_thinker": {"name": "Precision Thinker", "desc": "Finish 5 puzzles in a row with 90% accuracy or more", "icon": "TARGET"},
}

const MASTERY_TIERS := ["None", "Bronze", "Silver", "Gold", "Platinum", "Diamond", "Master"]
const MASTERY_COMPLETED := [0, 5, 15, 30, 60, 100, 175]
const MASTERY_ACCURACY := [0.0, 0.50, 0.60, 0.70, 0.78, 0.84, 0.90]

var profile: Dictionary = {}
var settings: Dictionary = {}
var session_hook: Callable = Callable()
var _display_sent := {"text_scale": 1.0, "high_contrast": false, "language": "en"}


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
		"perfect_count": 0,
		"days_played": {},
		"no_hint_completed": 0,
		"mistakes_corrected": 0,
		"daily_puzzles_done": 0,
		"endless_best": 0,
		"challenges_created": 0,
		"challenges_solved": 0,
		"zen_completed": 0,
		"mistake_notebook": [],
		"math_grid_completed": 0,
		"prev_result_had_mistakes": 0,
		"precision_streak": 0,
	}


func _default_department() -> Dictionary:
	return {"played": 0, "completed": 0, "correct": 0, "attempts": 0, "hints": 0, "best_accuracy": 0.0, "level": 1}


func _save() -> bool:
	return SaveManager.save_data({"profile": profile, "settings": settings})


func save() -> void:
	_save()
	# Tell screens to rebuild only when a display setting changed.
	# Other saves (name, workout) must not rebuild the screen.
	var now := {"text_scale": float(settings.get("text_scale", 1.0)), "high_contrast": bool(settings.get("high_contrast", false)), "language": String(settings.get("language", "en"))}
	if not now == _display_sent:
		_display_sent = now
		settings_changed.emit()


func _sync_display_sent() -> void:
	_display_sent = {"text_scale": float(settings.get("text_scale", 1.0)), "high_contrast": bool(settings.get("high_contrast", false)), "language": String(settings.get("language", "en"))}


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
		_track_completion_milestones(result, dept_id, correct, attempts, hints, accuracy)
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
	if int(profile["workouts_completed"]) >= 10:
		_unlock("ten_workouts")
	if int(profile["workouts_completed"]) >= 50:
		_unlock("fifty_workouts")
	if int(profile["workouts_completed"]) >= 100:
		_unlock("hundred_workouts")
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
	_check_milestone_achievements()


func _track_completion_milestones(result: Dictionary, dept_id: String, correct: int, attempts: int, hints: int, accuracy: float) -> void:
	var today := Time.get_date_string_from_system()
	var days: Dictionary = profile.get("days_played", {})
	days[today] = true
	profile["days_played"] = days
	if String(result.get("game_id", "")) == "math_grid":
		profile["math_grid_completed"] = int(profile.get("math_grid_completed", 0)) + 1
		if int(profile["math_grid_completed"]) >= 50:
			_unlock("math_grid_50")
	if attempts > 0 and correct == attempts:
		profile["perfect_count"] = int(profile.get("perfect_count", 0)) + 1
		if int(profile["perfect_count"]) >= 5:
			_unlock("perfectionist_5")
	if hints == 0:
		profile["no_hint_completed"] = int(profile.get("no_hint_completed", 0)) + 1
		if int(profile["no_hint_completed"]) >= 10:
			_unlock("no_hints_10")
	if float(result.get("duration_sec", 999.0)) < 30.0 and attempts >= 3:
		_unlock("speedy")
	if bool(result.get("zen_mode", false)):
		profile["zen_completed"] = int(profile.get("zen_completed", 0)) + 1
		_unlock("zen_player")
	if bool(result.get("daily_puzzle", false)):
		profile["daily_puzzles_done"] = int(profile.get("daily_puzzles_done", 0)) + 1
		_unlock("daily_puzzle_1")
		if int(profile["daily_puzzles_done"]) >= 7:
			_unlock("daily_puzzle_7")
	if accuracy >= 0.90:
		profile["precision_streak"] = int(profile.get("precision_streak", 0)) + 1
		if int(profile["precision_streak"]) >= 5:
			_unlock("precision_thinker")
	else:
		profile["precision_streak"] = 0
	if int(profile.get("prev_result_had_mistakes", 0)) == 1 and attempts > 0 and correct < attempts:
		_unlock("comeback_champion")
	profile["prev_result_had_mistakes"] = 1 if attempts > 0 and correct < attempts else 0
	var diff := int(result.get("difficulty", 0))
	if diff >= 3:
		_unlock("hard_solver")
	if diff >= 5:
		_unlock("master_solver")
	if accuracy >= 0.90:
		_unlock("sharp_90")
	elif accuracy >= 0.80:
		_unlock("sharp_80")


func _check_milestone_achievements() -> void:
	var xp := get_xp()
	if xp >= 100:
		_unlock("explorer_100xp")
	if xp >= 300:
		_unlock("thinker_300xp")
	if xp >= 700:
		_unlock("strategist_700xp")
	if xp >= 1500:
		_unlock("scholar_1500xp")
	if xp >= 3000:
		_unlock("mastermind_3000xp")
	var puzzles := int(profile.get("puzzles_completed", 0))
	if puzzles >= 100:
		_unlock("hundred_puzzles")
	if puzzles >= 500:
		_unlock("five_hundred_puzzles")
	var days: Dictionary = profile.get("days_played", {})
	if days.size() >= 3:
		_unlock("streak_3")
	if days.size() >= 7:
		_unlock("streak_7")
	if days.size() >= 30:
		_unlock("streak_30")
	var all_played := true
	var all_25 := true
	for dept_id in ["arithmetic", "memory", "logic", "critical", "focus", "spatial"]:
		var c := int(get_department(dept_id).get("completed", 0))
		if c < 1:
			all_played = false
		if c < 25:
			all_25 = false
	if all_played:
		_unlock("all_departments")
	if all_25:
		_unlock("dept_25_each")
	var all_bronze := true
	var any_silver := false
	var any_gold := false
	var any_platinum := false
	var any_master := false
	for dept_id in ["arithmetic", "memory", "logic", "critical", "focus", "spatial"]:
		var tier_now := mastery_tier(dept_id)
		if tier_now < 1:
			all_bronze = false
		if tier_now >= 2:
			any_silver = true
		if tier_now >= 3:
			any_gold = true
		if tier_now >= 4:
			any_platinum = true
		if tier_now >= 6:
			any_master = true
	if all_bronze:
		_unlock("bronze_all")
	if any_silver:
		_unlock("silver_one")
	if any_gold:
		_unlock("gold_one")
	if any_platinum:
		_unlock("platinum_one")
	if any_master:
		_unlock("diamond_master")


func mastery_tier(dept_id: String) -> int:
	var dept := get_department(dept_id)
	var completed := int(dept.get("completed", 0))
	var acc := department_accuracy(dept_id)
	var tier := 0
	for i in range(1, MASTERY_TIERS.size()):
		if completed >= int(MASTERY_COMPLETED[i]) and acc >= float(MASTERY_ACCURACY[i]):
			tier = i
	return tier


func mastery_name(dept_id: String) -> String:
	return MASTERY_TIERS[mastery_tier(dept_id)]


func mastery_next(dept_id: String) -> Dictionary:
	# Next tier to reach, with its completed and accuracy targets. Empty at Master.
	var next_tier := mastery_tier(dept_id) + 1
	if next_tier >= MASTERY_TIERS.size():
		return {}
	return {
		"tier": next_tier,
		"name": MASTERY_TIERS[next_tier],
		"completed": int(MASTERY_COMPLETED[next_tier]),
		"accuracy": float(MASTERY_ACCURACY[next_tier]),
	}


func add_mistake(entry: Dictionary) -> void:
	var book: Array = profile.get("mistake_notebook", [])
	entry["added_date"] = Time.get_date_string_from_system()
	book.append(entry)
	while book.size() > 200:
		book.pop_front()
	profile["mistake_notebook"] = book
	_save()


func mistake_entries() -> Array:
	return profile.get("mistake_notebook", [])


func remove_mistake(index: int) -> void:
	var book: Array = profile.get("mistake_notebook", [])
	if index < 0 or index >= book.size():
		return
	book.remove_at(index)
	profile["mistake_notebook"] = book
	profile["mistakes_corrected"] = int(profile.get("mistakes_corrected", 0)) + 1
	_unlock("mistake_fixer")
	if int(profile["mistakes_corrected"]) >= 10:
		_unlock("mistake_10")
	_save()
	profile_changed.emit()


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
