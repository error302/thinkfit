class_name RouteRecallScreen
extends GameScreenBase

var _cols := 5
var _rows := 4
var _path: Array = []
var _drawn: Array = []
var _mistakes := 0
var _hints_used := 0
var _stack: VBoxContainer
var _status_label: Label
var _grid_box: GridContainer
var _phase := "show"
var _cell_buttons: Dictionary = {}


func build_ui() -> void:
	_stack = make_header("Route Recall", "Memorise the route, then draw it from memory")
	_mistakes = 0
	_hints_used = 0
	_drawn.clear()
	_phase = "show"
	_status_label = ThemeManager.make_label("Memorise the route…", 17, ThemeManager.ink(), true)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stack.add_child(_status_label)
	_grid_box = GridContainer.new()
	_grid_box.columns = _cols
	_grid_box.add_theme_constant_override("h_separation", 6)
	_grid_box.add_theme_constant_override("v_separation", 6)
	_stack.add_child(_grid_box)
	_build_cells()
	_make_path()
	_paint_path(true)
	var duration := maxf(3.0, 6.0 - float(difficulty) * 0.5)
	await get_tree().create_timer(duration).timeout
	if not is_instance_valid(_status_label):
		return
	_phase = "draw"
	_paint_path(false)
	_status_label.text = "Draw the route: tap the start, then each next square."
	var undo := ThemeManager.make_button("Undo last tap", Color("#E8EBF7"), ThemeManager.ink())
	undo.pressed.connect(func() -> void:
		if not _drawn.is_empty():
			_drawn.pop_back()
			AudioManager.play_remove()
			_repaint_drawn()
	)
	_stack.add_child(undo)


func _build_cells() -> void:
	_cell_buttons.clear()
	for r in range(_rows):
		for c in range(_cols):
			var idx := r * _cols + c
			var btn := Button.new()
			btn.custom_minimum_size = ThemeManager.scaled_size(Vector2(58, 58))
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.focus_mode = Control.FOCUS_NONE
			btn.add_theme_font_size_override("font_size", ThemeManager.scaled(20))
			btn.disabled = true
			var cell_idx := idx
			btn.pressed.connect(func() -> void: _on_cell(cell_idx))
			_grid_box.add_child(btn)
			_cell_buttons[idx] = btn


func _make_path() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Time.get_ticks_msec() % 100000000) + difficulty * 23
	_path.clear()
	var pos := 0
	_path.append(pos)
	var steps := 4 + difficulty
	for _i in range(steps):
		var r := pos / _cols
		var c := pos % _cols
		var options: Array = []
		if c > 0:
			options.append(pos - 1)
		if c < _cols - 1:
			options.append(pos + 1)
		if r > 0:
			options.append(pos - _cols)
		if r < _rows - 1:
			options.append(pos + _cols)
		options = options.filter(func(x: Variant) -> bool: return not _path.has(int(x)))
		if options.is_empty():
			break
		pos = int(options[rng.randi_range(0, options.size() - 1)])
		_path.append(pos)


func _cell_style_for(index: int, mode: String) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	var fill := Color("#EFEAFB")
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_left = 12
	style.corner_radius_bottom_right = 12
	style.set_border_width_all(2)
	match mode:
		"path":
			style.bg_color = ThemeManager.fill_for_white_text(ThemeManager.dept_color("memory"))
			fill = style.bg_color
			style.border_color = ThemeManager.dept_color("memory").darkened(0.15)
		"drawn":
			style.bg_color = ThemeManager.fill_for_white_text(Color("#C9B8F2")) if ThemeManager.high_contrast() else Color("#C9B8F2")
			fill = style.bg_color
			style.border_color = ThemeManager.dept_color("memory")
		"wrong":
			style.bg_color = Color("#FDE3E6")
			style.border_color = ThemeManager.dept_color("focus")
		_:
			style.bg_color = Color("#EFEAFB")
			style.border_color = ThemeManager.line_color() if ThemeManager.high_contrast() else Color("#D5CFF2")
			fill = style.bg_color
	style.set_meta("fill", fill)
	return style


func _paint_path(show_route: bool) -> void:
	for idx in _cell_buttons.keys():
		var btn: Button = _cell_buttons[idx]
		var on_path: bool = _path.has(int(idx))
		var mode := "path" if (show_route and on_path) else "empty"
		btn.add_theme_stylebox_override("normal", _cell_style_for(idx, mode))
		btn.add_theme_stylebox_override("disabled", _cell_style_for(idx, mode))
		var cell_fg := ThemeManager.text_on_fill((_cell_style_for(idx, mode)).get_meta("fill"))
		btn.add_theme_color_override("font_color", cell_fg)
		btn.add_theme_color_override("font_disabled_color", cell_fg)
		if on_path and show_route:
			var order := _path.find(int(idx)) + 1
			btn.text = str(order)
		else:
			btn.text = ""
		btn.disabled = not show_route and _phase != "draw"


func _repaint_drawn() -> void:
	_paint_path(false)
	for i in range(_drawn.size()):
		var idx := int(_drawn[i])
		var btn: Button = _cell_buttons[idx]
		btn.add_theme_stylebox_override("normal", _cell_style_for(idx, "drawn"))
		btn.text = str(i + 1)
		var drawn_fg := ThemeManager.text_on_fill(ThemeManager.fill_for_white_text(Color("#C9B8F2")) if ThemeManager.high_contrast() else Color("#C9B8F2"))
		btn.add_theme_color_override("font_color", drawn_fg)
		btn.add_theme_color_override("font_disabled_color", drawn_fg)


func _on_cell(index: int) -> void:
	if _phase != "draw":
		return
	if _drawn.has(index):
		return
	_drawn.append(index)
	AudioManager.play_place()
	_repaint_drawn()
	if _drawn.size() >= _path.size():
		_finish()


func _finish() -> void:
	_phase = "done"
	var correct := 0
	for i in range(mini(_drawn.size(), _path.size())):
		if int(_drawn[i]) == int(_path[i]):
			correct += 1
	_mistakes = _path.size() - correct
	finish_session(correct, _path.size(), _hints_used, correct == _path.size(), "route_recall")
	for idx in _cell_buttons.keys():
		var btn: Button = _cell_buttons[idx]
		btn.disabled = true
		if _path.has(int(idx)):
			btn.add_theme_stylebox_override("normal", _cell_style_for(idx, "path"))
			btn.text = str(_path.find(int(idx)) + 1)
	show_result_panel(_stack, "Route complete!", [
		"%d of %d steps in the right place. Mistakes: %d." % [correct, _path.size(), _mistakes],
		stars_for(_mistakes, _hints_used),
	], "")
	var again := make_again_button("Play again", ThemeManager.dept_color("memory"))
	_stack.add_child(again)
	var back_btn := ThemeManager.make_button("Back to training", Color("#E8EBF7"), ThemeManager.ink())
	back_btn.pressed.connect(func() -> void: back_pressed.emit())
	_stack.add_child(back_btn)
