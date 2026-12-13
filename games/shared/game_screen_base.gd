class_name GameScreenBase
extends Control

signal back_pressed
signal session_finished(result: Dictionary)
signal workout_next_pressed
signal workout_skip_pressed
signal workout_end_pressed

var department_id := "arithmetic"
var difficulty := 0
var workout_mode := false
var workout_replay := false
var workout_game_id := ""
var workout_label := ""
var workout_next_text := "Next exercise →"
var _recorded := false
var _session_ended := false
var _start_msec := 0
var extra_result: Dictionary = {}


func start_game(dept_id: String, diff: int) -> void:
	department_id = dept_id
	difficulty = clampi(diff, 0, 6)
	_recorded = false
	_session_ended = false
	# A fresh start is a new session, but workout identity is kept: callers
	# set it before start_game (main._run_workout_item) or restore it after
	# (make_again_button). Clearing it here would route a workout finish as
	# free training, so the queue never advances. Free training screens
	# simply never get the identity set.
	_start_msec = Time.get_ticks_msec()
	for child in get_children():
		child.queue_free()
	build_ui()


func build_ui() -> void:
	pass


func _restart_keep_workout() -> void:
	# In-game restart (new puzzle / reset board). Keeps the queued workout
	# identity so the eventual finish still routes as the queued exercise.
	var was_mode := workout_mode
	var was_game := workout_game_id
	var was_label := workout_label
	var was_next := workout_next_text
	var was_replay := workout_replay
	start_game(department_id, difficulty)
	workout_mode = was_mode
	workout_game_id = was_game
	workout_label = was_label
	workout_next_text = was_next
	workout_replay = was_replay


func elapsed_seconds() -> float:
	return float(Time.get_ticks_msec() - _start_msec) / 1000.0


func finish_session(correct: int, attempts: int, hints: int, completed: bool, game_id: String) -> Dictionary:
	if _recorded:
		return {}
	_recorded = true
	_session_ended = true
	var was_replay := workout_replay
	var result := {
		"department": department_id,
		"game_id": game_id,
		"correct": maxi(correct, 0),
		"attempts": maxi(attempts, correct),
		"hints": hints,
		"completed": completed,
		"duration_sec": elapsed_seconds(),
		"difficulty": difficulty,
		"workout_replay": was_replay,
	}
	for _k in extra_result.keys():
		result[_k] = extra_result[_k]
	session_finished.emit(result)
	return result


func make_again_button(text: String, color: Color) -> Button:
	var in_workout := workout_mode and not workout_replay
	var btn := ThemeManager.make_button(text if not in_workout else "Play again (not in workout)", color)
	btn.pressed.connect(func() -> void:
		# A replay is practice only. It must never grant workout XP or
		# advance the queue. workout_replay keeps the screen tied to the
		# workout so Next/Skip/End stay reachable after the replay.
		# start_game keeps identity for a queued start; restore the captured
		# values anyway so a replay keeps its exact routing.
		var was_workout := workout_mode
		var was_game := workout_game_id
		var was_label := workout_label
		var was_next := workout_next_text
		workout_replay = in_workout
		start_game(department_id, difficulty)
		workout_mode = was_workout
		workout_game_id = was_game
		workout_label = was_label
		workout_next_text = was_next
	)
	return btn


func make_header(title: String, subtitle: String) -> VBoxContainer:
	var in_workout := workout_mode or workout_replay
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	add_child(margin)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 10)
	margin.add_child(stack)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	var back := ThemeManager.make_button("← Leave" if in_workout else "← Back", Color("#E8EBF7"), ThemeManager.ink())
	back.custom_minimum_size = ThemeManager.scaled_size(Vector2(104, 48))
	back.pressed.connect(func() -> void:
		AudioManager.play_click()
		if in_workout:
			workout_end_pressed.emit()
		else:
			back_pressed.emit()
	)
	top.add_child(back)
	if in_workout:
		var skip_btn := ThemeManager.make_button("Skip →", Color("#E8EBF7"), ThemeManager.ink())
		skip_btn.custom_minimum_size = ThemeManager.scaled_size(Vector2(88, 48))
		skip_btn.pressed.connect(func() -> void:
			AudioManager.play_click()
			# After a finish the queue index has moved on; Skip must not
			# mark the next exercise as skipped. Next/End cover that state.
			if not _session_ended:
				workout_skip_pressed.emit()
		)
		top.add_child(skip_btn)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_child(ThemeManager.make_label(title, 24, ThemeManager.ink(), true))
	var subtitle_text := subtitle
	if in_workout and workout_label != "":
		subtitle_text = "%s · %s" % [subtitle, workout_label]
	titles.add_child(ThemeManager.make_label(subtitle_text, 13, ThemeManager.ink_soft()))
	top.add_child(titles)
	stack.add_child(top)
	return stack


func show_result_panel(stack: VBoxContainer, title: String, lines: Array, xp_text: String) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", ThemeManager.card_style(20, Color("#EEF6EE"), Color("#9AD1A5")))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	box.add_child(ThemeManager.make_label(title, 22, ThemeManager.ink(), true))
	for line in lines:
		box.add_child(ThemeManager.make_label(String(line), 15, ThemeManager.ink()))
	if xp_text != "":
		box.add_child(ThemeManager.make_label(xp_text, 15, ThemeManager.dept_color(department_id), true))
	stack.add_child(panel)
	AudioManager.play_complete()
	if workout_mode or workout_replay:
		# Queued and replay results share one panel. A replay only changes
		# the text: its result grants nothing and the queue does not move,
		# but Next/Skip/End stay reachable from the replay.
		var next_btn := ThemeManager.make_button("Back to workout →" if workout_replay else workout_next_text, ThemeManager.BRAND_BLUE)
		next_btn.pressed.connect(func() -> void:
			AudioManager.play_click()
			workout_next_pressed.emit()
		)
		stack.add_child(next_btn)
		var end_btn := ThemeManager.make_button("End workout", Color("#E8EBF7"), ThemeManager.ink())
		end_btn.pressed.connect(func() -> void:
			AudioManager.play_click()
			workout_end_pressed.emit()
		)
		stack.add_child(end_btn)


func scroll_stack(parent_stack: VBoxContainer) -> VBoxContainer:
	# Helper kept for screens that prefer scrolling content inside the header stack.
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent_stack.add_child(scroll)
	var inner := VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", 10)
	scroll.add_child(inner)
	return inner


func stars_for(mistakes: int, hints: int) -> String:
	if mistakes == 0 and hints == 0:
		return "★★★ Perfect!"
	if mistakes <= 1 and hints <= 1:
		return "★★☆ Great work"
	return "★☆☆ Completed — try for more stars"
