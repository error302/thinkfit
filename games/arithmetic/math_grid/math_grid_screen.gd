class_name MathGridScreen
extends GameScreenBase

var _puzzle: Dictionary = {}
var _board_buttons: Dictionary = {}
var _placed: Dictionary = {}  # cell_key -> display string
var _selected_tile := -1
var _selected_cell := ""
var _tiles: Array = []  # [{value: Array, used: bool, button: Button}]
var _undo_stack: Array = []
var _redo_stack: Array = []
var _mistakes := 0
var _hints_used := 0
var _attempts := 0
var _seconds := 0
var _timer: Timer
var _stack: VBoxContainer
var _status: Label
var _tile_box: HBoxContainer
var _hint_label: Label
var _how_label: Label
var _zen_mode := false
var _daily_mode := false
var _endless_mode := false
var _notebook_index := -1
var _is_challenge := false
var _finished := false


func build_ui() -> void:
	_stack = make_header("Math Grid", "%s · %s" % [MathGridGenerator.DIFFICULTY_NAMES[difficulty], "Fill every row and column so each equation is true"])
	_finished = false
	_mistakes = 0
	_hints_used = 0
	_attempts = 0
	_seconds = 0
	_placed.clear()
	_undo_stack.clear()
	_redo_stack.clear()
	_selected_tile = -1
	_selected_cell = ""

	var forced_seed := int(AppState.profile.get("forced_seed", -1))
	var seed_value := forced_seed if forced_seed >= 0 else int(Time.get_ticks_msec() % 100000000)
	if forced_seed >= 0:
		AppState.profile.erase("forced_seed")
		AppState.save()
	_zen_mode = bool(AppState.profile.get("zen_next", false))
	_daily_mode = bool(AppState.profile.get("daily_puzzle_next", false))
	_endless_mode = bool(AppState.profile.get("endless_next", false))
	_is_challenge = bool(AppState.profile.get("challenge_next", false))
	_notebook_index = int(AppState.profile.get("notebook_retry_index", -1))
	AppState.profile.erase("zen_next")
	AppState.profile.erase("daily_puzzle_next")
	AppState.profile.erase("endless_next")
	AppState.profile.erase("challenge_next")
	AppState.profile.erase("notebook_retry_index")
	extra_result = {"zen_mode": _zen_mode, "daily_puzzle": _daily_mode, "endless_mode": _endless_mode}
	_puzzle = MathGridGenerator.generate(difficulty, seed_value)
	if _puzzle.is_empty():
		# Bounded fallback: try other seeds before giving up.
		for i in range(8):
			_puzzle = MathGridGenerator.generate(difficulty, seed_value + 104729 * (i + 1))
			if not _puzzle.is_empty():
				break
	if _puzzle.is_empty():
		_status = ThemeManager.make_label("Could not build a puzzle just now. Tap Try again.", 16, ThemeManager.ink())
		_stack.add_child(_status)
		var retry := ThemeManager.make_button("Try again", ThemeManager.dept_color("arithmetic"))
		retry.pressed.connect(func() -> void: start_game(department_id, difficulty))
		_stack.add_child(retry)
		return

	# Restore a saved in-progress puzzle at the same difficulty/seed if present.
	var saved: Dictionary = AppState.profile.get("active_puzzle", {})
	if not saved.is_empty() and int(saved.get("seed", -1)) == int(_puzzle.get("seed", -2)):
		_apply_saved(saved)

	var timer_row := HBoxContainer.new()
	timer_row.add_theme_constant_override("separation", 10)
	_status = ThemeManager.make_label(("Zen mode — no timer. Tap a tile, then a cell." if _zen_mode else "⏱ 0:00 · Tap a tile, then a cell — or drag tiles onto cells."), 14, ThemeManager.ink_soft())
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	timer_row.add_child(_status)
	_stack.add_child(timer_row)

	var board := _build_board()
	_stack.add_child(board)

	_hint_label = ThemeManager.make_label("", 14, ThemeManager.ink())
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stack.add_child(_hint_label)

	_tile_box = HBoxContainer.new()
	_tile_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_tile_box.add_theme_constant_override("separation", 10)
	_stack.add_child(_tile_box)
	_rebuild_tiles()

	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 8)
	var undo_btn := ThemeManager.make_button("↩ Undo", Color("#E8EBF7"), ThemeManager.ink())
	undo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	undo_btn.pressed.connect(_on_undo)
	controls.add_child(undo_btn)
	var redo_btn := ThemeManager.make_button("↪ Redo", Color("#E8EBF7"), ThemeManager.ink())
	redo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	redo_btn.pressed.connect(_on_redo)
	controls.add_child(redo_btn)
	var hint_btn := ThemeManager.make_button("Hint", ThemeManager.dept_color("arithmetic"))
	hint_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_btn.pressed.connect(_on_hint)
	controls.add_child(hint_btn)
	var check_btn := ThemeManager.make_button("Check", Color("#25B5A1"))
	check_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	check_btn.pressed.connect(_on_check)
	controls.add_child(check_btn)
	_stack.add_child(controls)

	var how_btn := ThemeManager.make_button("Show me how", ThemeManager.BRAND_BLUE)
	how_btn.pressed.connect(_on_show_me_how)
	_stack.add_child(how_btn)
	_how_label = ThemeManager.make_label("", 14, ThemeManager.ink())
	_how_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stack.add_child(_how_label)
	var new_btn := ThemeManager.make_button("New puzzle", Color.WHITE, ThemeManager.ink())
	new_btn.pressed.connect(func() -> void:
		AppState.profile["active_puzzle"] = {}
		AppState.save()
		start_game(department_id, difficulty)
	)
	_stack.add_child(new_btn)

	_timer = Timer.new()
	_timer.wait_time = 1.0
	_timer.autostart = true
	_timer.timeout.connect(func() -> void:
		if _zen_mode:
			return
		_seconds += 1
		if is_instance_valid(_status) and not _finished:
			_status.text = "⏱ %d:%02d · Mistakes: %d · Hints: %d" % [_seconds / 60, _seconds % 60, _mistakes, _hints_used]
	)
	add_child(_timer)
	_refresh_board()


