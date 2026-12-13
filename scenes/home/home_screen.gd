class_name HomeScreen
extends Control

signal open_game(game_id: String, dept_id: String, difficulty: int)
signal open_department(dept_id: String)
signal start_workout
signal open_modes
signal open_notebook

var _root: VBoxContainer


func show_screen() -> void:
	for child in get_children():
		child.queue_free()
	_root = VBoxContainer.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_theme_constant_override("separation", 0)
	add_child(_root)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	scroll.add_child(body)
	_add_margins(body)

	AppState.profile_changed.connect(_on_profile_changed)


func _on_profile_changed() -> void:
	# Rebuild cheaply; called after results are recorded.
	if is_instance_valid(_root):
		show_screen()


func _add_margins(parent: VBoxContainer) -> void:
	var top := HBoxContainer.new()
	top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(top)
	var brand := ThemeManager.make_label("think fit.", 24, ThemeManager.ink(), true)
	top.add_child(brand)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	var streak := ThemeManager.make_chip("🔥 %d" % int(AppState.profile.get("streak_days", 0)), Color("#F5A447"))
	top.add_child(streak)

	var workout := PanelContainer.new()
	workout.add_theme_stylebox_override("panel", ThemeManager.card_style(24, ThemeManager.BRAND_BLUE, ThemeManager.BRAND_BLUE))
	parent.add_child(workout)
	var workout_box := VBoxContainer.new()
	workout_box.add_theme_constant_override("separation", 8)
	workout.add_child(workout_box)
	var workout_state := WorkoutManager.ensure_today()
	var w_finished := bool(workout_state.get("finished", false))
	var w_results: Array = workout_state.get("results", [])
	var w_index := int(workout_state.get("index", 0))
	var w_total := (workout_state.get("queue", []) as Array).size()
	var w_label := "A short mixed session across your training zones."
	var w_button := "Start Workout"
	if w_finished:
		w_label = "Today's workout is complete ✓"
		w_button = "Start another workout"
	elif w_index > 0 or not w_results.is_empty():
		w_label = "Exercise %d of %d · %d XP so far" % [mini(w_index + 1, w_total), w_total, WorkoutManager.summary_stats()["xp_total"]]
		w_button = "Continue Workout"
	workout_box.add_child(ThemeManager.make_label("DAILY WORKOUT", 12, Color(1, 1, 1, 0.75), true))
	workout_box.add_child(ThemeManager.make_label("Train your mind", 26, Color.WHITE, true))
	workout_box.add_child(ThemeManager.make_label(w_label, 14, Color(1, 1, 1, 0.9)))
	var start_btn := ThemeManager.make_button(w_button, Color.WHITE, ThemeManager.BRAND_BLUE)
	start_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		start_workout.emit()
	)
	workout_box.add_child(start_btn)

	var active: Dictionary = AppState.profile.get("active_puzzle", {})
	if not active.is_empty():
		var resume := PanelContainer.new()
		resume.add_theme_stylebox_override("panel", ThemeManager.card_style())
		parent.add_child(resume)
		var resume_box := VBoxContainer.new()
		resume_box.add_theme_constant_override("separation", 6)
		resume.add_child(resume_box)
		resume_box.add_child(ThemeManager.make_label("Continue", 13, ThemeManager.ink_soft(), true))
		resume_box.add_child(ThemeManager.make_label("Math Grid · %s puzzle" % String(active.get("difficulty_name", "Beginner")), 17, ThemeManager.ink(), true))
		var resume_btn := ThemeManager.make_button("Resume puzzle", ThemeManager.dept_color("arithmetic"))
		resume_btn.pressed.connect(func() -> void:
			AudioManager.play_click()
			open_game.emit("math_grid", "arithmetic", int(active.get("difficulty", 0)))
		)
		resume_box.add_child(resume_btn)

	var modes_btn := ThemeManager.make_button("Modes: Daily · Endless · Zen", Color("#25B5A1"))
	modes_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		open_modes.emit()
	)
	parent.add_child(modes_btn)
	var notebook_n := AppState.mistake_entries().size()
	var notebook_btn := ThemeManager.make_button("Mistake Notebook (%d)" % notebook_n, Color("#9464E8"))
	notebook_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		open_notebook.emit()
	)
	parent.add_child(notebook_btn)

	parent.add_child(ThemeManager.make_label("Training zones", 20, ThemeManager.ink(), true))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(grid)
	for dept_id in ["arithmetic", "memory", "logic", "critical", "focus", "spatial"]:
		grid.add_child(_department_card(dept_id))

	var record := PanelContainer.new()
	record.add_theme_stylebox_override("panel", ThemeManager.card_style())
	parent.add_child(record)
	var record_box := VBoxContainer.new()
	record_box.add_theme_constant_override("separation", 4)
	record.add_child(record_box)
	record_box.add_child(ThemeManager.make_label("PERSONAL RECORD", 12, ThemeManager.ink_soft(), true))
	var best := float(AppState.profile.get("best_accuracy", 0.0))
	record_box.add_child(ThemeManager.make_label("%d%% best accuracy" % int(round(best * 100.0)), 18, ThemeManager.ink(), true))
	record_box.add_child(ThemeManager.make_label("Rank: %s · Level %d · %d XP" % [AppState.get_rank(), AppState.get_level(), AppState.get_xp()], 14, ThemeManager.ink_soft()))

	var bottom_spacer := Control.new()
	bottom_spacer.custom_minimum_size = Vector2(0, 18)
	parent.add_child(bottom_spacer)


func _department_card(dept_id: String) -> Button:
	var color := ThemeManager.dept_color(dept_id)
	var button := Button.new()
	button.custom_minimum_size = ThemeManager.scaled_size(Vector2(0, 118))
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	var style := StyleBoxFlat.new()
	style.bg_color = color.lightened(0.82)
	style.corner_radius_top_left = 20
	style.corner_radius_top_right = 20
	style.corner_radius_bottom_left = 20
	style.corner_radius_bottom_right = 20
	style.border_color = ThemeManager.line_color() if ThemeManager.high_contrast() else color.lightened(0.55)
	style.set_border_width_all(1)
	button.add_theme_stylebox_override("normal", style)
	var hover := style.duplicate() as StyleBoxFlat
	hover.bg_color = color.lightened(0.74)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	var acc := AppState.department_accuracy(dept_id)
	var level := AppState.adaptive_level(dept_id)
	button.text = "%s  %s\n%s" % [ThemeManager.DEPARTMENT_ICONS.get(dept_id, "●"), ThemeManager.DEPARTMENT_NAMES.get(dept_id, dept_id), "Level %d · %d%%" % [level, int(round(acc * 100.0))]]
	button.add_theme_font_size_override("font_size", ThemeManager.scaled(15))
	button.add_theme_color_override("font_color", ThemeManager.ink())
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.pressed.connect(func() -> void:
		AudioManager.play_click()
		open_department.emit(dept_id)
	)
	return button
