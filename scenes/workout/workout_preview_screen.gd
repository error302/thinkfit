class_name WorkoutPreviewScreen
extends Control

signal begin_workout
signal changed_short
signal back_to_home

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

	stack.add_child(ThemeManager.make_label("Today's workout", 28, ThemeManager.INK, true))
	stack.add_child(ThemeManager.make_label("A short mixed session made for you. Works fully offline.", 15, ThemeManager.INK_SOFT))

	var workout := WorkoutManager.get_workout()
	var queue: Array = workout.get("queue", [])
	var results: Array = workout.get("results", [])
	var finished := bool(workout.get("finished", false))
	var started := WorkoutManager.is_started()

	if queue.is_empty():
		stack.add_child(ThemeManager.make_label("No exercises could be prepared. Please try again.", 16, ThemeManager.INK))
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

	var stats := WorkoutManager.summary_stats()
	if finished:
		var done_panel := PanelContainer.new()
		done_panel.add_theme_stylebox_override("panel", ThemeManager.card_style(20, Color("#EEF6EE"), Color("#9AD1A5")))
		var done_box := VBoxContainer.new()
		done_box.add_theme_constant_override("separation", 6)
		done_panel.add_child(done_box)
		done_box.add_child(ThemeManager.make_label("Today's workout is complete ✓", 18, ThemeManager.INK, true))
		done_box.add_child(ThemeManager.make_label("%d done · %d skipped · %d%% accuracy · %d XP" % [int(stats["done"]), int(stats["skipped"]), int(round(float(stats["accuracy"]) * 100.0)), int(stats["xp_total"])], 15, ThemeManager.INK))
		stack.add_child(done_panel)

	var start_text := "Start workout"
	if finished:
		start_text = "Start another workout"
	elif started:
		start_text = "Continue workout"
	var start_btn := ThemeManager.make_button(start_text, ThemeManager.BRAND_BLUE)
	start_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		if finished:
			WorkoutManager.start_again()
		begin_workout.emit()
	)
	stack.add_child(start_btn)

	var back_btn := ThemeManager.make_button("Back to Home", Color("#E8EBF7"), ThemeManager.INK)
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

	var chip := ThemeManager.make_chip(String(item.get("icon", "●")), color)
	box.add_child(chip)

	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 2)
	texts.add_child(ThemeManager.make_label("%d. %s" % [number, String(item.get("name", "Exercise"))], 17, ThemeManager.INK, true))
	var dept_name := String(ThemeManager.DEPARTMENT_NAMES.get(dept_id, dept_id))
	var line := "%s · Difficulty %d" % [dept_name, int(item.get("difficulty", 0)) + 1]
	if done_line != "":
		line += " · " + done_line
	texts.add_child(ThemeManager.make_label(line, 14, ThemeManager.INK_SOFT))
	box.add_child(texts)
	return card
