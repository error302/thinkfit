class_name BlockEscapeScreen
extends GameScreenBase

# Sliding-block escape on a 6x5 board. Blocks are axis-aligned rectangles.
# The red escape block must slide right off the board through the exit gap.
var _blocks: Array = []  # {id, x, y, w, h, vertical, is_target}
var _selected := -1
var _moves := 0
var _mistakes := 0
var _hints_used := 0
var _stack: VBoxContainer
var _status_label: Label
var _board: Control
var _history: Array = []


func build_ui() -> void:
	_stack = make_header("Block Escape", "Tap a block, then tap an arrow to slide it. Free the red block!")
	_mistakes = 0
	_hints_used = 0
	_moves = 0
	_history.clear()
	_setup_board()
	_status_label = ThemeManager.make_label("", 15, ThemeManager.ink())
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stack.add_child(_status_label)
	_board = Control.new()
	_board.custom_minimum_size = Vector2(480, 400)
	_board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stack.add_child(_board)
	_board.resized.connect(_redraw)

	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 8)
	for dir_name in ["←", "→", "↑", "↓"]:
		var b := ThemeManager.make_button(dir_name, Color("#E8EBF7"), ThemeManager.ink(), 22)
		b.custom_minimum_size = ThemeManager.scaled_size(Vector2(64, 56))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var d: String = String(dir_name)
		b.pressed.connect(func() -> void: _try_move(d))
		controls.add_child(b)
	_stack.add_child(controls)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var undo := ThemeManager.make_button("Undo", Color("#E8EBF7"), ThemeManager.ink())
	undo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	undo.pressed.connect(func() -> void:
		if not _history.is_empty():
			_blocks = (_history.pop_back() as Array).duplicate(true)
			AudioManager.play_remove()
			_redraw()
	)
	row.add_child(undo)
	var hint := ThemeManager.make_button("Hint", ThemeManager.dept_color("logic"))
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.pressed.connect(func() -> void:
		_hints_used += 1
		_status_label.text = "Hint: pull vertical blocks out of row 3 first, then slide the red block right."
	)
	row.add_child(hint)
	var reset := ThemeManager.make_button("Reset", Color("#E8EBF7"), ThemeManager.ink())
	reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset.pressed.connect(func() -> void: start_game(department_id, difficulty))
	row.add_child(reset)
	_stack.add_child(row)
	_redraw()


func _setup_board() -> void:
	_blocks = [
		{"id": "target", "x": 0, "y": 2, "w": 2, "h": 1, "vertical": false, "is_target": true},
		{"id": "a", "x": 2, "y": 0, "w": 1, "h": 2, "vertical": true},
		{"id": "b", "x": 3, "y": 1, "w": 1, "h": 2, "vertical": true},
		{"id": "c", "x": 4, "y": 0, "w": 1, "h": 3, "vertical": true},
		{"id": "d", "x": 2, "y": 3, "w": 2, "h": 1, "vertical": false},
		{"id": "e", "x": 4, "y": 3, "w": 1, "h": 2, "vertical": true},
		{"id": "f", "x": 0, "y": 0, "w": 2, "h": 1, "vertical": false},
	]


func _occupied(x: int, y: int, ignore_id: String) -> bool:
	if x < 0 or x >= 6 or y < 0 or y >= 5:
		return true
	for block in _blocks:
		if String(block["id"]) == ignore_id:
			continue
		var bx := int(block["x"])
		var by := int(block["y"])
		var bw := int(block["w"])
		var bh := int(block["h"])
		if x >= bx and x < bx + bw and y >= by and y < by + bh:
			return true
	return false


func _can_move(block: Dictionary, dx: int, dy: int) -> bool:
	var id := String(block["id"])
	var nx := int(block["x"]) + dx
	var ny := int(block["y"]) + dy
	var bw := int(block["w"])
	var bh := int(block["h"])
	if bool(block.get("vertical", false)) and dx != 0:
		return false
	if not bool(block.get("vertical", false)) and dy != 0:
		return false
	for cx in range(nx, nx + bw):
		for cy in range(ny, ny + bh):
			# The exit gap is row 2, x = 6 (just off the right edge).
			if cx == 6 and cy == 2 and bool(block.get("is_target", false)):
				continue
			if _occupied(cx, cy, id):
				return false
	return true