func _apply_saved(saved: Dictionary) -> void:
	var placed: Dictionary = saved.get("placed", {})
	for key in placed.keys():
		_placed[key] = placed[key]


func _build_board() -> Control:
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	
	var row_ops: Array = _puzzle.get("row_ops", [])
	var col_ops: Array = _puzzle.get("col_ops", ["+", "+", "+"])
	var given: Dictionary = _puzzle.get("given", {})
	_board_buttons.clear()

	for r in range(3):
		for c in range(3):
			var idx := r * 3 + c
			var key := "c%d" % idx
			var cell := _make_cell_button(key, given)
			grid.add_child(cell)
			if c < 2:
				grid.add_child(_make_operator_label(row_ops[r]))
		if r < 2:
			for c in range(3):
				grid.add_child(_make_operator_label(col_ops[c]))
				if c < 2:
					grid.add_child(_make_symbol_label("·"))
	# Equals row under each row equation is implied by the layout; add "=" signs row-wise.
	return grid


func _make_operator_label(op: String) -> Label:
	var label := ThemeManager.make_label(String(op), 28, ThemeManager.BRAND_BLUE, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.custom_minimum_size = ThemeManager.scaled_size(Vector2(36, 64))
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


func _make_symbol_label(text: String) -> Label:
	var label := ThemeManager.make_label(text, 20, ThemeManager.ink_soft())
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.custom_minimum_size = ThemeManager.scaled_size(Vector2(36, 40))
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


func _make_cell_button(key: String, given: Dictionary) -> Button:
	var is_given: bool = given.has(key)
	var button := Button.new()
	button.custom_minimum_size = ThemeManager.scaled_size(Vector2(78, 64))
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", ThemeManager.scaled(26))
	if is_given:
		button.text = MathExpression.to_display(given[key])
		button.add_theme_color_override("font_color", ThemeManager.ink())
		button.add_theme_stylebox_override("normal", _cell_style(Color("#EDF0FA"), ThemeManager.line_color()))
		button.add_theme_stylebox_override("hover", _cell_style(Color("#EDF0FA"), ThemeManager.line_color()))
		button.add_theme_stylebox_override("pressed", _cell_style(Color("#EDF0FA"), ThemeManager.line_color()))
	else:
		button.add_theme_color_override("font_color", ThemeManager.text_color(ThemeManager.BRAND_BLUE))
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.pressed.connect(func() -> void: _on_cell_pressed(key))
	# Drag source: long behaviour handled by tile-first; cells accept drop via gui_input.
	button.gui_input.connect(func(event: InputEvent) -> void: _on_cell_input(event, key))
	_board_buttons[key] = button
	return button


func _cell_style(bg: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.corner_radius_top_left = 14
	style.corner_radius_top_right = 14
	style.corner_radius_bottom_left = 14
	style.corner_radius_bottom_right = 14
	style.border_color = border
	style.set_border_width_all(2)
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style


func _rebuild_tiles() -> void:
	for child in _tile_box.get_children():
		child.queue_free()
	_tiles.clear()
	var tile_values: Array = _puzzle.get("tile_values", [])
	# Tile usage is derived from placed values: a tile is used when a matching
	# value is placed. Keep an explicit used flag synced in _sync_tiles.
	for i in range(tile_values.size()):
		var button := Button.new()
		button.text = MathExpression.to_display(tile_values[i])
		button.custom_minimum_size = ThemeManager.scaled_size(Vector2(62, 58))
		button.add_theme_font_size_override("font_size", ThemeManager.scaled(22))
		button.focus_mode = Control.FOCUS_NONE
		button.set_drag_forwarding(_drag_start.bind(i), _drag_can_drop.bind(i), _drag_drop.bind(i))
		var idx := i
		button.pressed.connect(func() -> void: _on_tile_pressed(idx))
		_tile_box.add_child(button)
		_tiles.append({"value": tile_values[i], "button": button, "used": false})
	_sync_tiles()


func _sync_tiles() -> void:
	# Mark tiles used by matching placed values so duplicates stay consistent.
	var placed_values: Array = []
	for key in _placed.keys():
		placed_values.append(_placed[key])
	for tile in _tiles:
		var value: Array = tile["value"]
		var matched := false
		for pv in placed_values:
			var pa: Array = pv
			if MathExpression.rat_eq(value, pa):
				matched = true
				placed_values.erase(pv)
				break
		tile["used"] = matched
		var button: Button = tile["button"]
		if matched:
			button.disabled = true
			button.add_theme_stylebox_override("normal", _cell_style(Color("#DDE3F5"), Color("#B9C2E8")))
			button.add_theme_color_override("font_color", ThemeManager.ink_soft())
		else:
			button.disabled = false
			var is_sel: bool = _tiles.find(tile) == _selected_tile
			button.add_theme_stylebox_override("normal", _cell_style(Color.WHITE if not is_sel else ThemeManager.BRAND_BLUE, ThemeManager.BRAND_BLUE if is_sel else ThemeManager.line_color()))
			button.add_theme_color_override("font_color", Color.WHITE if is_sel else ThemeManager.text_color(ThemeManager.BRAND_BLUE))


func _refresh_board() -> void:
	var given: Dictionary = _puzzle.get("given", {})
	for key in _board_buttons.keys():
		var button: Button = _board_buttons[key]
		if given.has(key):
			continue
		if _placed.has(key):
			button.text = MathExpression.to_display(_placed[key])
			button.add_theme_stylebox_override("normal", _cell_style(Color("#FFF7E8"), ThemeManager.dept_color("logic")))
		else:
			button.text = "?"
			var border := ThemeManager.BRAND_BLUE if key == _selected_cell else ThemeManager.line_color()
			button.add_theme_stylebox_override("normal", _cell_style(Color.WHITE, border))
	_sync_tiles()
	_save_active()


func _save_active() -> void:
	if _finished:
		return
	AppState.profile["active_puzzle"] = {
		"seed": int(_puzzle.get("seed", 0)),
		"difficulty": difficulty,
		"difficulty_name": String(_puzzle.get("difficulty_name", "")),
		"placed": _placed.duplicate(true),
	}
	AppState.save()


func _on_tile_pressed(index: int) -> void:
	if _finished or index < 0 or index >= _tiles.size():
		return
	if bool(_tiles[index].get("used", false)):
		return
	_selected_tile = index
	AudioManager.play_click()
	_sync_tiles()
	if _selected_cell != "":
		_place_selected_on_cell(_selected_cell)


func _on_cell_pressed(key: String) -> void:
	if _finished:
		return
	var given: Dictionary = _puzzle.get("given", {})
	if given.has(key):
		return
	_selected_cell = key
	if _selected_tile >= 0:
		_place_selected_on_cell(key)
	else:
		AudioManager.play_click()
		_refresh_board()


func _on_cell_input(event: InputEvent, key: String) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_remove_from_cell(key)


func _place_selected_on_cell(key: String) -> void:
	if _selected_tile < 0:
		return
	var value: Array = _tiles[_selected_tile]["value"]
	var before: Dictionary = _placed.duplicate(true)
	var replaced: bool = _placed.has(key)
	_placed[key] = value
	_undo_stack.append(before)
	_redo_stack.clear()
	_selected_tile = -1
	_attempts += 1
	AudioManager.play_place()
	_refresh_board()
	_check_completion()


func _remove_from_cell(key: String) -> void:
	if _finished or not _placed.has(key):
		return
	_undo_stack.append(_placed.duplicate(true))
	_redo_stack.clear()
	_placed.erase(key)
	_selected_cell = ""
	AudioManager.play_remove()
	_refresh_board()


func _drag_start(_at_position: Vector2, index: int) -> Variant:
	if _finished or bool(_tiles[index].get("used", false)):
		return null
	_selected_tile = index
	_sync_tiles()
	return index


func _drag_can_drop(_at_position: Vector2, _data: Variant) -> bool:
	return _selected_tile >= 0


func _drag_drop(_at_position: Vector2, _data: Variant, key: String) -> void:
	_place_selected_on_cell(key)


func _on_undo() -> void:
	if _undo_stack.is_empty():
		return
	_redo_stack.append(_placed.duplicate(true))
	_placed = _undo_stack.pop_back()
	_selected_tile = -1
	AudioManager.play_remove()
	_refresh_board()


func _on_redo() -> void:
	if _redo_stack.is_empty():
		return
	_undo_stack.append(_placed.duplicate(true))
	_placed = _redo_stack.pop_back()
	_selected_tile = -1
	AudioManager.play_place()
	_refresh_board()
	_check_completion()


func _current_board_state() -> Dictionary:
	var state: Dictionary = {}
	var given: Dictionary = _puzzle.get("given", {})
	for key in given.keys():
		state[key] = given[key]
	for key in _placed.keys():
		state[key] = _placed[key]
	return state


func _on_check() -> void:
	if _finished:
		return
	var state := _current_board_state()
	var unknowns: Array = _puzzle.get("unknowns", [])
	for key in unknowns:
		if not state.has(key):
			_hint_label.text = "Fill every empty cell first, then press Check."
			return
	var equations: Array = _puzzle.get("equations", [])
	var wrong_rows: Array = []
	for eq in equations:
		if not MathExpression.satisfies(state[eq["a"]], eq.get("op", "+"), state[eq["b"]], state[eq["c"]]):
			wrong_rows.append(eq)
	if wrong_rows.is_empty():
		_complete()
	else:
		_mistakes += 1
		AudioManager.play_wrong()
		_hint_label.text = "%d equation(s) are not correct yet. Look for a row or column that breaks. Mistake counted." % wrong_rows.size()
		_refresh_board()


func _check_completion() -> void:
	if _finished:
		return
	var state := _current_board_state()
	var unknowns: Array = _puzzle.get("unknowns", [])
	if state.size() < 9:
		return
	for eq in _puzzle.get("equations", []):
		if not MathExpression.satisfies(state[eq["a"]], eq.get("op", "+"), state[eq["b"]], state[eq["c"]]):
			return
	_complete()


func _complete() -> void:
	var correct_cells := 0
	var solution: Dictionary = _puzzle.get("solution", {})
	for key in solution.keys():
		if _placed.has(key) and MathExpression.rat_eq(_placed[key], solution[key]):
			correct_cells += 1
	_finished = true
	if is_instance_valid(_timer):
		_timer.stop()
	AppState.profile["active_puzzle"] = {}
	AppState.save()
	AudioManager.play_correct()
	if difficulty >= 6:
		AppState.unlock_achievement("grandmaster_puzzle")
	if _mistakes > 0 or _hints_used > 0:
		AppState.add_mistake({"game_id": "math_grid", "game_name": "Math Grid", "department": department_id, "difficulty": difficulty, "seed": int(_puzzle.get("seed", 0)), "summary": "Math Grid (%s): %d mistakes, %d hints" % [String(_puzzle.get("difficulty_name", "")), _mistakes, _hints_used]})
	if _notebook_index >= 0:
		AppState.remove_mistake(_notebook_index)
		_notebook_index = -1
	if _endless_mode:
		var lvl := int(AppState.profile.get("endless_level", 1))
		AppState.profile["endless_level"] = lvl + 1
		AppState.profile["endless_best"] = maxi(int(AppState.profile.get("endless_best", 0)), lvl)
		if lvl + 1 >= 5:
			AppState.unlock_achievement("endless_5")
		if lvl + 1 >= 15:
			AppState.unlock_achievement("endless_15")
		AppState.save()
	var attempts := maxi(correct_cells + _mistakes, correct_cells)
	var result := finish_session(correct_cells, attempts, _hints_used, true, "math_grid")
	var xp := 0
	# XP is computed by AppState during record_result in main; estimate display here.
	xp = 20 + int(round(float(correct_cells) / float(maxi(correct_cells, 1)) * 30.0)) - _hints_used * 2
	if _mistakes == 0 and correct_cells > 0:
		xp += 10
	show_result_panel(_stack, "Puzzle complete! 🎉", [
		stars_for(_mistakes, _hints_used),
		"Time: %d:%02d · Mistakes: %d · Hints: %d" % [_seconds / 60, _seconds % 60, _mistakes, _hints_used],
		"Difficulty: %s" % String(_puzzle.get("difficulty_name", "")),
	], "+%d XP (added to your total)" % maxi(xp, 0))
	var again := make_again_button("Play another puzzle", ThemeManager.dept_color("arithmetic"))
	_stack.add_child(again)
	var back_btn := ThemeManager.make_button("Back to training", Color("#E8EBF7"), ThemeManager.ink())
	back_btn.pressed.connect(func() -> void: back_pressed.emit())
	_stack.add_child(back_btn)
	_refresh_board()


func _on_show_me_how() -> void:
	if _puzzle.is_empty():
		return
	_hints_used += 1
	AudioManager.play_click()
	var known: Dictionary = {}
	for k in _puzzle.get("given", {}).keys():
		known[k] = _puzzle["given"][k]
	var solution: Dictionary = _puzzle.get("solution", {})
	var steps: Array = []
	var guard := 0
	while known.size() < 9 and guard < 9:
		guard += 1
		var progressed := false
		for eq in _puzzle.get("equations", []):
			var missing_key := ""
			var missing_count := 0
			for slot in ["a", "b", "c"]:
				if not known.has(eq[slot]):
					missing_count += 1
					missing_key = String(eq[slot])
			if missing_count == 1 and solution.has(missing_key):
				var val: Array = solution[missing_key]
				known[missing_key] = val
				var a_txt := MathExpression.to_display(known[eq["a"]]) if known.has(eq["a"]) else "?"
				var b_txt := MathExpression.to_display(known[eq["b"]]) if known.has(eq["b"]) else "?"
				var c_txt := MathExpression.to_display(known[eq["c"]]) if known.has(eq["c"]) else "?"
				if eq["c"] == missing_key:
					steps.append("%s %s %s = %s" % [a_txt, String(eq["op"]), b_txt, c_txt])
				else:
					steps.append("Undo %s: %s %s %s = %s" % [String(eq["op"]), a_txt, String(eq["op"]), b_txt, c_txt])
				progressed = true
				break
		if not progressed:
			break
	if steps.is_empty():
		_how_label.text = "Look for a row or column with two known numbers. The third number must make that equation true."
	else:
		var lines: Array = ["Show me how — step by step:"]
		for i in range(steps.size()):
			lines.append("%d. %s" % [i + 1, steps[i]])
		_how_label.text = "\n".join(lines)
	if is_instance_valid(_status):
		_status.text = ("Zen mode — no timer · Hints: %d" % _hints_used) if _zen_mode else ("⏱ %d:%02d · Mistakes: %d · Hints: %d" % [_seconds / 60, _seconds % 60, _mistakes, _hints_used])


func _on_hint() -> void:
	if _finished:
		return
	_hints_used += 1
	AudioManager.play_click()
	var state := _current_board_state()
	var solution: Dictionary = _puzzle.get("solution", {})
	var target_key := ""
	for key in _puzzle.get("unknowns", []):
		if not state.has(key) or not MathExpression.rat_eq(state.get(key, []), solution.get(key, [])):
			target_key = key
			break
	if target_key == "":
		_hint_label.text = "Every cell is already correct."
		return
	# Level 1 hint: name a solvable equation touching this cell.
	for eq in _puzzle.get("equations", []):
		if eq["a"] == target_key or eq["b"] == target_key or eq["c"] == target_key:
			var missing := MathGridSolver.solve_missing(state.get(eq["a"], null), eq.get("op", "+"), state.get(eq["b"], null), state.get(eq["c"], null))
			if not missing.is_empty():
				_hint_label.text = _teach_hint(eq, missing, target_key)
				return
	_hint_label.text = "Look at the row and column through the empty cell. One of them has two known numbers — the third must make the equation true."


func _teach_hint(eq: Dictionary, expected: Array, target_key: String) -> String:
	var op := String(eq.get("op", "+"))
	var a_txt := _slot_text(eq["a"], target_key)
	var b_txt := _slot_text(eq["b"], target_key)
	var c_txt := _slot_text(eq["c"], target_key)
	var verb := MathExpression.operator_name(op)
	var how := ""
	if eq["c"] == target_key:
		how = "Work out %s %s %s." % [a_txt, op, b_txt]
	elif eq["a"] == target_key:
		how = "Undo the operation: %s is the result, so reverse %s with %s." % [c_txt, op, b_txt]
	else:
		how = "Undo the operation: %s is the result, so reverse %s with %s." % [c_txt, op, a_txt]
	return "Hint: %s %s %s = %s. %s" % [a_txt, op, b_txt, c_txt, how]


func _slot_text(key: String, target_key: String) -> String:
	if key == target_key:
		return "?"
	var state := _current_board_state()
	if state.has(key):
		return MathExpression.to_display(state[key])
	return "?"
