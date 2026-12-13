class_name GameScreenBase
extends Control

signal back_pressed
signal session_finished(result: Dictionary)

var department_id := "arithmetic"
var difficulty := 0
var _recorded := false
var _start_msec := 0


func start_game(dept_id: String, diff: int) -> void:
	department_id = dept_id
	difficulty = clampi(diff, 0, 6)
	_recorded = false
	_start_msec = Time.get_ticks_msec()
	for child in get_children():
		child.queue_free()
	build_ui()


func build_ui() -> void:
	pass


func elapsed_seconds() -> float:
	return float(Time.get_ticks_msec() - _start_msec) / 1000.0


func finish_session(correct: int, attempts: int, hints: int, completed: bool, game_id: String) -> Dictionary:
	if _recorded:
		return {}
	_recorded = true
	var result := {
		"department": department_id,
		"game_id": game_id,
		"correct": maxi(correct, 0),
		"attempts": maxi(attempts, correct),
		"hints": hints,
		"completed": completed,
		"duration_sec": elapsed_seconds(),
		"difficulty": difficulty,
	}
	session_finished.emit(result)
	return result


func make_header(title: String, subtitle: String) -> VBoxContainer:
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
	var back := ThemeManager.make_button("← Back", Color("#E8EBF7"), ThemeManager.INK)
	back.custom_minimum_size = Vector2(104, 48)
	back.pressed.connect(func() -> void:
		AudioManager.play_click()
		back_pressed.emit()
	)
	top.add_child(back)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_child(ThemeManager.make_label(title, 24, ThemeManager.INK, true))
	titles.add_child(ThemeManager.make_label(subtitle, 13, ThemeManager.INK_SOFT))
	top.add_child(titles)
	stack.add_child(top)
	return stack


func show_result_panel(stack: VBoxContainer, title: String, lines: Array, xp_text: String) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", ThemeManager.card_style(20, Color("#EEF6EE"), Color("#9AD1A5")))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	box.add_child(ThemeManager.make_label(title, 22, ThemeManager.INK, true))
	for line in lines:
		box.add_child(ThemeManager.make_label(String(line), 15, ThemeManager.INK))
	if xp_text != "":
		box.add_child(ThemeManager.make_label(xp_text, 15, ThemeManager.dept_color(department_id), true))
	# Buttons row: the caller adds its own next/back actions below.
	stack.add_child(panel)
	AudioManager.play_complete()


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
