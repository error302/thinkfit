extends Node
## Daily workout queue (spec section 12). Works fully offline.
## The queue lives in AppState.profile["daily_workout"] so it survives restarts.
## Index in the queue == results.size() at all times; moving the index forward
## is the only guard needed against double records.

const DEPARTMENTS := ["arithmetic", "memory", "logic", "critical", "focus", "spatial"]
const EXERCISES_PER_WORKOUT := 4


func ensure_today() -> Dictionary:
	var today := Time.get_date_string_from_system()
	var workout: Dictionary = AppState.profile.get("daily_workout", {})
	if String(workout.get("date", "")) != today or not workout.has("queue"):
		workout = _generate(today)
		AppState.profile["daily_workout"] = workout
		AppState.save()
	return workout


func _generate(today: String) -> Dictionary:
	# Rank zones by need: weak accuracy and little practice score highest.
	var scored: Array = []
	for dept_id in DEPARTMENTS:
		var played := int(AppState.get_department(dept_id).get("played", 0))
		var score := (1.0 - AppState.department_accuracy(dept_id)) * 40.0 + float(maxi(0, 12 - played)) * 3.0
		if played == 0:
			score += 50.0
		scored.append({"dept": dept_id, "score": score})
	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["score"]) > float(b["score"]))

	var queue: Array = []
	var workouts_done := int(AppState.profile.get("workouts_completed", 0))
	for i in range(mini(EXERCISES_PER_WORKOUT, scored.size())):
		var dept_id := String(scored[i]["dept"])
		var games: Array = TrainScreen.GAMES.get(dept_id, [])
		if games.is_empty():
			continue
		var offset := absi((today + dept_id).hash() + workouts_done * 7919) % games.size()
		var game: Dictionary = games[offset]
		queue.append({
			"game_id": String(game.get("id", "")),
			"name": String(game.get("name", "Exercise")),
			"icon": String(game.get("icon", "●")),
			"department": dept_id,
			"difficulty": clampi(AppState.adaptive_level(dept_id) - 1, 0, 6),
		})
	return {"date": today, "finished": false, "index": 0, "queue": queue, "results": []}


func current_index() -> int:
	return int(ensure_today().get("index", 0))


func total_exercises() -> int:
	return (ensure_today().get("queue", []) as Array).size()


func current_item() -> Dictionary:
	var workout := ensure_today()
	var queue: Array = workout.get("queue", [])
	var idx := int(workout.get("index", 0))
	if idx < 0 or idx >= queue.size():
		return {}
	return queue[idx]


func _save_workout(workout: Dictionary) -> void:
	AppState.profile["daily_workout"] = workout
	AppState.save()
	AppState.profile_changed.emit()


func accepts_result(result: Dictionary) -> bool:
	# True only for the currently queued exercise. Callers must check this
	# before granting XP/stats, or a replay would duplicate rewards.
	var workout := ensure_today()
	var queue: Array = workout.get("queue", [])
	var idx := int(workout.get("index", 0))
	if idx < 0 or idx >= queue.size():
		return false
	return String(result.get("game_id", "")) == String((queue[idx] as Dictionary).get("game_id", "")) && String(result.get("game_id", "")) != ""


func record_item_result(result: Dictionary, xp_gain: int) -> bool:
	# AppState.record_result already stored XP/stats. The game id must match
	# the queued exercise, and the index moves forward, so each exercise
	# is recorded at most once.
	var workout := ensure_today()
	var queue: Array = workout.get("queue", [])
	var idx := int(workout.get("index", 0))
	if idx < 0 or idx >= queue.size():
		return false
	var item: Dictionary = queue[idx]
	if String(result.get("game_id", "")) != String(item.get("game_id", "")):
		return false
	var entry: Dictionary = item.duplicate()
	entry["status"] = "done"
	entry["correct"] = int(result.get("correct", 0))
	entry["attempts"] = int(result.get("attempts", 0))
	entry["hints"] = int(result.get("hints", 0))
	entry["completed"] = bool(result.get("completed", false))
	entry["duration_sec"] = float(result.get("duration_sec", 0.0))
	entry["xp"] = maxi(xp_gain, 0)
	var results: Array = workout.get("results", [])
	results.append(entry)
	workout["results"] = results
	workout["index"] = idx + 1
	_save_workout(workout)
	return true


