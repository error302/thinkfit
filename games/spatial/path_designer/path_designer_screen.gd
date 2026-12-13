class_name PathDesignerScreen
extends GameScreenBase

# Connect start to goal through waypoints visiting every gem, moving only
# orthogonally, within a step budget. Grid is 5x4.
var _cols := 5
var _rows := 4
var _start := 0
var _goal := 19
var _gems: Array = []
var _obstacles: Dictionary = {}
var _path: Array = []
var _mistakes := 0
var _hints_used := 0
var _stack: VBoxContainer
var _status_label: Label
var _budget_label: Label
var _grid: GridContainer
var _cells: Dictionary = {}
var _budget := 0


func build_ui() -> void:
	_stack = make_header("Path Designer", "Tap from the start, step by step, collecting every gem within budget")
	_mistakes = 0
	_hints_used = 0
	_path.clear()
	_generate()
	_status_label = ThemeManager.make_label("", 16, ThemeManager.ink(), true)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stack.add_child(_status_label)
	_budget_label = ThemeManager.make_label("", 15, ThemeManager.ink_soft(), true)
	_budget_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stack.add_child(_budget_label)
	_grid = GridContainer.new()
	_grid.columns = _cols
	_grid.add_theme_constant_override("h_separation", 6)
	_grid.add_theme_constant_override("v_separation", 6)
	_stack.add_child(_grid)
	_build_cells()
	_path = [_start]
	_repaint()
	_status_label.text = "Start at ★ — only orthogonal steps. Collect every ◆ gem, finish at the flag."
	var undo := ThemeManager.make_button("Undo step", Color("#E8EBF7"), ThemeManager.ink())
	undo.pressed.connect(func() -> void:
		if _path.size() > 1:
			_path.pop_back()
			AudioManager.play_remove()
			_repaint()
	)
	_stack.add_child(undo)
	var hint := ThemeManager.make_button("Hint", ThemeManager.dept_color("spatial"))
	hint.pressed.connect(func() -> void:
		_hints_used += 1
		_status_label.text = "Hint: plan the order of gems first — visit the farthest gem while heading toward the flag, not away from it."
	)
	_stack.add_child(hint)


func _generate() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Time.get_ticks_msec() % 100000000) + difficulty * 83
	_start = 0
	_goal = _rows * _cols - 1
	_obstacles.clear()
	while _obstacles.size() < 2 + difficulty:
		var cell := rng.randi_range(0, _rows * _cols - 1)
		if cell != _start and cell != _goal:
			_obstacles[cell] = true
	_gems.clear()
	while _gems.size() < 2 + mini(difficulty, 2):
		var cell2 := rng.randi_range(0, _rows * _cols - 1)
		if cell2 != _start and cell2 != _goal and not _obstacles.has(cell2) and not _gems.has(cell2):
			_gems.append(cell2)
	# Budget: Manhattan start→goal = (cols-1)+(rows-1); add detour slack.
	_budget = (_cols - 1) + (_rows - 1) + 6 + difficulty * 2


func _build_cells() -> void:
	_cells.clear()
	for i in range(_cols * _rows):
		var btn := Button.new()
		btn.custom_minimum_size = ThemeManager.scaled_size(Vector2(62, 62))
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", ThemeManager.scaled(24))
		var idx := i
		btn.pressed.connect(func() -> void: _on_cell(idx))
		_grid.add_child(btn)
		_cells[i] = btn


func _neighbours(cell: int) -> Array:
	var r := cell / _cols
	var c := cell % _cols
	var out: Array = []
	if c > 0:
		out.append(cell - 1)
	if c < _cols - 1:
		out.append(cell + 1)
	if r > 0:
		out.append(cell - _cols)
	if r < _rows - 1:
		out.append(cell + _cols)
	return out


