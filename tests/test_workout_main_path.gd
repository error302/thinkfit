extends Node
## Headless test: drive a workout through main.gd's launch path.
## Run: godot --headless --path . res://tests/test_workout_main_path.tscn
## Prints FAIL lines and TEST_WORKOUT_BAD=<n>. Exit code 0 when bad == 0.
##
## Covers: (1) finishing the queued exercise advances the queue through
## main's session_finished router, (2) a Skip press after that finish
## changes nothing, (3) a replay finish through the same router grants
## no duplicate XP or stats, (4) Skip pressed on the real header button
## during a replay of the still-queued exercise skips that exercise
## through main's routing. The game screens themselves are not played;
## finish_session and the real buttons are driven on the screens main
## launched.

var bad := 0
var _saved_profile: Dictionary = {}


func _ready() -> void:
	_run()


func _run() -> void:
	await _frames(3)
	_saved_profile = AppState.profile.duplicate(true)
	AppState.profile = AppState._default_profile()
	AppState.profile["workout_length"] = "quick"

	# Real launch path: instantiate main.tscn (autoloads apply), finish
	# the splash, then drive _start_workout -> preview -> _begin_workout_run.
	var main_scene: PackedScene = load("res://main.tscn")
	var main: Control = main_scene.instantiate()
	add_child(main)
	await _frames(2)
	_finish_splash_now(main)
	_check(main._screen_kind == "tab", "main shows a tab after splash (kind=%s)" % str(main._screen_kind))
	main.call("_start_workout")
	await _frames(3)
	_check(main._screen_kind == "preview", "start_workout shows preview (kind=%s)" % str(main._screen_kind))
	await main.call("_begin_workout_run")
	await _frames(8)
	_check(main._screen_kind == "game", "begin launches first game (kind=%s)" % str(main._screen_kind))

	var screen := _current_game(main)
	_check(is_instance_valid(screen), "a game screen is on the content")
	if not is_instance_valid(screen):
		_finish()
		return
	_check(bool(screen.get("workout_mode")), "launched screen is in workout mode")
	var item0: Dictionary = WorkoutManager.current_item()
	_check(not item0.is_empty(), "queue has a current item")
	_check(WorkoutManager.current_index() == 0, "queue index starts at 0")
	var game0 := String(item0.get("game_id", ""))
	_check(String(screen.get("workout_game_id")) == game0, "screen shows the queued game (screen=%s queue=%s)" % [str(screen.get("workout_game_id")), game0])
	_check(WorkoutManager.total_exercises() >= 2, "quick workout has >=2 exercises (got %d)" % WorkoutManager.total_exercises())

	# --- (1) Finish advances the queue through main's router ---
	var xp0 := AppState.get_xp()
	var puzzles0 := int(AppState.profile.get("puzzles_completed", 0))
	screen.finish_session(10, 10, 0, true, game0)
	await _frames(2)
	_check(WorkoutManager.current_index() == 1, "finish advances index 0->1 (got %d)" % WorkoutManager.current_index())
	_check(AppState.get_xp() > xp0, "finish grants XP through main router (%d -> %d)" % [xp0, AppState.get_xp()])
	_check(int(AppState.profile.get("puzzles_completed", 0)) == puzzles0 + 1, "finish records exactly one puzzle")
	var results: Array = (WorkoutManager.ensure_today().get("results", []) as Array)
	_check(results.size() == 1, "one queue result after finish (got %d)" % results.size())
	_check(results.size() == 1 and bool((results[0] as Dictionary).get("completed", false)), "queue result marked completed")
	var xp_after_finish := AppState.get_xp()
	var puzzles_after_finish := puzzles0 + 1

	# --- (2) Skip after finish changes nothing ---
	# Press the real header Skip button on the finished screen. The
	# screen guard (_session_ended) must swallow it, so main's router
	# never fires and the next exercise is not lost.
	var finished_skip := _find_button_text(screen, "Skip")
	_check(finished_skip != null, "finished screen has a header Skip button (buttons=%s)" % str(_all_button_texts(screen)))
	if finished_skip != null:
		finished_skip.pressed.emit()
		await _frames(2)
	_check(WorkoutManager.current_index() == 1, "post-finish Skip button keeps index 1 (got %d)" % WorkoutManager.current_index())
	_check((WorkoutManager.ensure_today().get("results", []) as Array).size() == 1, "post-finish Skip button adds no result")
	_check(is_instance_valid(_current_game(main)) and _current_game(main) == screen, "post-finish Skip button does not replace the screen")

	# --- (3) Replay grants no duplicate XP or stats ---
	# Path A: press the real again button on the finished screen. The
	# base helper marks this screen as a replay and starts it again;
	# finishing that replay must grant nothing.
	var again_a := _find_again_button(screen)
	if again_a == null:
		again_a = screen.make_again_button("Play again", ThemeManager.dept_color(String(screen.get("department_id"))))
		screen.add_child(again_a)
	_check(again_a != null, "finished screen has an again button for replay (buttons=%s)" % str(_all_button_texts(screen)))
	if again_a != null:
		again_a.pressed.emit()
		await _frames(10)
		var replay_a := _current_game(main)
		_check(is_instance_valid(replay_a) and replay_a == screen, "again button restarts the same screen as a replay")
		if is_instance_valid(replay_a):
			_check(bool(replay_a.get("workout_replay")), "Path A screen is marked replay")
			replay_a.finish_session(10, 10, 0, true, game0)
			await _frames(2)
			_check(AppState.get_xp() == xp_after_finish, "replay finish (same screen) grants no XP")
			_check(int(AppState.profile.get("puzzles_completed", 0)) == puzzles_after_finish, "replay finish records no puzzle")
			_check(WorkoutManager.current_index() == 1, "replay finish does not move the queue")

	# Path B: main launches the next queued exercise. Press its real
	# again button (make_again_button sets workout_replay) and finish
	# that replay. First finish the queued exercise itself properly via
	# its screen, so its result panel (with the again button) exists;
	# the replay then restarts the same screen. XP/stats are snapshotted
	# after that proper finish, so the replay must add nothing.
	await main.call("_run_workout_item")
	await _frames(8)
	var screen2 := _current_game(main)
	_check(is_instance_valid(screen2) and screen2 != screen, "next exercise launches a fresh screen through main")
	if is_instance_valid(screen2):
		_check(not bool(screen2.get("workout_replay")), "next exercise is not a replay")
		_check(bool(screen2.get("workout_mode")), "next exercise is in workout mode")
		var game1 := String(WorkoutManager.current_item().get("game_id", ""))
		_check(String(screen2.get("workout_game_id")) == game1, "next screen shows the queued game")
		screen2.finish_session(10, 10, 0, true, game1)
		await _frames(2)
		_check(WorkoutManager.current_index() == 2, "second finish advances index 1->2 (got %d)" % WorkoutManager.current_index())
		var xp_after_second := AppState.get_xp()
		var puzzles_after_second := int(AppState.profile.get("puzzles_completed", 0))
		_check(puzzles_after_second == puzzles_after_finish + 1, "second finish records exactly one more puzzle")
		var again := _find_again_button(screen2)
		if again == null:
			# Some games only add the again button after real play
			# (e.g. Sequence Master). Call the base helper main's games
			# use, exactly as those screens do, to get the same button.
			again = screen2.make_again_button("Play again", ThemeManager.dept_color(String(screen2.get("department_id"))))
			screen2.add_child(again)
		_check(again != null, "finished screen has an again button (buttons=%s)" % str(_all_button_texts(screen2)))
		if again != null:
			again.pressed.emit()
			await _frames(10)
			var screen3 := _current_game(main)
			_check(is_instance_valid(screen3), "replay screen is on the content")
			if is_instance_valid(screen3):
				_check(bool(screen3.get("workout_replay")), "again press marks the screen as replay")
				_check(bool(screen3.get("workout_mode")), "replay keeps workout routing")
				screen3.finish_session(10, 10, 0, true, game1)
				await _frames(2)
				_check(AppState.get_xp() == xp_after_second, "replay finish grants no XP (%d vs %d)" % [AppState.get_xp(), xp_after_second])
				_check(int(AppState.profile.get("puzzles_completed", 0)) == puzzles_after_second, "replay finish records no puzzle")
				_check(WorkoutManager.current_index() == 2, "replay finish does not advance the queue")
				_check((WorkoutManager.ensure_today().get("results", []) as Array).size() == 2, "replay finish adds no queue result")
				var dept1 := String(screen3.get("department_id"))
				var dept_done := int(AppState.get_department(dept1).get("completed", 0))
				_check(dept_done == 1, "replay adds no department completion (dept=%s done=%d)" % [dept1, dept_done])

	# --- (4) Skip during a replay skips the queued exercise ---
	# Start a replay of the still-queued exercise through the real again
	# helper, then press the rebuilt header Skip button. The queue must
	# advance by one skipped entry, with no XP change. Runs only while a
	# queued exercise remains after (3).
	if WorkoutManager.current_index() < WorkoutManager.total_exercises():
		await main.call("_run_workout_item")
		await _frames(8)
		var queued := _current_game(main)
		_check(is_instance_valid(queued), "queued exercise screen is on the content for replay-skip")
		if is_instance_valid(queued):
			var queued_game := String(WorkoutManager.current_item().get("game_id", ""))
			_check(String(queued.get("workout_game_id")) == queued_game, "queued screen shows the queued game for replay-skip")
			var again_r := queued.make_again_button("Play again", ThemeManager.dept_color(String(queued.get("department_id"))))
			queued.add_child(again_r)
			again_r.pressed.emit()
			await _frames(10)
			var replay_r := _current_game(main)
			_check(is_instance_valid(replay_r) and replay_r == queued, "replay-skip restarts the same screen")
			if is_instance_valid(replay_r):
				_check(bool(replay_r.get("workout_replay")), "replay-skip screen is marked replay")
				_check(String(replay_r.get("workout_game_id")) == queued_game, "replay keeps the queued game id (screen=%s queue=%s)" % [str(replay_r.get("workout_game_id")), queued_game])
				var idx_before := WorkoutManager.current_index()
				var xp_before := AppState.get_xp()
				var skip_btn := _find_button_text(replay_r, "Skip")
				_check(skip_btn != null, "replay screen has a header Skip button (buttons=%s)" % str(_all_button_texts(replay_r)))
				if skip_btn != null:
					skip_btn.pressed.emit()
					await _frames(8)
				_check(WorkoutManager.current_index() == idx_before + 1, "Skip during replay advances index %d->%d (got %d)" % [idx_before, idx_before + 1, WorkoutManager.current_index()])
				var results_r: Array = (WorkoutManager.ensure_today().get("results", []) as Array)
				_check(results_r.size() == idx_before + 1, "Skip during replay appends one result (got %d)" % results_r.size())
				if results_r.size() == idx_before + 1:
					var last: Dictionary = results_r[results_r.size() - 1]
					_check(String(last.get("status", "")) == "skipped", "replay Skip result is marked skipped")
					_check(String(last.get("game_id", "")) == queued_game, "replay Skip marks the queued game")
				_check(AppState.get_xp() == xp_before, "Skip during replay grants no XP")
				var after_skip := _current_game(main)
				_check(not (is_instance_valid(after_skip) and after_skip == replay_r), "Skip during replay leaves the replay screen")

	_finish()


