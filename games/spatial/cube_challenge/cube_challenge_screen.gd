class_name CubeChallengeScreen
extends GameScreenBase

const QUESTIONS := [
	{
		"q": "A cube net is a cross: centre square with one square attached on each of its four sides, plus one attached to the top square. When folded, which face is opposite the centre?",
		"choices": ["The square attached to the top of the cross", "The square opposite the centre in the cross row (none — the cross has no opposite pair there)", "Undo: net folds flat"],
		"answer": 0,
		"why": "In a cross net, the flaps fold up to meet; the extra square attached beyond one flap becomes opposite the centre face. Visualise the centre as the base: four flaps form the sides, and the fifth square caps the top — opposite the base.",
	},
	{
		"q": "A die shows 3 on top and 5 in front. The face opposite 3 is 4. Which face is at the back?",
		"choices": ["Cannot be determined from this information alone", "5", "3"],
		"answer": 0,
		"why": "Opposite pairs must be known. Knowing only that 4 is opposite 3 tells us nothing certain about which numbered face sits behind 5 — it could be any face except 5's known opposite (which we are not given). Insufficient information is a valid, honest answer.",
	},
	{
		"q": "You fold a net where a red face and a blue face share an edge in the net and end up adjacent on the cube. After folding, can red be opposite blue?",
		"choices": ["Yes, always", "No — faces sharing an edge in the net fold to adjacent faces", "Only if the net is a straight row of six"],
		"answer": 1,
		"why": "Faces joined by an edge stay joined after folding — they must be adjacent on the cube, never opposite. Useful first check for any net question.",
	},
]

var _mistakes := 0
var _hints_used := 0
var _stack: VBoxContainer
var _status_label: Label


func build_ui() -> void:
	_stack = make_header("Cube Challenge", "Nets, folds and opposite faces")
	_mistakes = 0
	_hints_used = 0
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Time.get_ticks_msec() % 100000000) + difficulty * 71
	var q: Dictionary = QUESTIONS[rng.randi_range(0, QUESTIONS.size() - 1)]
	var prompt := ThemeManager.make_label(String(q["q"]), 18, ThemeManager.INK, true)
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stack.add_child(prompt)
	_status_label = ThemeManager.make_label("", 15, ThemeManager.INK)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stack.add_child(_status_label)
	var choices: Array = q["choices"]
	for i in range(choices.size()):
		var btn := ThemeManager.make_button(String(choices[i]), ThemeManager.dept_color("spatial"))
		btn.custom_minimum_size = Vector2(0, 58)
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var idx := i
		btn.pressed.connect(func() -> void: _on_choice(idx, q))
		_stack.add_child(btn)
	var hint := ThemeManager.make_button("Hint", Color("#E8EBF7"), ThemeManager.INK)
	hint.pressed.connect(func() -> void:
		_hints_used += 1
		_status_label.text = "Hint: pick the centre face as your base. Flaps around it become the sides; the square beyond a flap becomes the top — opposite the base."
	)
	_stack.add_child(hint)


func _on_choice(idx: int, q: Dictionary) -> void:
	if idx == int(q.get("answer", 0)):
		AudioManager.play_correct()
		finish_session(1, 1 + _mistakes, _hints_used, true, "cube_challenge")
		show_result_panel(_stack, "Folded correctly! ⬢", [
			stars_for(_mistakes, _hints_used),
			String(q.get("why", "")),
		], "")
		var again := ThemeManager.make_button("Next question", ThemeManager.dept_color("spatial"))
		again.pressed.connect(func() -> void: start_game(department_id, difficulty))
		_stack.add_child(again)
		var back_btn := ThemeManager.make_button("Back to training", Color("#E8EBF7"), ThemeManager.INK)
		back_btn.pressed.connect(func() -> void: back_pressed.emit())
		_stack.add_child(back_btn)
	else:
		_mistakes += 1
		AudioManager.play_wrong()
		_status_label.text = "Not quite — fold it mentally step by step. Mistake counted."
