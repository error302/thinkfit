class_name ProgressScreen
extends Control

signal open_game(game_id: String, dept_id: String, difficulty: int)
signal open_department(dept_id: String)
signal start_workout
signal open_modes


func show_screen() -> void:
	for child in get_children():
		child.queue_free()
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	scroll.add_child(body)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	body.add_child(margin)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 14)
	margin.add_child(stack)

	stack.add_child(ThemeManager.make_label("Progress", 28, ThemeManager.ink(), true))
	stack.add_child(ThemeManager.make_label("%s · Level %d · %d XP" % [AppState.get_rank(), AppState.get_level(), AppState.get_xp()], 15, ThemeManager.ink_soft()))

	var stats := PanelContainer.new()
	stats.add_theme_stylebox_override("panel", ThemeManager.card_style())
	var stats_box := VBoxContainer.new()
	stats_box.add_theme_constant_override("separation", 6)
	stats.add_child(stats_box)
	var puzzles := int(AppState.profile.get("puzzles_completed", 0))
	var best := float(AppState.profile.get("best_accuracy", 0.0))
	stats_box.add_child(ThemeManager.make_label("Puzzles completed: %d" % puzzles, 16, ThemeManager.ink()))
	stats_box.add_child(ThemeManager.make_label("Workouts completed: %d" % int(AppState.profile.get("workouts_completed", 0)), 16, ThemeManager.ink()))
	stats_box.add_child(ThemeManager.make_label("Best accuracy: %d%%" % int(round(best * 100.0)), 16, ThemeManager.ink()))
	stats_box.add_child(ThemeManager.make_label("Day streak: %d" % int(AppState.profile.get("streak_days", 0)), 16, ThemeManager.ink()))
	stack.add_child(stats)

	stack.add_child(ThemeManager.make_label("By department", 20, ThemeManager.ink(), true))
	for dept_id in ["arithmetic", "memory", "logic", "critical", "focus", "spatial"]:
		var dept := AppState.get_department(dept_id)
		var acc := AppState.department_accuracy(dept_id)
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", ThemeManager.card_style())
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 4)
		panel.add_child(box)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 8)
		head.add_child(ThemeManager.make_chip(ThemeManager.DEPARTMENT_ICONS.get(dept_id, "●"), ThemeManager.dept_color(dept_id)))
		head.add_child(ThemeManager.make_label(ThemeManager.DEPARTMENT_NAMES.get(dept_id, dept_id), 16, ThemeManager.ink(), true))
		box.add_child(head)
		box.add_child(ThemeManager.make_label("Completed %d · Accuracy %d%% · Level %d · Hints %d" % [int(dept.get("completed", 0)), int(round(acc * 100.0)), int(dept.get("level", 1)), int(dept.get("hints", 0))], 14, ThemeManager.ink_soft()))
		box.add_child(ThemeManager.make_label("Mastery: %s" % AppState.mastery_name(dept_id), 14, ThemeManager.ink()))
		var next_up := AppState.mastery_next(dept_id)
		if next_up.is_empty():
			box.add_child(ThemeManager.make_label("Next mastery tier: Master reached", 13, ThemeManager.ink_soft()))
		else:
			box.add_child(ThemeManager.make_label("Next: %s · %d done · %d%% accuracy" % [String(next_up.get("name", "")), int(next_up.get("completed", 0)), int(round(float(next_up.get("accuracy", 0.0)) * 100.0))], 13, ThemeManager.ink_soft()))
		var bar := ProgressBar.new()
		bar.min_value = 0.0
		bar.max_value = 1.0
		bar.value = acc
		bar.custom_minimum_size = Vector2(0, 14)
		bar.show_percentage = false
		box.add_child(bar)
		stack.add_child(panel)

	var share_btn := ThemeManager.make_button("Make my week card", ThemeManager.BRAND_BLUE)
	share_btn.pressed.connect(func() -> void:
		var img := ShareCard.render_week_card()
		var path := "user://thinkfit_week_card.png"
		var err := img.save_png(path)
		if err == OK:
			AudioManager.play_correct()
		else:
			AudioManager.play_wrong()
	)
	stack.add_child(share_btn)
	stack.add_child(ThemeManager.make_label("Achievements · %d/%d" % [AppState.unlocked_count(), AppState.ACHIEVEMENTS.size()], 20, ThemeManager.ink(), true))
	var owned: Dictionary = AppState.profile.get("achievements", {})
	for aid in AppState.ACHIEVEMENTS.keys():
		var info: Dictionary = AppState.ACHIEVEMENTS[aid]
		var done: bool = owned.has(aid)
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", ThemeManager.card_style(16, Color.WHITE if done else Color("#F0F1F8"), ThemeManager.line_color()))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		panel.add_child(row)
		var mark := ThemeManager.make_label("✓" if done else "○", 20, ThemeManager.dept_color("critical") if done else ThemeManager.ink_soft(), true)
		row.add_child(mark)
		var texts := VBoxContainer.new()
		texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(texts)
		texts.add_child(ThemeManager.make_label(String(info.get("name", aid)), 16, ThemeManager.ink() if done else ThemeManager.ink_soft(), true))
		texts.add_child(ThemeManager.make_label(String(info.get("desc", "")), 13, ThemeManager.ink_soft()))
		stack.add_child(panel)
