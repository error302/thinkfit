extends Node
## Daily workout queue (spec section 12).
## Builds a short mixed session from the player's own stats, saves the queue
## and every result in the profile, and works fully offline.
## The queue lives in AppState.profile["daily_workout"] so it survives restarts.

signal workout_changed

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


func get_workout() -> Dictionary:
	return ensure_today()


func _generate(today: String) -> Dictionary:
	# Pick the four zones that need work most: least played first, then weakest
	# accuracy. Selection loop over six departments is trivial and clear.
	var remaining: Array = DEPARTMENTS.duplicate()
	var chosen: Array = []
	for pick in range(EXERCISES_PER_WORKOUT):
		var best := ""
		var best_score := -1000000.0
		for dept_id in remaining:
			var dept := AppState.get_department(dept_id)
			var played := int(dept.get("played", 0))
			var accuracy := AppState.department_accuracy(dept_id)
			var score := (1.0 - accuracy) * 40.0 + float(maxi(0, 12 - played)) * 3.0
			if played == 0:
				score += 50.0
			if score > best_score:
				best_score = score
				best = dept_id
		if best == "":
			break
		chosen.append(best)
		remaining.erase(best)

	var queue: Array = []
	var workouts_done := int(AppState.profile.get("workouts_completed", 0))
	for dept_id in chosen:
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
	return {
		"date": today,
		"status": "in_progress",
		"finished": false,
		"index": 0,
		"queue": queue,
		"results": [],
		"recorded": {},
		"xp_total": 0,
	}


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


func is_finished() -> bool:
	return bool(ensure_today().get("finished", false))


func all_resolved() -> bool:
	return current_index() >= total_exercises()


func is_started() -> bool:
	var workout := ensure_today()
	return int(workout.get("index", 0)) > 0 or not (workout.get("results", []) as Array).is_empty()


func _save_workout(workout: Dictionary) -> void:
	AppState.profile["daily_workout"] = workout
	AppState.save()
	workout_changed.emit()


func can_accept(result: Dictionary) -> bool:
	var workout := ensure_today()
	var queue: Array = workout.get("queue", [])
	var idx := int(workout.get("index", 0))
	if idx < 0 or idx >= queue.size():
		return false
	var recorded: Dictionary = workout.get("recorded", {})
	if recorded.has(str(idx)):
		return false
	return String(result.get("game_id", "")) == String(queue[idx].get("game_id", ""))


func record_item_result(result: Dictionary, xp_gain: int) -> bool:
	# AppState.record_result has already stored XP/stats. Here we only store the
	# workout entry, once per exercise, and move the queue forward. The game
	# id must match the queued exercise so replays after finishing cannot be
	# counted twice.
	var workout := ensure_today()
	var queue: Array = workout.get("queue", [])
	var idx := int(workout.get("index", 0))
	if idx < 0 or idx >= queue.size():
		return false
	var recorded: Dictionary = workout.get("recorded", {})
	if recorded.has(str(idx)):
		return false
	var item: Dictionary = queue[idx]
	if String(result.get("game_id", "")) != String(item.get("game_id", "")):
		return false
	recorded[str(idx)] = true
	workout["recorded"] = recorded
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
	workout["xp_total"] = int(workout.get("xp_total", 0)) + maxi(xp_gain, 0)
	workout["index"] = idx + 1
	_save_workout(workout)
	return true


func skip_current() -> Dictionary:
	var workout := ensure_today()
	var queue: Array = workout.get("queue", [])
	var idx := int(workout.get("index", 0))
	if idx < 0 or idx >= queue.size():
		return {}
	var recorded: Dictionary = workout.get("recorded", {})
	if not recorded.has(str(idx)):
		recorded[str(idx)] = true
		workout["recorded"] = recorded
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
	return current_item()


func mark_finished_if_all_resolved() -> bool:
	var workout := ensure_today()
	if bool(workout.get("finished", false)):
		return true
	if not all_resolved():
		return false
	workout["finished"] = true
	workout["status"] = "finished"
	AppState.profile["daily_workout"] = workout
	# Counts the workout once and unlocks the workout achievements.
	AppState.record_workout_completed()
	workout_changed.emit()
	return true


func start_again() -> Dictionary:
	# Fresh queue for the same day when the player chooses another workout.
	var workout := _generate(Time.get_date_string_from_system())
	AppState.profile["daily_workout"] = workout
	AppState.save()
	workout_changed.emit()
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
	for entry in results:
		if String(entry.get("status", "")) == "skipped":
			skipped += 1
		else:
			done += 1
		correct += int(entry.get("correct", 0))
		attempts += int(entry.get("attempts", 0))
		hints += int(entry.get("hints", 0))
		duration += float(entry.get("duration_sec", 0.0))
	var accuracy := 0.0
	if attempts > 0:
		accuracy = float(correct) / float(attempts)
	var departments_done: Dictionary = {}
	for entry in results:
		var dept := String(entry.get("department", ""))
		if dept != "" and String(entry.get("status", "")) != "skipped":
			departments_done[dept] = true
	return {
		"finished": bool(workout.get("finished", false)),
		"done": done,
		"skipped": skipped,
		"correct": correct,
		"attempts": attempts,
		"hints": hints,
		"accuracy": accuracy,
		"duration_sec": duration,
		"xp_total": int(workout.get("xp_total", 0)),
		"total": (workout.get("queue", []) as Array).size(),
		"departments_done": departments_done.keys(),
	}


func weakest_department() -> String:
	# Suggested next practice: weakest accuracy among zones played at least once.
	var best := ""
	var best_accuracy := 2.0
	for dept_id in DEPARTMENTS:
		var dept := AppState.get_department(dept_id)
		if int(dept.get("played", 0)) <= 0:
			continue
		var accuracy := AppState.department_accuracy(dept_id)
		if accuracy < best_accuracy:
			best_accuracy = accuracy
			best = dept_id
	return best
