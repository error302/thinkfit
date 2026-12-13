class_name WorkoutSummaryScreen
extends Control

signal back_to_home
signal practice_again
signal train_zone(dept_id: String)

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


func _add_margins(parent: VBoxContainer) -> void:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	parent.add_child(margin)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 16)
	margin.add_child(stack)

	stack.add_child(ThemeManager.make_label("Workout complete 🎉", 28, ThemeManager.INK, true))
	stack.add_child(ThemeManager.make_label("Well done. Here is your summary.", 15, ThemeManager.INK_SOFT))

	var stats := WorkoutManager.summary_stats()
	var workout := WorkoutManager.get_workout()
	var results: Array = workout.get("results", [])

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", ThemeManager.card_style(20, Color("#EEF6EE"), Color("#9AD1A5")))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	box.add_child(ThemeManager.make_label("Your results", 20, ThemeManager.INK, true))
	box.add_child(ThemeManager.make_label("Exercises done: %d of %d" % [int(stats["done"]), int(stats["total"])], 16, ThemeManager.INK))
	box.add_child(ThemeManager.make_label("Skipped: %d" % int(stats["skipped"]), 16, ThemeManager.INK))
	box.add_child(ThemeManager.make_label("Correct: %d of %d" % [int(stats["correct"]), int(stats["attempts"])], 16, ThemeManager.INK))
	box.add_child(ThemeManager.make_label("Accuracy: %d%%" % int(round(float(stats["accuracy"]) * 100.0)), 16, ThemeManager.INK))
	var secs := int(round(float(stats["duration_sec"])))
	box.add_child(ThemeManager.make_label("Time: %d:%02d" % [secs / 60, secs % 60], 16, ThemeManager.INK))
	box.add_child(ThemeManager.make_label("Hints used: %d" % int(stats["hints"]), 16, ThemeManager.INK))
	box.add_child(ThemeManager.make_label("Experience earned: +%d XP" % int(stats["xp_total"]), 16, ThemeManager.BRAND_BLUE, true))
	box.add_child(ThemeManager.make_label("Workouts completed: %d" % int(AppState.profile.get("workouts_completed", 0)), 16, ThemeManager.INK))
	stack.add_child(panel)

	if not results.is_empty():
		stack.add_child(ThemeManager.make_label("Exercises", 20, ThemeManager.INK, true))
		for i in range(results.size()):
			var entry: Dictionary = results[i]
			var dept_id := String(entry.get("department", "arithmetic"))
			var status_text := "Done ✓" if String(entry.get("status", "")) != "skipped" else "Skipped"
			var line := "%d. %s — %s" % [i + 1, String(entry.get("name", "Exercise")), status_text]
			if String(entry.get("status", "")) != "skipped":
				line += " · %d/%d correct · +%d XP" % [int(entry.get("correct", 0)), int(entry.get("attempts", 0)), int(entry.get("xp", 0))]
			stack.add_child(ThemeManager.make_label(line, 15, ThemeManager.INK))

	var weak := WorkoutManager.weakest_department()
	if weak != "":
		var weak_name := String(ThemeManager.DEPARTMENT_NAMES.get(weak, weak))
		stack.add_child(ThemeManager.make_label("Suggested next: practise %s" % weak_name, 16, ThemeManager.INK, true))
		var weak_btn := ThemeManager.make_button("Practise %s" % weak_name, ThemeManager.dept_color(weak))
		weak_btn.pressed.connect(func() -> void:
			AudioManager.play_click()
			train_zone.emit(weak)
		)
		stack.add_child(weak_btn)

	var again_btn := ThemeManager.make_button("Start another workout", Color.WHITE, ThemeManager.BRAND_BLUE)
	again_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		WorkoutManager.start_again()
		practice_again.emit()
	)
	stack.add_child(again_btn)

	var home_btn := ThemeManager.make_button("Back to Home", ThemeManager.BRAND_BLUE)
	home_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		back_to_home.emit()
	)
	stack.add_child(home_btn)