func skip_current_for(game_id: String) -> bool:
	# Skip only the exercise this screen is showing. After a finish the
	# index has moved on, so a stale Skip press finds no match and the
	# next exercise is not lost.
	var workout := ensure_today()
	var queue: Array = workout.get("queue", [])
	var idx := int(workout.get("index", 0))
	if idx < 0 or idx >= queue.size():
		return false
	if game_id == "" or String((queue[idx] as Dictionary).get("game_id", "")) != game_id:
		return false
	var entry: Dictionary = (queue[idx] as Dictionary).duplicate()
	entry["status"] = "skipped"
	entry["correct"] = 0
	entry["attempts"] = 0
	entry["hints"] = 0
	entry["completed"] = false
	entry["duration_sec"] = 0.0
	entry["xp"] = 0
	var results: Array = workout.get("results", [])
	results.append(entry)
	workout["results"] = results
	workout["index"] = idx + 1
	_save_workout(workout)
	return true


func skip_current() -> void:
	var workout := ensure_today()
	var queue: Array = workout.get("queue", [])
	var idx := int(workout.get("index", 0))
	if idx < 0 or idx >= queue.size():
		return
	var entry: Dictionary = (queue[idx] as Dictionary).duplicate()
	entry["status"] = "skipped"
	entry["correct"] = 0
	entry["attempts"] = 0
	entry["hints"] = 0
	entry["completed"] = false
	entry["duration_sec"] = 0.0
	entry["xp"] = 0
	var results: Array = workout.get("results", [])
	results.append(entry)
	workout["results"] = results
	workout["index"] = idx + 1
	_save_workout(workout)


func mark_finished_if_all_resolved() -> bool:
	var workout := ensure_today()
	if bool(workout.get("finished", false)):
		return true
	if int(workout.get("index", 0)) < (workout.get("queue", []) as Array).size():
		return false
	workout["finished"] = true
	AppState.profile["daily_workout"] = workout
	# Counts the workout once and unlocks the workout achievements.
	AppState.record_workout_completed()
	return true


func start_again() -> Dictionary:
	var workout := _generate(Time.get_date_string_from_system())
	AppState.profile["daily_workout"] = workout
	AppState.save()
	AppState.profile_changed.emit()
	return workout


func summary_stats() -> Dictionary:
	var workout := ensure_today()
	var results: Array = workout.get("results", [])
	var done := 0
	var skipped := 0
	var correct := 0
	var attempts := 0
	var hints := 0
	var duration := 0.0
	var xp_total := 0
	for entry in results:
		if String(entry.get("status", "")) == "skipped":
			skipped += 1
		else:
			done += 1
		correct += int(entry.get("correct", 0))
		attempts += int(entry.get("attempts", 0))
		hints += int(entry.get("hints", 0))
		duration += float(entry.get("duration_sec", 0.0))
		xp_total += int(entry.get("xp", 0))
	var accuracy := float(correct) / float(attempts) if attempts > 0 else 0.0
	return {
		"finished": bool(workout.get("finished", false)),
		"done": done,
		"skipped": skipped,
		"correct": correct,
		"attempts": attempts,
		"hints": hints,
		"accuracy": accuracy,
		"duration_sec": duration,
		"xp_total": xp_total,
		"total": (workout.get("queue", []) as Array).size(),
	}


func weakest_department() -> String:
	# Suggested next practice: weakest accuracy among zones played at least once.
	var best := ""
	var best_accuracy := 2.0
	for dept_id in DEPARTMENTS:
		if int(AppState.get_department(dept_id).get("played", 0)) <= 0:
			continue
		var accuracy := AppState.department_accuracy(dept_id)
		if accuracy < best_accuracy:
			best_accuracy = accuracy
			best = dept_id
	return best
