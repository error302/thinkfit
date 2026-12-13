class_name MemoryGridScreen
extends GameScreenBase

var _cells: Array = []  # Buttons
var _target_cells: Dictionary = {}
var _selected: Dictionary = {}
var _cols := 4
var _rows := 4
var _mistakes := 0
var _hints_used := 0
var _stack: VBoxContainer
var _status_label: Label
var _phase := "memorise"
var _timer_label: Label


func build_ui() -> void:
	_stack = make_header("Memory Grid", "Memorise the highlighted squares, then tap them from memory")
	_mistakes = 0
	_hints_used = 0
	_selected.clear()
	_cols = 4
	_rows = 4
	if difficulty >= 3:
		_cols = 5
		_rows = 4
	_phase = "memorise"
	_status_label = ThemeManager.make_label("Get ready…", 17, ThemeManager.ink(), true)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stack.add_child(_status_label)
	_timer_label = ThemeManager.make_label("", 14, ThemeManager.ink_soft())
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stack.add_child(_timer_label)
	_build_grid()
	_start_round()


func _build_grid() -> void:
	var grid := GridContainer.new()
	grid.columns = _cols
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_stack.add_child(grid)
	_cells.clear()
	for i in range(_cols * _rows):
		var btn := Button.new()
		btn.custom_minimum_size = ThemeManager.scaled_size(Vector2(64, 64))
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", ThemeManager.scaled(22))
		btn.disabled = true
		var idx := i
		btn.pressed.connect(func() -> void: _on_cell(idx))
		grid.add_child(btn)
		_cells.append(btn)


func _start_round() -> void:
	_target_cells.clear()
	_selected.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Time.get_ticks_msec() % 100000000) + difficulty * 17
	var count := 4 + difficulty
	var total := _cols * _rows
	var pool: Array = []
	for i in range(total):
		pool.append(i)
	pool.shuffle()
	for i in range(mini(count, total)):
		_target_cells[int(pool[i])] = true
	for i in range(_cells.size()):
		_paint_cell(i, _target_cells.has(i))
	_status_label.text = "Memorise the pattern…"
	var duration := maxf(2.2, 4.5 - float(difficulty) * 0.35)
	_timer_label.text = "%.1f seconds" % duration
	_set_cells_disabled(true)
	await get_tree().create_timer(duration).timeout
	if not is_instance_valid(_status_label):
		return
	_phase = "recall"
	for i in range(_cells.size()):
		_paint_cell(i, false)
	_status_label.text = "Now tap the %d squares you saw." % _target_cells.size()
	_timer_label.text = "Tap each square once. Wrong taps count as mistakes."
	_set_cells_disabled(false)


func _paint_cell(index: int, highlight: bool) -> void:
	var btn: Button = _cells[index]
	btn.text = "◆" if highlight else ""
	var style := StyleBoxFlat.new()
	style.bg_color = ThemeManager.fill_for_white_text(ThemeManager.dept_color("memory")) if highlight else Color("#E9E4F8")
	style.corner_radius_top_left = 14
	style.corner_radius_top_right = 14
	style.corner_radius_bottom_left = 14
	style.corner_radius_bottom_right = 14
	style.border_color = ThemeManager.dept_color("memory").darkened(0.15) if highlight else Color("#CFC6EE")
	style.set_border_width_all(2)
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_stylebox_override("hover", style)
	btn.add_theme_stylebox_override("disabled", style)
	var cell_fg: Color = Color.WHITE if highlight else ThemeManager.ink()
	btn.add_theme_color_override("font_color", cell_fg)
	btn.add_theme_color_override("font_disabled_color", cell_fg)


func _set_cells_disabled(disabled: bool) -> void:
	for btn in _cells:
		(btn as Button).disabled = disabled


func _on_cell(index: int) -> void:
	if _phase != "recall" or _selected.has(index):
		return
	_selected[index] = true
	if _target_cells.has(index):
		AudioManager.play_place()
		_paint_cell(index, true)
		(_cells[index] as Button).text = "✓"
	else:
		_mistakes += 1
		AudioManager.play_wrong()
		var btn: Button = _cells[index]
		btn.text = "✗"
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#FDE3E6")
		style.corner_radius_top_left = 14
		style.corner_radius_top_right = 14
		style.corner_radius_bottom_left = 14
		style.corner_radius_bottom_right = 14
		style.border_color = ThemeManager.dept_color("focus")
		style.set_border_width_all(2)
		btn.add_theme_stylebox_override("normal", style)
		btn.add_theme_stylebox_override("disabled", style)
		btn.add_theme_color_override("font_color", ThemeManager.text_color(ThemeManager.dept_color("focus")))
	if _selected.size() >= _target_cells.size() + _mistakes:
		_finish_round()
	elif _count_correct() >= _target_cells.size():
		_finish_round()


func _count_correct() -> int:
	var n := 0
	for key in _selected.keys():
		if _target_cells.has(int(key)):
			n += 1
	return n


func _finish_round() -> void:
	_phase = "done"
	_set_cells_disabled(true)
	var correct := _count_correct()
	var attempts := correct + _mistakes
	finish_session(correct, attempts, _hints_used, correct >= _target_cells.size(), "memory_grid")
	show_result_panel(_stack, "Pattern complete!", [
		"You found %d of %d squares. Mistakes: %d." % [correct, _target_cells.size(), _mistakes],
		stars_for(_mistakes, _hints_used),
	], "")
	var again := make_again_button("Play again", ThemeManager.dept_color("memory"))
	_stack.add_child(again)
	var back_btn := ThemeManager.make_button("Back to training", Color("#E8EBF7"), ThemeManager.ink())
	back_btn.pressed.connect(func() -> void: back_pressed.emit())
	_stack.add_child(back_btn)
