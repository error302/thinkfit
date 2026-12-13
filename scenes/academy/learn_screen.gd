class_name LearnScreen
extends Control

signal open_game(game_id: String, dept_id: String, difficulty: int)
signal open_department(dept_id: String)
signal start_workout(difficulty: int)

const LESSONS := [
	{"title": "Addition strategies", "dept": "arithmetic", "body": "Split numbers into friendly parts. 27 + 48 = 27 + 50 − 2 = 75. Rounding up, then adjusting back, is faster than column addition for many sums.", "game": "math_grid"},
	{"title": "Multiplication shortcuts", "dept": "arithmetic", "body": "Break hard facts into easy ones: 7 × 14 = 7 × 10 + 7 × 4 = 98. Learn the times tables in patches — doubling, then trebling, then combining.", "game": "math_grid"},
	{"title": "Division as inverse multiplication", "dept": "arithmetic", "body": "If 6 × 7 = 42, then 42 ÷ 6 = 7. Every division fact is a multiplication fact read backwards. Check divisions by multiplying.", "game": "target_number"},
	{"title": "Fractions and equivalence", "dept": "arithmetic", "body": "1/2, 2/4 and 5/10 are the same value: multiply top and bottom by the same number. Compare fractions with a common denominator or by size.", "game": "equation_lab"},
	{"title": "Percentages", "dept": "arithmetic", "body": "Percent means per hundred. 15% of 200 = 0.15 × 200 = 30. Find 10% by dividing by 10, 5% by halving, then add.", "game": "equation_lab"},
	{"title": "Order of operations", "dept": "arithmetic", "body": "Brackets first, then powers, then × and ÷ from left to right, then + and −. 2 + 3 × 4 = 14, not 20, because × comes before +.", "game": "math_grid"},
	{"title": "Recognising patterns", "dept": "arithmetic", "body": "Look at differences first: 3, 7, 11, 15 goes up by 4 each time. If differences change, look at the differences of the differences (squares, triangles).", "game": "number_patterns"},
	{"title": "Evaluating evidence", "dept": "critical", "body": "A claim needs evidence that actually supports it. Ask: is the source reliable? Is the sample big enough? Could something else explain the result?", "game": "evidence_inspector"},
	{"title": "Correlation is not causation", "dept": "critical", "body": "Ice-cream sales and sunburn rise together — but ice cream does not cause sunburn. Both rise because summer arrives. Look for the hidden third cause.", "game": "logic_lab"},
	{"title": "Assumptions and conclusions", "dept": "critical", "body": "Every argument hides assumptions. 'He owns a red car, so he must speed' assumes red-car owners speed at higher rates. Name the assumption before you judge the conclusion.", "game": "detective_files"},
	{"title": "Rotation vs reflection", "dept": "spatial", "body": "Turning a shape in the plane keeps its handedness. Flipping it (mirror image) reverses it. A rotated 'b' is never a flipped 'b' — check the order of features around the shape.", "game": "shape_rotation"},
	{"title": "Spaced review", "dept": "memory", "body": "Short reviews spread over days beat one long cram. Think Fit brings back skills you found hard, at the right moment, inside your daily workout.", "game": "memory_grid"},
]


func show_screen() -> void:
	for child in get_children():
		child.queue_free()
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	scroll.add_child(body)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	body.add_child(margin)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 14)
	margin.add_child(stack)

	stack.add_child(ThemeManager.make_label("Learn", 28, ThemeManager.INK, true))
	stack.add_child(ThemeManager.make_label("Short lessons, then practice. Explanations are always free.", 15, ThemeManager.INK_SOFT))

	for lesson in LESSONS:
		stack.add_child(_lesson_card(lesson))


func _lesson_card(lesson: Dictionary) -> Control:
	var dept_id := String(lesson.get("dept", "arithmetic"))
	var color := ThemeManager.dept_color(dept_id)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", ThemeManager.card_style())
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(ThemeManager.make_chip(ThemeManager.DEPARTMENT_NAMES.get(dept_id, dept_id), color))
	box.add_child(head)
	box.add_child(ThemeManager.make_label(String(lesson.get("title", "")), 18, ThemeManager.INK, true))
	var text := ThemeManager.make_label(String(lesson.get("body", "")), 15, ThemeManager.INK)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(text)
	var game_id := String(lesson.get("game", "math_grid"))
	var practice := ThemeManager.make_button("Practice now", color)
	practice.pressed.connect(func() -> void:
		AudioManager.play_click()
		open_game.emit(game_id, dept_id, AppState.adaptive_level(dept_id) - 1)
	)
	box.add_child(practice)
	return panel
