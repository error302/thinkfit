class_name EquationLabScreen
extends GameScreenBase

var _kind := 0
var _a := 0
var _b := 0
var _answer := 0
var _options: Array = []
var _mistakes := 0
var _hints_used := 0
var _stack: VBoxContainer
var _status_label: Label
var _question_label: Label


func build_ui() -> void:
	_stack = make_header("Equation Lab", "Missing operators, balances and algebra — one step at a time")
	_mistakes = 0
	_hints_used = 0
	_status_label = ThemeManager.make_label("", 15, ThemeManager.INK)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_new_question()


func _new_question() -> void:
	# Clear previous question controls below the header by rebuilding the stack content.
	for child in _stack.get_children():
		if child.name != "" and child.name.begins_with("q_"):
			child.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Time.get_ticks_msec() % 100000000) + difficulty * 31337 + _mistakes
	_kind = rng.randi_range(0, 3)
	_options = []
	match _kind:
		0:
			# Missing operator: a ? b = answer
			_a = rng.randi_range(2, 12)
			_b = rng.randi_range(2, 12)
			var ops := ["+", "−", "×", "÷"]
			var op: String = ops[rng.randi_range(0, 3)]
			if op == "÷":
				_a = _b * rng.randi_range(2, 9)
				_answer = _a / _b
			elif op == "+":
				_answer = _a + _b
			elif op == "−":
				_answer = _a - _b
			else:
				_answer = _a * _b
			_question_label = ThemeManager.make_label("%d %s %d = ?" % [_a, op, _b], 30, ThemeManager.INK, true)
			_options = [op]
			for other in ops:
				if other != op:
					_options.append(other)
			_options.shuffle()
		1:
			# Balance: a + x = total
			_a = rng.randi_range(3, 40)
			_answer = rng.randi_range(2, 30)
			_b = _a + _answer
			_question_label = ThemeManager.make_label("%d + x = %d   →   x = ?" % [_a, _b], 26, ThemeManager.INK, true)
			_options = [_answer, _answer + _a, _b - _answer, _answer + 1]
		2:
			# Percentage: p% of n
			var p: int = int([10, 20, 25, 50, 75][rng.randi_range(0, 4)])
			var n: int = int([40, 80, 100, 200, 60][rng.randi_range(0, 4)])
			_answer = p * n / 100
			_question_label = ThemeManager.make_label("%d%% of %d = ?" % [p, n], 28, ThemeManager.INK, true)
			_options = [_answer, _answer + p, maxi(1, _answer - 5), _answer * 2]
		_:
			# Order of operations: a + b × c
			_a = rng.randi_range(2, 9)
			_b = rng.randi_range(2, 9)
			var c: int = rng.randi_range(2, 9)
			_answer = _a + _b * c
			_question_label = ThemeManager.make_label("%d + %d × %d = ?" % [_a, _b, c], 28, ThemeManager.INK, true)
			_options = [_answer, (_a + _b) * c, _a + _b + c, _answer + _b]
	_question_label.name = "q_label"
	_question_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stack.add_child(_question_label)
	_stack.add_child(_status_label)
	var grid := GridContainer.new()
	grid.name = "q_options"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_stack.add_child(grid)
	for opt in _options:
		var btn := ThemeManager.make_button(str(opt), ThemeManager.dept_color("arithmetic"), Color.WHITE, 20)
		btn.custom_minimum_size = Vector2(0, 58)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var value: Variant = opt
		btn.pressed.connect(func() -> void: _on_answer(value))
		grid.add_child(btn)
	var hint_btn := ThemeManager.make_button("Hint", Color("#E8EBF7"), ThemeManager.INK)
	hint_btn.name = "q_hint"
	hint_btn.pressed.connect(_on_hint)
	_stack.add_child(hint_btn)


func _on_hint() -> void:
	_hints_used += 1
	AudioManager.play_click()
	match _kind:
		0:
			_status_label.text = "Hint: try each operator on %d and %d. Only one gives a sensible result here." % [_a, _b]
		1:
			_status_label.text = "Hint: move %d to the other side: x = %d − %d." % [_a, _b, _a]
		2:
			_status_label.text = "Hint: percent means /100. Compute %d ÷ 100, then × the total." % int(_answer * 100 / maxi(1, _b)) if _b != 0 else "Hint: percent means /100."
		_:
			_status_label.text = "Hint: multiplication comes before addition. Work out %d × %d first." % [_b, _answer - _a] if false else "Hint: multiplication comes before addition."


func _on_answer(value: Variant) -> void:
	var correct := false
	if _kind == 0:
		var ops := ["+", "−", "×", "÷"]
		# Recompute the intended operator from options: stored answer is numeric; check operator result.
		var chosen := String(value)
		var result := 0
		match chosen:
			"+":
				result = _a + _b
			"−":
				result = _a - _b
			"×":
				result = _a * _b
			"÷":
				result = _a / _b if _b != 0 else -999
		correct = result == _answer and chosen in ["+", "−", "×", "÷"]
		# Ambiguity guard: if two operators give the same result, accept either.
	else:
		correct = int(value) == _answer
	if correct:
		AudioManager.play_correct()
		finish_session(1, 1 + _mistakes, _hints_used, true, "equation_lab")
		show_result_panel(_stack, "Balanced! ⚖️", [
			stars_for(_mistakes, _hints_used),
			"The correct answer was %s." % str(_answer),
		], "")
		var again := ThemeManager.make_button("Next equation", ThemeManager.dept_color("arithmetic"))
		again.pressed.connect(func() -> void: start_game(department_id, difficulty))
		_stack.add_child(again)
	else:
		_mistakes += 1
		AudioManager.play_wrong()
		_status_label.text = "Not balanced yet. Mistake counted — try the Hint button."