func _try_move(dir_name: String) -> void:
	if _selected < 0 or _selected >= _blocks.size():
		_status_label.text = "Tap a block first."
		return
	var block: Dictionary = _blocks[_selected]
	var dx := 0
	var dy := 0
	match dir_name:
		"←":
			dx = -1
		"→":
			dx = 1
		"↑":
			dy = -1
		"↓":
			dy = 1
	if _can_move(block, dx, dy):
		_history.append(_blocks.duplicate(true))
		block["x"] = int(block["x"]) + dx
		block["y"] = int(block["y"]) + dy
		_moves += 1
		AudioManager.play_place()
		_redraw()
		_check_win()
	else:
		_mistakes += 1
		AudioManager.play_wrong()
		_status_label.text = "That block cannot slide that way. %s" % ("Vertical blocks only move up and down." if bool(block.get("vertical", false)) else "Horizontal blocks only move left and right.")
		_redraw()


func _check_win() -> void:
	for block in _blocks:
		if bool(block.get("is_target", false)):
			if int(block["x"]) >= 5:
				_win()
			return


func _win() -> void:
	AudioManager.play_correct()
	finish_session(maxi(1, 10 - _moves), 10 + _mistakes, _hints_used, true, "block_escape")
	show_result_panel(_stack, "Escaped! 🚪", [
		"Moves: %d · Mistakes: %d" % [_moves, _mistakes],
		stars_for(_mistakes, _hints_used),
	], "")
	var again := make_again_button("Play again", ThemeManager.dept_color("logic"))
	_stack.add_child(again)
	var back_btn := ThemeManager.make_button("Back to training", Color("#E8EBF7"), ThemeManager.ink())
	back_btn.pressed.connect(func() -> void: back_pressed.emit())
	_stack.add_child(back_btn)


func _redraw() -> void:
	if not is_instance_valid(_board):
		return
	for child in _board.get_children():
		child.queue_free()
	var size := _board.size
	if size.x < 10:
		size = Vector2(480, 400)
	var cell := minf(size.x / 6.0, size.y / 5.0)
	var origin := Vector2((size.x - cell * 6.0) / 2.0, (size.y - cell * 5.0) / 2.0)
	# Exit marker
	var exit_label := ThemeManager.make_label("EXIT →", 16, ThemeManager.text_color(ThemeManager.dept_color("logic")), true)
	exit_label.position = origin + Vector2(cell * 6.0 + 4, cell * 2.0 + cell * 0.25)
	_board.add_child(exit_label)
	for i in range(_blocks.size()):
		var block: Dictionary = _blocks[i]
		var is_target := bool(block.get("is_target", false))
		var btn := Button.new()
		btn.position = origin + Vector2(float(int(block["x"])) * cell + 3, float(int(block["y"])) * cell + 3)
		btn.size = Vector2(float(int(block["w"])) * cell - 6, float(int(block["h"])) * cell - 6)
		btn.text = "★" if is_target else "▦"
		btn.add_theme_font_size_override("font_size", ThemeManager.scaled(26))
		btn.focus_mode = Control.FOCUS_NONE
		var color := Color("#F2604C") if is_target else Color("#F5A447") if bool(block.get("vertical", false)) else Color("#FFCF87")
		var style := StyleBoxFlat.new()
		style.bg_color = ThemeManager.fill_for_white_text(color.lightened(0.12) if i == _selected else color)
		style.corner_radius_top_left = 10
		style.corner_radius_top_right = 10
		style.corner_radius_bottom_left = 10
		style.corner_radius_bottom_right = 10
		style.border_color = Color("#1D2440") if i == _selected else color.darkened(0.2)
		style.set_border_width_all(3 if i == _selected else 1)
		btn.add_theme_stylebox_override("normal", style)
		btn.add_theme_stylebox_override("hover", style)
		btn.add_theme_stylebox_override("pressed", style)
		btn.add_theme_color_override("font_color", ThemeManager.text_on_fill(style.bg_color))
		var idx := i
		btn.pressed.connect(func() -> void:
			_selected = idx
			AudioManager.play_click()
			_redraw()
		)
		_board.add_child(btn)
