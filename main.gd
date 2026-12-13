extends Control
## Think Fit entry point: splash, then the app shell with bottom navigation.
## Screens are built in code (see DESIGN_SYSTEM.md) to keep the mobile layout
## responsive to any screen size without a pile of .tscn files.

var _content: Control
var _nav_buttons: Dictionary = {}
var _nav_bg: PanelContainer
var _current_tab := "home"
var _splash_done := false
var _screen_kind := ""
var _screen_game_id := ""
var _screen_dept := ""
var _screen_difficulty := 0
var _screen_seed := -1
var _screen_mode := ""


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
	center.custom_minimum_size = ThemeManager.scaled_size(Vector2(360, 180))
	if not AppState.settings.get("reduced_motion", false):
		var tween := create_tween()
		tween.tween_property(center, "position:y", -110.0, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(center, "modulate:a", 1.0, 0.5)


func _finish_splash() -> void:
	_splash_done = true
	for child in get_children():
		child.queue_free()
	_build_shell()
	AppState.settings_changed.connect(_on_display_settings_changed)
	_show_tab("home")


func _build_shell() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	_content = Control.new()
	_content.custom_minimum_size = ThemeManager.scaled_size(Vector2(0, 0))
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_content)

	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	nav.add_theme_constant_override("separation", 6)
	var nav_bg := PanelContainer.new()
	_nav_bg = nav_bg
	var nav_style := StyleBoxFlat.new()
	nav_style.bg_color = Color("#FFFFFF")
	nav_style.border_color = ThemeManager.line_color()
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
		btn.add_theme_font_size_override("font_size", ThemeManager.scaled(12))
		btn.custom_minimum_size = ThemeManager.scaled_size(Vector2(64, 56))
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
		var active_col := ThemeManager.text_color(ThemeManager.BRAND_BLUE)
		btn.add_theme_color_override("font_color", active_col if active else ThemeManager.ink_soft())
		btn.add_theme_color_override("font_hover_color", active_col if active else ThemeManager.ink_soft())
		btn.add_theme_color_override("font_pressed_color", active_col)


func _show_tab(tab_id: String) -> void:
	_current_tab = tab_id
	_screen_kind = "tab"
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
	if screen.has_signal("open_modes"):
		screen.open_modes.connect(func() -> void: _show_modes())
	if screen.has_signal("open_notebook"):
		screen.open_notebook.connect(func() -> void: _show_notebook())
	if screen.has_signal("open_challenge"):
		screen.open_challenge.connect(func() -> void: _show_challenge())
	if screen.has_signal("open_print"):
		screen.open_print.connect(func() -> void: _show_print_packs())


func _open_game(game_id: String, dept_id: String, difficulty: int) -> void:
	if _screen_seed >= 0:
		AppState.profile["forced_seed"] = _screen_seed
		AppState.save()
	_screen_kind = "game"
	_screen_game_id = game_id
	_screen_dept = dept_id
	_screen_difficulty = difficulty
	_launch_game(_make_game_screen(game_id) as GameScreenBase, dept_id, difficulty)


func _show_modes() -> void:
	_screen_kind = "modes"
	for child in _content.get_children():
		child.queue_free()
	var screen := ModesScreen.new()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_content.add_child(screen)
	screen.show_screen()
	screen.back_pressed.connect(func() -> void: _show_tab(_current_tab))
	screen.open_game.connect(func(game_id: String, dept_id: String, difficulty: int) -> void:
		_screen_seed = -1
		_open_game(game_id, dept_id, difficulty)
	)
	screen.open_notebook.connect(func() -> void: _show_notebook())
	screen.open_challenge.connect(func() -> void: _show_challenge())


func _show_notebook() -> void:
	_screen_kind = "notebook"
	for child in _content.get_children():
		child.queue_free()
	var screen := MistakeNotebookScreen.new()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_content.add_child(screen)
	screen.show_screen()
	screen.back_pressed.connect(func() -> void: _show_tab("train"))
	screen.retry_entry.connect(func(entry: Dictionary, index: int) -> void:
		var game_id := String(entry.get("game_id", "math_grid"))
		var dept_id := String(entry.get("department", "arithmetic"))
		var diff := int(entry.get("difficulty", 0))
		var seed := int(entry.get("seed", -1))
		AppState.profile["notebook_retry_index"] = index
		AppState.save()
		_screen_seed = seed
		_open_game(game_id, dept_id, diff)
	)


