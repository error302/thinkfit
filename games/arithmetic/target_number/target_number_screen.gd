class_name TargetNumberScreen
extends GameScreenBase

var _numbers: Array = []
var _target := 0
var _expression: Array = []  # tokens: numbers as int, ops as String
var _mistakes := 0
var _hints_used := 0
var _attempts := 0
var _stack: VBoxContainer
var _expr_label: Label
var _status_label: Label
var _num_box: HBoxContainer


func build_ui() -> void:
	_stack = make_header("Target Number", "Use each number once. Reach the target exactly")
	_numbers = _deal()
	_target = _choose_target()
	_expression.clear()
	_mistakes = 0
	_hints_used = 0
	_attempts = 0

	_stack.add_child(ThemeManager.make_label("Your numbers:", 15, ThemeManager.INK_SOFT, true))
	_num_box = HBoxContainer.new()
	_num_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_num_box.add_theme_constant_override("separation", 10)
	_stack.add_child(_num_box)

	_stack.add_child(ThemeManager.make_label("Target: %d" % _target, 26, ThemeManager.INK, true))
	_expr_label = ThemeManager.make_label("Expression: —", 20, ThemeManager.BRAND_BLUE, true)
	_expr_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stack.add_child(_expr_label)
	_rebuild_numbers()
	_status_label = ThemeManager.make_label("Tap numbers and operators. Parentheses are applied automatically left to right — use (+ − × ÷) around each step.", 14, ThemeManager.INK_SOFT)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stack.add_child(_status_label)

	var ops := HBoxContainer.new()
	ops.alignment = BoxContainer.ALIGNMENT_CENTER
	ops.add_theme_constant_override("separation", 8)
	for op in ["+", "−", "×", "÷"]:
		var b := ThemeManager.make_button(op, Color("#E8EBF7"), ThemeManager.INK, 20)
		b.custom_minimum_size = Vector2(62, 54)
		var op_value: String = String(op)
		b.pressed.connect(func() -> void: _add_token(op_value))
		ops.add_child(b)
	_stack.add_child(ops)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var undo := ThemeManager.make_button("Undo", Color("#E8EBF7"), ThemeManager.INK)
	undo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	undo.pressed.connect(func() -> void:
		if not _expression.is_empty():
			_expression.pop_back()
			AudioManager.play_remove()
			_rebuild_numbers()
	)
	row.add_child(undo)
	var clear_btn := ThemeManager.make_button("Clear", Color("#E8EBF7"), ThemeManager.INK)
	clear_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clear_btn.pressed.connect(func() -> void:
		_expression.clear()
		AudioManager.play_remove()
		_rebuild_numbers()
	)
	row.add_child(clear_btn)
	var hint_btn := ThemeManager.make_button("Hint", ThemeManager.dept_color("arithmetic"))
	hint_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_btn.pressed.connect(_on_hint)
	row.add_child(hint_btn)
	var check_btn := ThemeManager.make_button("Check", Color("#25B5A1"))
	check_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	check_btn.pressed.connect(_on_check)
	row.add_child(check_btn)
	_stack.add_child(row)


func _deal() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Time.get_ticks_msec() % 100000000) + difficulty * 131
	var count := 4 + mini(difficulty, 2)
	var pool: Array = []
	for _i in range(count):
		pool.append(rng.randi_range(2, 9 + difficulty * 2))
	return pool


func _choose_target() -> int:
	# Build a reachable target by combining the dealt numbers in order.
	var value := int(_numbers[0])
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Time.get_ticks_msec() % 100000) + 77
	for i in range(1, _numbers.size()):
		var n := int(_numbers[i])
		var ops := ["+", "−", "×"]
		if n != 0 and value % n == 0:
			ops.append("÷")
		var op: String = ops[rng.randi_range(0, ops.size() - 1)]
		match op:
			"+":
				value = value + n
			"−":
				value = value - n
			"×":
				value = value * n
			"÷":
				value = value / n
		if absi(value) > 500:
			value = clampi(value, -500, 500)
	return value


func _rebuild_numbers() -> void:
	for child in _num_box.get_children():
		child.queue_free()
	var used: Dictionary = {}
	for token in _expression:
		if token is int:
			used[token] = int(used.get(token, 0)) + 1
	var seen: Dictionary = used.duplicate()
	for n in _numbers:
		var value := int(n)
		var remaining := int(_numbers.count(value)) - int(seen.get(value, 0))
		var btn := ThemeManager.make_button(str(value), ThemeManager.BRAND_BLUE if remaining > 0 else Color("#C9CFE8"), Color.WHITE if remaining > 0 else ThemeManager.INK_SOFT, 20)
		btn.custom_minimum_size = Vector2(60, 56)
		btn.disabled = remaining <= 0
		btn.name = str(value)
		var v := value
		btn.pressed.connect(func() -> void: _add_token(v))
		_num_box.add_child(btn)
	_update_expr_label()


func _add_token(token: Variant) -> void:
	if token is String:
		if _expression.is_empty() or _expression.back() is String:
			return
		_expression.append(token)
	else:
		if not _expression.is_empty() and _expression.back() is int:
			return
		_expression.append(token)
	AudioManager.play_click()
	_rebuild_numbers()


func _update_expr_label() -> void:
	if not is_instance_valid(_expr_label):
		return
	if _expression.is_empty():
		_expr_label.text = "Expression: —"
		return
	var parts: Array = []
	for token in _expression:
		parts.append(str(token))
	_expr_label.text = "Expression: " + " ".join(parts)


func _evaluate() -> Array:
	# Evaluate strictly left-to-right as the instructions state (no precedence),
	# so the player controls grouping by stepping. Returns [value] or [].
	if _expression.size() < 3 or _expression.size() % 2 == 0:
		return []
	for i in range(_expression.size()):
		if i % 2 == 0 and not (_expression[i] is int):
			return []
		if i % 2 == 1 and not (_expression[i] is String):
			return []
	var value := int(_expression[0])
	for i in range(1, _expression.size(), 2):
		var op := String(_expression[i])
		var n := int(_expression[i + 1])
		match op:
			"+":
				value = value + n
			"−":
				value = value - n
			"×":
				value = value * n
			"÷":
				if n == 0 or value % n != 0:
					return []
				value = value / n
	return [value]


func _on_check() -> void:
	_attempts += 1
	var result := _evaluate()
	if result.is_empty():
		_mistakes += 1
		AudioManager.play_wrong()
		_status_label.text = "That expression is not finished or not exact (division must leave no remainder). Mistake counted."
		return
	var value: int = result[0]
	if value == _target:
		AudioManager.play_correct()
		var used_count := 0
		for token in _expression:
			if token is int:
				used_count += 1
		var correct := used_count
		finish_session(correct, maxi(correct + _mistakes, correct), _hints_used, true, "target_number")
		show_result_panel(_stack, "Target hit! 🎯", [
			stars_for(_mistakes, _hints_used),
			"You used %d of %d numbers to make %d." % [used_count, _numbers.size(), _target],
		], "")
		var again := ThemeManager.make_button("Play again", ThemeManager.dept_color("arithmetic"))
		again.pressed.connect(func() -> void: start_game(department_id, difficulty))
		_stack.add_child(again)
	else:
		_mistakes += 1
		AudioManager.play_wrong()
		_status_label.text = "That makes %d, not %d. %s" % [value, _target, "You are %d away." % absi(value - _target)]


func _on_hint() -> void:
	_hints_used += 1
	AudioManager.play_click()
	_status_label.text = "Hint: work backwards from %d. Which two numbers combine to a piece of the target? Try building one step at a time and check intermediate totals." % _target
