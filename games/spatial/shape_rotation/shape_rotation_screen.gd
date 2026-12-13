class_name ShapeRotationScreen
extends GameScreenBase

# Asymmetric shapes defined as cell sets. Rotation keeps handedness; reflection flips it.
const SHAPES := {
	"L-tromino": [[0, 0], [1, 0], [1, 1]],
	"corner": [[0, 0], [0, 1], [0, 2], [1, 2]],
	"stair": [[0, 0], [1, 0], [1, 1], [2, 1]],
	"hook": [[0, 0], [1, 0], [2, 0], [2, 1], [2, 2]],
}

var _target_cells: Array = []
var _mistakes := 0
var _hints_used := 0
var _stack: VBoxContainer
var _status_label: Label
var _target_box: GridContainer
var _options_box: HBoxContainer


func build_ui() -> void:
	_stack = make_header("Shape Rotation", "Which shape matches the target after rotation — not reflection?")
	_mistakes = 0
	_hints_used = 0
	_status_label = ThemeManager.make_label("Target (top) — pick its rotated twin below.", 16, ThemeManager.INK, true)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stack.add_child(_status_label)
	_target_box = GridContainer.new()
	_stack.add_child(_target_box)
	_options_box = HBoxContainer.new()
	_options_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_options_box.add_theme_constant_override("separation", 12)
	_stack.add_child(_options_box)
	_new_question()


func _rotate(cells: Array, times: int) -> Array:
	var current := cells.duplicate(true)
	for _t in range(times):
		var next: Array = []
		for cell in current:
			next.append([-int(cell[1]), int(cell[0])])
		current = _normalise(next)
	return current


func _reflect(cells: Array) -> Array:
	var next: Array = []
	for cell in cells:
		next.append([-int(cell[0]), int(cell[1])])
	return _normalise(next)


func _normalise(cells: Array) -> Array:
	var min_x := 999
	var min_y := 999
	for cell in cells:
		min_x = mini(min_x, int(cell[0]))
		min_y = mini(min_y, int(cell[1]))
	var out: Array = []
	for cell in cells:
		out.append([int(cell[0]) - min_x, int(cell[1]) - min_y])
	out.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a[0]) * 10 + int(a[1]) < int(b[0]) * 10 + int(b[1]))
	return out


func _key(cells: Array) -> String:
	var parts: Array = []
	for cell in _normalise(cells):
		parts.append("%d,%d" % [int(cell[0]), int(cell[1])])
	return ";".join(parts)


func _new_question() -> void:
	for child in _target_box.get_children():
		child.queue_free()
	for child in _options_box.get_children():
		child.queue_free()
	var names := SHAPES.keys()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Time.get_ticks_msec() % 100000000) + difficulty * 61
	var name: String = names[rng.randi_range(0, names.size() - 1)]
	_target_cells = _normalise(SHAPES[name])
	_render_cells(_target_box, _target_cells, Color.WHITE, ThemeManager.dept_color("spatial"))

	var correct_cells := _rotate(_target_cells, rng.randi_range(1, 3))
	var reflected := _reflect(_target_cells)
	var options: Array = [correct_cells, reflected]
	# Add a third distractor: a different shape rotated.
	var other_name: String = names[rng.randi_range(0, names.size() - 1)]
	while other_name == name:
		other_name = names[rng.randi_range(0, names.size() - 1)]
	options.append(_rotate(_normalise(SHAPES[other_name]), rng.randi_range(0, 3)))
	options.shuffle()
	for i in range(options.size()):
		var cells: Array = options[i]
		var is_correct := _key(cells) == _key(correct_cells)
		var wrapper := VBoxContainer.new()
		var grid := GridContainer.new()
		grid.columns = 4
		wrapper.add_child(grid)
		_render_cells(grid, cells, Color.WHITE, ThemeManager.dept_color("spatial"))
		var btn := ThemeManager.make_button("This one", ThemeManager.dept_color("spatial"))
		var correct := is_correct
		btn.pressed.connect(func() -> void: _on_choose(correct, name))
		wrapper.add_child(btn)
		_options_box.add_child(wrapper)


func _render_cells(grid: GridContainer, cells: Array, _bg: Color, fill: Color) -> void:
	var max_x := 0
	var max_y := 0
	for cell in cells:
		max_x = maxi(max_x, int(cell[0]))
		max_y = maxi(max_y, int(cell[1]))
	grid.columns = maxi(max_x + 1, 3)
	var filled: Dictionary = {}
	for cell in cells:
		filled["%d,%d" % [int(cell[0]), int(cell[1])]] = true
	for y in range(max_y + 1):
		for x in range(max_x + 1):
			var panel := PanelContainer.new()
			panel.custom_minimum_size = Vector2(30, 30)
			var style := StyleBoxFlat.new()
			style.bg_color = fill if filled.has("%d,%d" % [x, y]) else Color("#E8F4F8")
			style.border_color = fill.darkened(0.2)
			style.set_border_width_all(1)
			style.corner_radius_top_left = 6
			style.corner_radius_top_right = 6
			style.corner_radius_bottom_left = 6
			style.corner_radius_bottom_right = 6
			panel.add_theme_stylebox_override("panel", style)
			grid.add_child(panel)


func _on_choose(correct: bool, shape_name: String) -> void:
	if correct:
		AudioManager.play_correct()
		finish_session(1, 1 + _mistakes, _hints_used, true, "shape_rotation")
		show_result_panel(_stack, "Rotated, not reflected! ⟳", [
			"Shape: %s" % shape_name,
			"A rotation turns the shape in the plane; a reflection flips its handedness (like a mirror). Check the order of features around the shape." % shape_name,
			stars_for(_mistakes, _hints_used),
		], "")
		var again := ThemeManager.make_button("Next shape", ThemeManager.dept_color("spatial"))
		again.pressed.connect(func() -> void: start_game(department_id, difficulty))
		_stack.add_child(again)
		var back_btn := ThemeManager.make_button("Back to training", Color("#E8EBF7"), ThemeManager.INK)
		back_btn.pressed.connect(func() -> void: back_pressed.emit())
		_stack.add_child(back_btn)
	else:
		_mistakes += 1
		AudioManager.play_wrong()
		_status_label.text = "Careful — turning in the plane keeps handedness; flipping reverses it. Try again. Mistake counted."