func _show_challenge() -> void:
	_screen_kind = "challenge"
	for child in _content.get_children():
		child.queue_free()
	var screen := ChallengeScreen.new()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_content.add_child(screen)
	screen.show_screen()
	screen.back_pressed.connect(func() -> void: _show_modes())
	screen.open_game.connect(func(game_id: String, dept_id: String, difficulty: int, seed_value: int) -> void:
		_screen_seed = seed_value
		_open_game(game_id, dept_id, difficulty)
	)


func _show_print_packs() -> void:
	_screen_kind = "print"
	for child in _content.get_children():
		child.queue_free()
	var screen := PrintPacksScreen.new()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_content.add_child(screen)
	screen.show_screen()
	screen.back_pressed.connect(func() -> void: _show_tab("profile"))


func _open_department(_dept_id: String) -> void:
	_show_tab("train")


func _start_workout() -> void:
	WorkoutManager.ensure_today()
	_show_workout_preview()


func _show_workout_preview() -> void:
	_screen_kind = "preview"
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
	_screen_kind = "game"
	_screen_game_id = String(item.get("game_id", ""))
	_screen_dept = String(item.get("department", "arithmetic"))
	_screen_difficulty = int(item.get("difficulty", 0))
	# Set identity before start_game; start_game keeps it, so the finish
	# routes as this queued exercise for the skip/finish guards.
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
	# A replay of the queued exercise keeps that game id, so Skip from a
	# replay skips the queued exercise itself.
	if WorkoutManager.skip_current_for(screen.workout_game_id):
		_run_workout_item()


func _show_workout_summary() -> void:
	_screen_kind = "summary"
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
		screen.train_zone.connect(func(_dept_id: String) -> void:
			_show_tab("train")
		)


func _exit_workout_to_home() -> void:
	_show_tab("home")


func _refresh_nav() -> void:
	if is_instance_valid(_nav_bg):
		var nav_style := StyleBoxFlat.new()
		nav_style.bg_color = Color("#FFFFFF")
		nav_style.border_color = ThemeManager.line_color()
		nav_style.set_border_width_all(2 if ThemeManager.high_contrast() else 1)
		nav_style.content_margin_left = 10
		nav_style.content_margin_right = 10
		nav_style.content_margin_top = 8
		nav_style.content_margin_bottom = 10
		_nav_bg.add_theme_stylebox_override("panel", nav_style)
	for tid in _nav_buttons.keys():
		var btn: Button = _nav_buttons[tid]
		btn.add_theme_font_size_override("font_size", ThemeManager.scaled(12))
		btn.custom_minimum_size = ThemeManager.scaled_size(Vector2(64, 56))
	_update_nav_highlight()


func _on_display_settings_changed() -> void:
	# Text size or high contrast changed in Profile. Rebuild the tab bar
	# and the current screen with the new values. Moving state happens
	# only through the normal navigation paths, e.g. a workout replay
	# rebuild starts a fresh replay of the same exercise.
	_refresh_nav()
	match _screen_kind:
		"tab":
			_show_tab(_current_tab)
		"preview":
			_show_workout_preview()
		"summary":
			_show_workout_summary()
		"modes":
			_show_modes()
		"notebook":
			_show_notebook()
		"challenge":
			_show_challenge()
		"print":
			_show_print_packs()
		"game":
			var screen := _content.get_child(0) as GameScreenBase
			if is_instance_valid(screen) and bool(screen.get("workout_replay")):
				# Keep replay-only routing across the rebuild. _run_workout_item
				# starts the queued exercise fresh; the replay below restores
				# its Next/Skip/End routing only if the old screen was a replay.
				var was_replay := bool(screen.get("workout_replay"))
				_run_workout_item()
				var fresh := _content.get_child(0) as GameScreenBase
				if was_replay and is_instance_valid(fresh):
					fresh.set("workout_replay", true)
			else:
				_open_game(_screen_game_id, _screen_dept, _screen_difficulty)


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
