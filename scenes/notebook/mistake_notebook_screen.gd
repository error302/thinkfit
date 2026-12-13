class_name MistakeNotebookScreen
extends Control
## Mistake Notebook (NEW). Lists failed questions saved by the games.
## One tap presents the same question again as a practice puzzle.

signal back_pressed
signal retry_entry(entry: Dictionary, index: int)


func show_screen() -> void:
	for child in get_children():
		child.queue_free()
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	scroll.add_child(body)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	body.add_child(margin)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 12)
	margin.add_child(stack)

	var back := ThemeManager.make_button("Back", Color("#E8EBF7"), ThemeManager.ink())
	back.custom_minimum_size = ThemeManager.scaled_size(Vector2(104, 48))
	back.pressed.connect(func() -> void:
		AudioManager.play_click()
		back_pressed.emit()
	)
	stack.add_child(back)
	stack.add_child(ThemeManager.make_label("Mistake Notebook", 26, ThemeManager.ink(), true))
	stack.add_child(ThemeManager.make_label("Questions you got wrong. Tap one to try it again.", 15, ThemeManager.ink_soft()))

	var entries: Array = AppState.mistake_entries()
	if entries.is_empty():
		stack.add_child(ThemeManager.make_label("No saved mistakes yet. When you miss a question in a game, it will appear here.", 16, ThemeManager.ink()))
	else:
		for i in range(entries.size()):
			var entry: Dictionary = entries[i]
			var idx := i
			stack.add_child(_entry_card(entry, idx))


func _entry_card(entry: Dictionary, index: int) -> Control:
	var dept_id := String(entry.get("department", "arithmetic"))
	var color := ThemeManager.dept_color(dept_id)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", ThemeManager.card_style(16))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var game_name := String(entry.get("game_name", String(entry.get("game_id", "Game"))))
	var when := String(entry.get("added_date", ""))
	box.add_child(ThemeManager.make_label("%s · %s" % [game_name, when], 16, ThemeManager.ink(), true))
	box.add_child(ThemeManager.make_label(String(entry.get("summary", "A question you missed.")), 15, ThemeManager.ink_soft()))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var retry := ThemeManager.make_button("Try again", color)
	retry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	retry.pressed.connect(func() -> void:
		AudioManager.play_click()
		retry_entry.emit(entry, index)
	)
	row.add_child(retry)
	var del := ThemeManager.make_button("Remove", Color("#E8EBF7"), ThemeManager.ink())
	del.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	del.pressed.connect(func() -> void:
		AppState.remove_mistake(index)
		AudioManager.play_click()
		show_screen()
	)
	row.add_child(del)
	box.add_child(row)
	return panel
