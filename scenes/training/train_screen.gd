class_name TrainScreen
extends Control

signal open_game(game_id: String, dept_id: String, difficulty: int)
signal open_department(dept_id: String)
signal start_workout
signal open_modes
signal open_print

const GAMES := {
	"arithmetic": [
		{"id": "math_grid", "name": "Math Grid", "desc": "Mathematical crossword — fill the grid so every row and column adds up.", "icon": "+−×"},
		{"id": "target_number", "name": "Target Number", "desc": "Combine the numbers to hit the target exactly.", "icon": "◎"},
		{"id": "number_patterns", "name": "Number Patterns", "desc": "Find the rule behind each sequence.", "icon": "…"},
		{"id": "equation_lab", "name": "Equation Lab", "desc": "Balance equations and rescue missing operators.", "icon": "="},
	],
	"memory": [
		{"id": "memory_grid", "name": "Memory Grid", "desc": "Memorise the highlighted squares, then rebuild the pattern.", "icon": "◧"},
		{"id": "sequence_master", "name": "Sequence Master", "desc": "Watch the sequence, then play it back in order.", "icon": "▶"},
		{"id": "memory_palace", "name": "Memory Palace", "desc": "Explore a room and answer questions about it.", "icon": "⌂"},
		{"id": "route_recall", "name": "Route Recall", "desc": "Memorise a route, then draw it from memory.", "icon": "↗"},
	],
	"logic": [
		{"id": "block_escape", "name": "Block Escape", "desc": "Slide the blocks to free the escape block.", "icon": "▦"},
		{"id": "tower_master", "name": "Tower Master", "desc": "Move the tower one disc at a time to the third peg.", "icon": "≡"},
		{"id": "logic_grid", "name": "Logic Grid", "desc": "Use the clues to match people, items and places.", "icon": "▤"},
		{"id": "resource_architect", "name": "Resource Architect", "desc": "Plan deliveries and routes under tight limits.", "icon": "⚙"},
	],
	"critical": [
		{"id": "detective_files", "name": "Detective Files", "desc": "Solve fictional cases from the evidence alone.", "icon": "🔎"},
		{"id": "logic_lab", "name": "Logic Lab", "desc": "Valid reasoning, fallacies and counterexamples.", "icon": "◎"},
		{"id": "evidence_inspector", "name": "Evidence Inspector", "desc": "Does the evidence support the claim?", "icon": "✓"},
		{"id": "decision_room", "name": "Decision Room", "desc": "Weigh trade-offs and choose with reasons.", "icon": "⚖"},
	],
	"focus": [
		{"id": "symbol_hunter", "name": "Symbol Hunter", "desc": "Find every target symbol hiding in the crowd.", "icon": "🎯"},
		{"id": "spot_change", "name": "Spot the Change", "desc": "Two scenes, one difference. Find it.", "icon": "👁"},
		{"id": "focus_switch", "name": "Focus Switch", "desc": "Follow the sorting rule — it will change without warning.", "icon": "⇄"},
		{"id": "signal_match", "name": "Signal Match", "desc": "Respond to the right signals, ignore the rest.", "icon": "●"},
	],
	"spatial": [
		{"id": "shape_rotation", "name": "Shape Rotation", "desc": "Which shape matches after rotation — not reflection?", "icon": "⟳"},
		{"id": "tangram_studio", "name": "Tangram Studio", "desc": "Arrange the pieces to complete the silhouette.", "icon": "◆"},
		{"id": "cube_challenge", "name": "Cube Challenge", "desc": "Read cube nets and folded cubes.", "icon": "⬢"},
		{"id": "path_designer", "name": "Path Designer", "desc": "Connect the dots under geometric rules.", "icon": "✦"},
	],
}


func show_screen() -> void:
	for child in get_children():
		child.queue_free()
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	scroll.add_child(body)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	body.add_child(margin)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 16)
	margin.add_child(stack)

	stack.add_child(ThemeManager.make_label("Train", 28, ThemeManager.ink(), true))
	stack.add_child(ThemeManager.make_label("Six departments. 24 games. Pick a workout or dive into a zone.", 15, ThemeManager.ink_soft()))

	var modes_btn := ThemeManager.make_button("Daily · Endless · Zen modes", Color("#25B5A1"))
	modes_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		open_modes.emit()
	)
	stack.add_child(modes_btn)
	var print_btn := ThemeManager.make_button("Printable puzzle packs", Color("#F5A447"))
	print_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		open_print.emit()
	)
	stack.add_child(print_btn)

	for dept_id in ["arithmetic", "memory", "logic", "critical", "focus", "spatial"]:
		stack.add_child(_department_section(dept_id))


func _department_section(dept_id: String) -> Control:
	var color := ThemeManager.dept_color(dept_id)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	var dot := ThemeManager.make_chip(ThemeManager.DEPARTMENT_ICONS.get(dept_id, "●"), color)
	header.add_child(dot)
	header.add_child(ThemeManager.make_label(ThemeManager.DEPARTMENT_NAMES.get(dept_id, dept_id), 19, ThemeManager.ink(), true))
	box.add_child(header)
	box.add_child(ThemeManager.make_label("Level %d · %s" % [AppState.adaptive_level(dept_id), _dept_blurb(dept_id)], 13, ThemeManager.ink_soft()))
	for game in GAMES.get(dept_id, []):
		box.add_child(_game_card(dept_id, game, color))
	return box


func _dept_blurb(dept_id: String) -> String:
	match dept_id:
		"arithmetic":
			return "Mathematical fluency"
		"memory":
			return "Recall and working memory"
		"logic":
			return "Planning and deduction"
		"critical":
			return "Evidence and reasoning"
		"focus":
			return "Observation and concentration"
		_:
			return "Geometry and visualisation"


func _game_card(dept_id: String, game: Dictionary, color: Color) -> Button:
	var button := Button.new()
	button.custom_minimum_size = ThemeManager.scaled_size(Vector2(0, 76))
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	var style := StyleBoxFlat.new()
	style.bg_color = Color.WHITE
	style.corner_radius_top_left = 18
	style.corner_radius_top_right = 18
	style.corner_radius_bottom_left = 18
	style.corner_radius_bottom_right = 18
	style.border_color = ThemeManager.line_color()
	style.set_border_width_all(1)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	button.add_theme_stylebox_override("normal", style)
	var hover := style.duplicate() as StyleBoxFlat
	hover.border_color = color
	hover.bg_color = color.lightened(0.92)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_color_override("font_color", ThemeManager.ink())
	button.add_theme_font_size_override("font_size", ThemeManager.scaled(16))
	button.text = "%s  %s\n%s" % [String(game.get("icon", "●")), String(game.get("name", "")), String(game.get("desc", ""))]
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var gid := String(game.get("id", ""))
	button.pressed.connect(func() -> void:
		AudioManager.play_click()
		open_game.emit(gid, dept_id, AppState.adaptive_level(dept_id) - 1)
	)
	return button
