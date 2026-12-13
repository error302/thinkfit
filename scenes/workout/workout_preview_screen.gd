class_name WorkoutPreviewScreen
extends WorkoutScreenBase

signal begin_workout


func build_content(stack: VBoxContainer) -> void:
	stack.add_child(ThemeManager.make_label("Today's workout", 28, ThemeManager.ink(), true))
	stack.add_child(ThemeManager.make_label("A short mixed session made for you. Works fully offline.", 15, ThemeManager.ink_soft()))
	stack.add_child(ThemeManager.make_label("Workout length", 17, ThemeManager.ink(), true))
	var len_row := HBoxContainer.new()
	len_row.add_theme_constant_override("separation", 6)
	var current_len := String(AppState.profile.get("workout_length", "standard"))
	for lk in ["quick", "standard", "extended", "untimed"]:
		var key: String = String(lk)
		var b := ThemeManager.make_button(lk.capitalize(), ThemeManager.BRAND_BLUE if current_len == key else Color("#E8EBF7"), Color.WHITE if current_len == key else ThemeManager.ink())
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			WorkoutManager.set_length(key, 4)
			AudioManager.play_click()
			show_screen()
		)
		len_row.add_child(b)
	stack.add_child(len_row)
	var custom_row := HBoxContainer.new()
	custom_row.add_theme_constant_override("separation", 6)
	var custom_btn := ThemeManager.make_button("Custom: %d exercises" % int(AppState.profile.get("workout_custom_count", 4)), ThemeManager.BRAND_BLUE if current_len == "custom" else Color("#E8EBF7"), Color.WHITE if current_len == "custom" else ThemeManager.ink())
	custom_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	custom_btn.pressed.connect(func() -> void:
		var n := clampi(int(AppState.profile.get("workout_custom_count", 4)) + 1, 1, 10)
		if n > 10:
			n = 1
		WorkoutManager.set_length("custom", n)
		AudioManager.play_click()
		show_screen()
	)
	custom_row.add_child(custom_btn)
	stack.add_child(custom_row)
	stack.add_child(ThemeManager.make_label("Tap Custom again to change the count (1–10). Takes effect on the next workout.", 13, ThemeManager.ink_soft()))

	var workout := WorkoutManager.ensure_today()
	var queue: Array = workout.get("queue", [])
	var results: Array = workout.get("results", [])
	var finished := bool(workout.get("finished", false))

	if queue.is_empty():
		stack.add_child(ThemeManager.make_label("No exercises could be prepared. Please try again.", 16, ThemeManager.ink()))
	else:
		for i in range(queue.size()):
			var item: Dictionary = queue[i]
			var dept_id := String(item.get("department", "arithmetic"))
			var done_line := ""
			if i < results.size():
				var result: Dictionary = results[i]
				if String(result.get("status", "")) == "skipped":
					done_line = "Skipped"
				elif bool(result.get("completed", false)):
					done_line = "Done ✓"
				else:
					done_line = "Finished"
			elif i == int(workout.get("index", 0)) and not finished:
				done_line = "Up next"
			stack.add_child(_exercise_card(item, i + 1, done_line))

	if finished:
		var stats := WorkoutManager.summary_stats()
		var done_panel := PanelContainer.new()
		done_panel.add_theme_stylebox_override("panel", ThemeManager.card_style(20, Color("#EEF6EE"), Color("#9AD1A5")))
		var done_box := VBoxContainer.new()
		done_box.add_theme_constant_override("separation", 6)
		done_panel.add_child(done_box)
		done_box.add_child(ThemeManager.make_label("Today's workout is complete ✓", 18, ThemeManager.ink(), true))
		done_box.add_child(ThemeManager.make_label("%d done · %d skipped · %d%% accuracy · %d XP" % [int(stats["done"]), int(stats["skipped"]), int(round(float(stats["accuracy"]) * 100.0)), int(stats["xp_total"])], 15, ThemeManager.ink()))
		stack.add_child(done_panel)

	var start_text := "Start workout"
	if finished:
		start_text = "Start another workout"
	elif int(workout.get("index", 0)) > 0:
		start_text = "Continue workout"
	var start_btn := ThemeManager.make_button(start_text, ThemeManager.BRAND_BLUE)
	start_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		if finished:
			WorkoutManager.start_again()
		begin_workout.emit()
	)
	stack.add_child(start_btn)

	var back_btn := ThemeManager.make_button("Back to Home", Color("#E8EBF7"), ThemeManager.ink())
	back_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		back_to_home.emit()
	)
	stack.add_child(back_btn)


func _exercise_card(item: Dictionary, number: int, done_line: String) -> Control:
	var dept_id := String(item.get("department", "arithmetic"))
	var color := ThemeManager.dept_color(dept_id)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", ThemeManager.card_style(18, Color.WHITE, color.lightened(0.35)))
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)
	box.add_child(ThemeManager.make_chip(String(item.get("icon", "●")), color))
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 2)
	texts.add_child(ThemeManager.make_label("%d. %s" % [number, String(item.get("name", "Exercise"))], 17, ThemeManager.ink(), true))
	var line := "%s · Difficulty %d" % [String(ThemeManager.DEPARTMENT_NAMES.get(dept_id, dept_id)), int(item.get("difficulty", 0)) + 1]
	if done_line != "":
		line += " · " + done_line
	texts.add_child(ThemeManager.make_label(line, 14, ThemeManager.ink_soft()))
	box.add_child(texts)
	return card
