class_name TangramStudioScreen
extends GameScreenBase

# Guided tangram: place each labelled piece onto its matching silhouette cell.
# Pieces are colour-coded shapes; the player taps a piece, then its home cell.
const PIECES := [
	{"id": "triangle_big", "glyph": "▲", "name": "Big triangle", "color": "#4385F5"},
	{"id": "triangle_med", "glyph": "▶", "name": "Medium triangle", "color": "#F5A447"},
	{"id": "triangle_small1", "glyph": "►", "name": "Small triangle 1", "color": "#25B5A1"},
	{"id": "triangle_small2", "glyph": "◄", "name": "Small triangle 2", "color": "#9464E8"},
	{"id": "square", "glyph": "■", "name": "Square", "color": "#F16D79"},
	{"id": "parallelogram", "glyph": "▰", "name": "Parallelogram", "color": "#35B6D4"},
	{"id": "triangle_small3", "glyph": "▼", "name": "Small triangle 3", "color": "#FFCF87"},
]

var _selected_piece := ""
var _placed: Dictionary = {}
var _mistakes := 0
var _hints_used := 0
var _stack: VBoxContainer
var _status_label: Label
var _piece_box: HBoxContainer
var _target_box: GridContainer


func build_ui() -> void:
	_stack = make_header("Tangram Studio", "Tap a piece, then tap its home in the silhouette. Fill every cell")
	_mistakes = 0
	_hints_used = 0
	_placed.clear()
	_selected_piece = ""
	_status_label = ThemeManager.make_label("", 16, ThemeManager.ink(), true)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stack.add_child(_status_label)

	_piece_box = HBoxContainer.new()
	_piece_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_piece_box.add_theme_constant_override("separation", 8)
	_stack.add_child(_piece_box)
	_rebuild_pieces()

	_stack.add_child(ThemeManager.make_label("Silhouette (a house):", 15, ThemeManager.ink_soft(), true))
	_target_box = GridContainer.new()
	_target_box.columns = 4
	_target_box.add_theme_constant_override("h_separation", 6)
	_target_box.add_theme_constant_override("v_separation", 6)
	_stack.add_child(_target_box)
	_rebuild_target()

	var hint := ThemeManager.make_button("Hint", ThemeManager.dept_color("spatial"))
	hint.pressed.connect(func() -> void:
		_hints_used += 1
		_status_label.text = "Hint: the big triangle is the roof. Small triangles fill the corners; the square is the chimney base."
	)
	_stack.add_child(hint)
	_status_label.text = "Pick a piece, then its home cell in the house."


func _rebuild_pieces() -> void:
	for child in _piece_box.get_children():
		child.queue_free()
	for piece in PIECES:
		var pid := String(piece["id"])
		if _placed.values().has(pid):
			continue
		var btn := ThemeManager.make_button(String(piece["glyph"]), Color(piece["color"]), Color.WHITE, 20)
		btn.custom_minimum_size = ThemeManager.scaled_size(Vector2(56, 56))
		btn.tooltip_text = String(piece["name"])
		var id := pid
		btn.pressed.connect(func() -> void:
			_selected_piece = id
			AudioManager.play_click()
			_status_label.text = "Selected: %s — now tap its home." % String(piece["name"])
		)
		_piece_box.add_child(btn)


func _rebuild_target() -> void:
	for child in _target_box.get_children():
		child.queue_free()
	var layout := [
		{"x": 1, "y": 0, "piece": "triangle_big"},
		{"x": 2, "y": 0, "piece": "triangle_med"},
		{"x": 0, "y": 1, "piece": "triangle_small1"},
		{"x": 1, "y": 1, "piece": "square"},
		{"x": 2, "y": 1, "piece": "triangle_small2"},
		{"x": 3, "y": 1, "piece": "parallelogram"},
		{"x": 0, "y": 2, "piece": "triangle_small3"},
		{"x": 3, "y": 2, "piece": "triangle_small1"},
	]
	# Keep a stable home mapping; duplicate small-triangle homes are illustrative.
	var homes: Dictionary = {}
	for entry in layout:
		homes["%d,%d" % [int(entry["x"]), int(entry["y"])]] = String(entry["piece"])
	for y in range(3):
		for x in range(4):
			var key := "%d,%d" % [x, y]
			var btn := Button.new()
			btn.custom_minimum_size = ThemeManager.scaled_size(Vector2(64, 64))
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.focus_mode = Control.FOCUS_NONE
			btn.add_theme_font_size_override("font_size", ThemeManager.scaled(20))
			var placed_piece: String = String(_placed.get(key, ""))
			if placed_piece != "":
				var color := Color("#35B6D4")
				for piece in PIECES:
					if String(piece["id"]) == placed_piece:
						color = Color(String(piece["color"]))
				btn.text = "✓"
				btn.add_theme_stylebox_override("normal", _cell_style(color))
				btn.add_theme_color_override("font_color", ThemeManager.text_on_fill(ThemeManager.fill_for_white_text(color)))
			else:
				btn.text = "·"
				btn.add_theme_stylebox_override("normal", _cell_style(Color("#E8F4F8")))
				btn.add_theme_color_override("font_color", ThemeManager.ink_soft())
			var cell_key := key
			var home_piece: String = String(homes.get(key, ""))
			btn.pressed.connect(func() -> void: _on_home(cell_key, home_piece))
			_target_box.add_child(btn)


func _cell_style(bg: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = ThemeManager.fill_for_white_text(bg) if ThemeManager.high_contrast() else bg
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	style.border_color = bg.darkened(0.15)
	style.set_border_width_all(2)
	return style


func _on_home(cell_key: String, home_piece: String) -> void:
	if _placed.has(cell_key):
		return
	if _selected_piece == "":
		_status_label.text = "Pick a piece first."
		return
	if _selected_piece == home_piece:
		_placed[cell_key] = _selected_piece
		_selected_piece = ""
		AudioManager.play_place()
		_rebuild_pieces()
		_rebuild_target()
		if _placed.size() >= 7:
			_win()
		else:
			_status_label.text = "Home! %d of 7 pieces placed." % _placed.size()
	else:
		_mistakes += 1
		AudioManager.play_wrong()
		_status_label.text = "That piece does not live there. Mistake counted."


func _win() -> void:
	AudioManager.play_correct()
	finish_session(7, 7 + _mistakes, _hints_used, true, "tangram_studio")
	show_result_panel(_stack, "House complete! 🏠", [
		stars_for(_mistakes, _hints_used),
		"Every tangram piece found its home in the silhouette.",
	], "")
	var again := make_again_button("Play again", ThemeManager.dept_color("spatial"))
	_stack.add_child(again)
	var back_btn := ThemeManager.make_button("Back to training", Color("#E8EBF7"), ThemeManager.ink())
	back_btn.pressed.connect(func() -> void: back_pressed.emit())
	_stack.add_child(back_btn)
