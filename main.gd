extends Control
## Think Fit entry point: splash, then the app shell with bottom navigation.
## Screens are built in code (see DESIGN_SYSTEM.md) to keep the mobile layout
## responsive to any screen size without a pile of .tscn files.

var _content: Control
var _nav_buttons: Dictionary = {}
var _current_tab := "home"
var _splash_done := false
var _workout_active := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_splash()
	await get_tree().create_timer(1.4).timeout
	if not _splash_done:
		_finish_splash()


func _build_splash() -> void:
	var bg := ColorRect.new()
	bg.color = ThemeManager.BRAND_BLUE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := VBoxContainer.new()
	center.set_anchors_preset(Control.PRESET_CENTER)
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 10)
	add_child(center)
	var title := ThemeManager.make_label("think fit.", 56, Color.WHITE, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(title)
	var tag := ThemeManager.make_label("Train. Think. Improve.", 18, Color(1, 1, 1, 0.85))
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(tag)
	var studio := ThemeManager.make_label("error302 Studios", 13, Color(1, 1, 1, 0.6))
	studio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(studio)
	center.position = Vector2(-180, -90)
	center.custom_minimum_size = Vector2(360, 180)
	if not AppState.settings.get("reduced_motion", false):
		var tween := create_tween()
		tween.tween_property(center, "position:y", -110.0, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(center, "modulate:a", 1.0, 0.5)


func _finish_splash() -> void:
	_splash_done = true
	for child in get_children():
		child.queue_free()
	_build_shell()
	_show_tab("home")


func _build_shell() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	_content = Control.new()
	_content.custom_minimum_size = Vector2(0, 0)
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_content)

	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	nav.add_theme_constant_override("separation", 6)
	var nav_bg := PanelContainer.new()
	var nav_style := StyleBoxFlat.new()
	nav_style.bg_color = Color("#FFFFFF")
	nav_style.border_color = ThemeManager.LINE
	nav_style.set_border_width_all(1)
	nav_style.content_margin_left = 10
	nav_style.content_margin_right = 10
	nav_style.content_margin_top = 8
	nav_style.content_margin_bottom = 10
	nav_bg.add_theme_stylebox_override("panel", nav_style)
	nav_bg.add_child(nav)
	root.add_child(nav_bg)

	var tabs := [["home", "Home", "⌂"], ["train", "Train", "▶"], ["learn", "Learn", "☰"], ["progress", "Progress", "↗"], ["profile", "Profile", "●"]]
	for tab in tabs:
		var btn := Button.new()
		btn.text = "%s\n%s" % [tab[2], tab[1]]
		btn.add_theme_font_size_override("font_size", 12)
		btn.custom_minimum_size = Vector2(64, 56)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.focus_mode = Control.FOCUS_NONE
		var tid: String = tab[0]
		btn.pressed.connect(func() -> void: _show_tab(tid))
		nav.add_child(btn)
		_nav_buttons[tid] = btn
	_update_nav_highlight()


func _update_nav_highlight() -> void:
	for tid in _nav_buttons.keys():
		var btn: Button = _nav_buttons[tid]
		var active: bool = tid == _current_tab
		btn.add_theme_color_override("font_color", ThemeManager.BRAND_BLUE if active else ThemeManager.INK_SOFT)
		btn.add_theme_color_override("font_hover_color", ThemeManager.BRAND_BLUE if active else ThemeManager.INK_SOFT)
		btn.add_theme_color_override("font_pressed_color", ThemeManager.BRAND_BLUE)


func _show_tab(tab_id: String) -> void:
	_workout_active = false
	_current_tab = tab_id
	_update_nav_highlight()
	for child in _content.get_children():
		child.queue_free()
	var screen: Control
	match tab_id:
		"home":
			screen = HomeScreen.new()
		"train":
			screen = TrainScreen.new()
		"learn":
			screen = LearnScreen.new()
		"progress":
			screen = ProgressScreen.new()
		"profile":
			screen = ProfileScreen.new()
		_:
			screen = HomeScreen.new()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_content.add_child(screen)
	screen.show_screen()
	if screen.has_signal("open_game"):
		screen.open_game.connect(func(game_id: String, dept_id: String, difficulty: int) -> void:
			_open_game(game_id, dept_id, difficulty)
		)
	if screen.has_signal("open_department"):
		screen.open_department.connect(func(dept_id: String) -> void:
			_open_department(dept_id)
		)
	if screen.has_signal("start_workout"):
		screen.start_workout.connect(func() -> void:
			_start_workout()
		)


func _open_game(game_id: String, dept_id: String, difficulty: int) -> void:
	_launch_game(_make_game_screen(game_id) as GameScreenBase, dept_id, difficulty)


func _open_department(_dept_id: String) -> void:
	_show_tab("train")


func _start_workout() -> void:
	WorkoutManager.ensure_today()
	_show_workout_preview()


func _show_workout_preview() -> void:
	_workout_active = false
	for child in _content.get_children():
		child.queue_free()
	var screen := WorkoutPreviewScreen.new()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_content.add_child(screen)
	screen.show_screen()
	screen.begin_workout.connect(func() -> void: _begin_workout_run())
	if screen.has_signal("back_to_home"):
		screen.back_to_home.connect(func() -> void: _show_tab("home"))


func _begin_workout_run() -> void:
	_workout_active = true
	_run_workout_item()


func _run_workout_item() -> void:
	if WorkoutManager.mark_finished_if_all_resolved():
		_show_workout_summary()
		return
	var item := WorkoutManager.current_item()
	if item.is_empty():
		_show_workout_summary()
		return
	var game := _make_game_screen(String(item.get("game_id", ""))) as GameScreenBase
	# Set identity before start_game; start_game clears stale state and
	# records this as the queued exercise for skip/finish guards.
	game.workout_mode = true
	game.workout_game_id = String(item.get("game_id", ""))
	game.workout_label = "%d of %d · Daily workout" % [WorkoutManager.current_index() + 1, WorkoutManager.total_exercises()]
	game.workout_next_text = "See summary →" if WorkoutManager.current_index() + 1 >= WorkoutManager.total_exercises() else "Next exercise →"
	_launch_game(game, String(item.get("department", "arithmetic")), int(item.get("difficulty", 0)))


func _workout_on_session_finished(result: Dictionary) -> void:
	# A replay finish grants nothing: no XP, no stats, no queue move.
	# Only the queued exercise itself may grant rewards here, so check
	# the queue match before recording anything anywhere.
	if bool(result.get("workout_replay", false)):
		return
	if not WorkoutManager.accepts_result(result):
		return
	var xp_gain := AppState.record_result(result)
	WorkoutManager.record_item_result(result, xp_gain)


func _workout_skip_current(screen: GameScreenBase) -> void:
	# Guarded in GameScreenBase after a finish, but a second press (or a
	# skip racing a finish) must never consume the next exercise. The
	# queue only skips when the screen still matches the queued game.
	if WorkoutManager.skip_current_for(screen.workout_game_id):
		_run_workout_item()


func _show_workout_summary() -> void:
	_workout_active = false
	for child in _content.get_children():
		child.queue_free()
	var screen := WorkoutSummaryScreen.new()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_content.add_child(screen)
	screen.show_screen()
	if screen.has_signal("back_to_home"):
		screen.back_to_home.connect(func() -> void: _show_tab("home"))
	if screen.has_signal("practice_again"):
		screen.practice_again.connect(func() -> void: _begin_workout_run())
	if screen.has_signal("train_zone"):
		screen.train_zone.connect(func(dept_id: String) -> void:
			_workout_active = false
			_show_tab("train")
		)


func _exit_workout_to_home() -> void:
	_show_tab("home")


func _make_game_screen(game_id: String) -> Control:
	match game_id:
		"math_grid": return MathGridScreen.new()
		"target_number": return TargetNumberScreen.new()
		"number_patterns": return NumberPatternsScreen.new()
		"equation_lab": return EquationLabScreen.new()
		"memory_grid": return MemoryGridScreen.new()
		"sequence_master": return SequenceMasterScreen.new()
		"memory_palace": return MemoryPalaceScreen.new()
		"route_recall": return RouteRecallScreen.new()
		"block_escape": return BlockEscapeScreen.new()
		"tower_master": return TowerMasterScreen.new()
		"logic_grid": return LogicGridScreen.new()
		"resource_architect": return ResourceArchitectScreen.new()
		"detective_files": return DetectiveFilesScreen.new()
		"logic_lab": return LogicLabScreen.new()
		"evidence_inspector": return EvidenceInspectorScreen.new()
		"decision_room": return DecisionRoomScreen.new()
		"symbol_hunter": return SymbolHunterScreen.new()
		"spot_change": return SpotChangeScreen.new()
		"focus_switch": return FocusSwitchScreen.new()
		"signal_match": return SignalMatchScreen.new()
		"shape_rotation": return ShapeRotationScreen.new()
		"tangram_studio": return TangramStudioScreen.new()
		"cube_challenge": return CubeChallengeScreen.new()
		"path_designer": return PathDesignerScreen.new()
	return HomeScreen.new()


func open_game(game_id: String, dept_id: String, difficulty: int) -> void:
	_open_game(game_id, dept_id, difficulty)


func _launch_game(screen: GameScreenBase, dept_id: String, difficulty: int) -> void:
	for child in _content.get_children():
		child.queue_free()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_content.add_child(screen)
	screen.start_game(dept_id, difficulty)
	screen.back_pressed.connect(func() -> void: _show_tab("train"))
	screen.session_finished.connect(func(result: Dictionary) -> void:
		if bool(result.get("workout_replay", false)):
			# Replay: no workout XP, no stats, no queue move. The replay
			# result panel offers Back to workout instead.
			return
		if screen.workout_mode:
			_workout_on_session_finished(result)
		else:
			AppState.record_result(result)
	)
	if screen.workout_mode:
		screen.workout_next_pressed.connect(func() -> void: _run_workout_item())
		screen.workout_skip_pressed.connect(func() -> void: _workout_skip_current(screen))
		screen.workout_end_pressed.connect(func() -> void: _exit_workout_to_home())
		screen.workout_replay_started.connect(func() -> void:
			# Replay started on this screen. The queue does not move.
			# Next/Skip/End stay connected and work from the replay:
			# Next returns to the queued exercise, Skip skips the queued
			# exercise, End leaves the workout. Nothing to rewire here.
			pass
		)