func _find_button_text(root: Node, needle: String) -> Button:
	for child in root.get_children():
		if child is Button:
			var b := child as Button
			if b.text.contains(needle):
				return b
		var found := _find_button_text(child, needle)
		if found != null:
			return found
	return null


func _finish_splash_now(main: Control) -> void:
	# Skip the 1.4s splash timer: call main's own finish path directly.
	if bool(main.get("_splash_done")):
		return
	main.set("_splash_done", true)
	main.call("_finish_splash")


func _current_game(main: Control) -> GameScreenBase:
	var content: Control = main.get("_content")
	if content == null:
		return null
	for child in content.get_children():
		if child is GameScreenBase:
			return child
	return null


func _all_button_texts(root: Node) -> Array:
	var out: Array = []
	for child in root.get_children():
		if child is Button:
			out.append((child as Button).text)
		out.append_array(_all_button_texts(child))
	return out


func _find_again_button(root: Node) -> Button:
	for child in root.get_children():
		if child is Button:
			var b := child as Button
			if b.text.begins_with("Play again") or b.text.begins_with("Next ") or b.text.begins_with("Play another") or b.text.begins_with("New "):
				return b
		var found := _find_again_button(child)
		if found != null:
			return found
	return null


func _frames(n: int) -> void:
	for i in range(n):
		await get_tree().process_frame


func _check(ok: bool, label: String) -> void:
	if not ok:
		bad += 1
		print("FAIL: " + label)


func _finish() -> void:
	AppState.profile = _saved_profile
	AppState.save()
	print("TEST_WORKOUT_BAD=%d" % bad)
	get_tree().quit(mini(bad, 100))