func _on_cell(index: int) -> void:
	if _obstacles.has(index):
		_mistakes += 1
		AudioManager.play_wrong()
		_status_label.text = "Blocked cell. Mistake counted."
		return
	var last := int(_path.back())
	if index == last:
		return
	if not _neighbours(last).has(index):
		_mistakes += 1
		AudioManager.play_wrong()
		_status_label.text = "Only step to an adjacent square. Mistake counted."
		return
	_path.append(index)
	AudioManager.play_place()
	_repaint()
	if index == _goal:
		_finish()


func _repaint() -> void:
	for i in range(_cols * _rows):
		var btn: Button = _cells[i]
		var style := StyleBoxFlat.new()
		style.corner_radius_top_left = 12
		style.corner_radius_top_right = 12
		style.corner_radius_bottom_left = 12
		style.corner_radius_bottom_right = 12
		style.set_border_width_all(2)
		var glyph := ""
		var fg := ThemeManager.ink()
		if _obstacles.has(i):
			style.bg_color = Color("#3A3F55")
			style.border_color = Color("#3A3F55")
			glyph = "▦"
			fg = Color.WHITE
		elif i == _start:
			style.bg_color = Color("#FFE9A8")
			style.border_color = ThemeManager.dept_color("logic")
			glyph = "★"
		elif i == _goal:
			style.bg_color = Color("#CFF3E4")
			style.border_color = ThemeManager.dept_color("critical")
			glyph = "⚑"
		elif _gems.has(i) and not _path.has(i):
			style.bg_color = Color("#E8F4F8")
			style.border_color = ThemeManager.dept_color("spatial")
			glyph = "◆"
			fg = ThemeManager.dept_color("spatial")
		elif _path.has(i):
			style.bg_color = ThemeManager.fill_for_white_text(ThemeManager.dept_color("spatial"))
			style.border_color = ThemeManager.dept_color("spatial").darkened(0.15)
			glyph = str(_path.find(i))
			fg = Color.WHITE
		else:
			style.bg_color = Color("#E8F4F8")
			style.border_color = ThemeManager.line_color() if ThemeManager.high_contrast() else Color("#BFE0EC")
		btn.add_theme_stylebox_override("normal", style)
		btn.add_theme_stylebox_override("hover", style)
		btn.add_theme_stylebox_override("pressed", style)
		btn.text = glyph
		btn.add_theme_color_override("font_color", ThemeManager.text_color(fg))
	var gems_left := 0
	for gem in _gems:
		if not _path.has(int(gem)):
			gems_left += 1
	_budget_label.text = "Steps: %d · Budget: %d · Gems left: %d" % [_path.size() - 1, _budget, gems_left]


func _finish() -> void:
	var gems_left := 0
	for gem in _gems:
		if not _path.has(int(gem)):
			gems_left += 1
	var steps := _path.size() - 1
	if gems_left > 0:
		_mistakes += 1
		AudioManager.play_wrong()
		_status_label.text = "You reached the flag with %d gem(s) uncollected. Undo and collect them — revisiting cells is allowed." % gems_left
		_path.pop_back()
		_repaint()
		return
	if steps > _budget:
		_mistakes += 1
		AudioManager.play_wrong()
		_status_label.text = "Over budget: %d steps > %d. Undo and shorten the route." % [steps, _budget]
		_path.pop_back()
		_repaint()
		return
	AudioManager.play_correct()
	finish_session(1, 1 + _mistakes, _hints_used, true, "path_designer")
	show_result_panel(_stack, "Path complete! ✦", [
		"Steps: %d of %d budget · Mistakes: %d" % [steps, _budget, _mistakes],
		stars_for(_mistakes, _hints_used),
	], "")
	var again := make_again_button("New path", ThemeManager.dept_color("spatial"))
	_stack.add_child(again)
	var back_btn := ThemeManager.make_button("Back to training", Color("#E8EBF7"), ThemeManager.ink())
	back_btn.pressed.connect(func() -> void: back_pressed.emit())
	_stack.add_child(back_btn)
