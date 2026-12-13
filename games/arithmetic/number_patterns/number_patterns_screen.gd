class_name NumberPatternsScreen
extends GameScreenBase

var _sequence: Array = []
var _answer := 0
var _rule_text := ""
var _mistakes := 0
var _hints_used := 0
var _stack: VBoxContainer
var _status_label: Label
var _answer_edit: LineEdit
var _options_box: VBoxContainer


func build_ui() -> void:
	_stack = make_header("Number Patterns", "Find the next two numbers in each sequence")
	_mistakes = 0
	_hints_used = 0
	_new_question()

	_status_label = ThemeManager.make_label("", 15, ThemeManager.ink())
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stack.add_child(_status_label)

	_stack.add_child(ThemeManager.make_label("Next number:", 15, ThemeManager.ink_soft(), true))
	_answer_edit = LineEdit.new()
	_answer_edit.placeholder_text = "Type your answer"
	_answer_edit.custom_minimum_size = ThemeManager.scaled_size(Vector2(0, 52))
	_answer_edit.add_theme_font_size_override("font_size", ThemeManager.scaled(20))
	_answer_edit.add_theme_color_override("font_color", ThemeManager.ink())
	_answer_edit.add_theme_color_override("font_placeholder_color", ThemeManager.ink_soft())
	_stack.add_child(_answer_edit)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var hint_btn := ThemeManager.make_button("Hint", ThemeManager.dept_color("arithmetic"))
	hint_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_btn.pressed.connect(_on_hint)
	row.add_child(hint_btn)
	var check_btn := ThemeManager.make_button("Check", Color("#25B5A1"))
	check_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	check_btn.pressed.connect(_on_check)
	row.add_child(check_btn)
	_stack.add_child(row)


func _new_question() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Time.get_ticks_msec() % 100000000) + difficulty * 977 + int(_sequence.size())
	var kind := rng.randi_range(0, 4)
	_sequence = []
	match kind:
		0:
			var start := rng.randi_range(1, 20)
			var step := rng.randi_range(2, 9)
			for i in range(5):
				_sequence.append(start + step * i)
			_answer = start + step * 5
			_rule_text = "Each term increases by %d: %d, %d, %d…" % [step, start + step * 5 - step, start + step * 5, start + step * 5 + step]
		1:
			var start := rng.randi_range(2, 5)
			var ratio := rng.randi_range(2, 3)
			var value := start
			for _i in range(5):
				_sequence.append(value)
				value *= ratio
			_answer = value
			_rule_text = "Each term multiplies by %d." % ratio
		2:
			var start := rng.randi_range(1, 5)
			for i in range(5):
				_sequence.append(start + i * i)
			_answer = start + 25
			_rule_text = "Square numbers added to %d: 1², 2², 3²…" % start
		3:
			var a := rng.randi_range(1, 9)
			var b := rng.randi_range(1, 9)
			for _i in range(5):
				_sequence.append(a)
				var next := a + b
				a = b
				b = next
			_answer = a + b
			_rule_text = "Each term is the sum of the two before it."
		_:
			var start := rng.randi_range(2, 30)
			var step := rng.randi_range(3, 12)
			for i in range(5):
				_sequence.append(start + step * i)
			_answer = start - step
			_rule_text = "Each term decreases by %d going backwards from the first shown — read right to left." % step
			# For the descending kind, present descending sequence and ask for the next (smaller) term.
			_sequence.reverse()
			_answer = _sequence.back() - step
	var display: Array = []
	for n in _sequence:
		display.append(str(n))
	var label := ThemeManager.make_label("Sequence: " + ",  ".join(display) + ",  ?", 26, ThemeManager.ink(), true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if is_instance_valid(_stack):
		_stack.add_child(label)


func _on_hint() -> void:
	_hints_used += 1
	AudioManager.play_click()
	if is_instance_valid(_status_label):
		_status_label.text = "Hint: look at the differences between neighbouring terms first. " + _rule_text


func _on_check() -> void:
	var text := _answer_edit.text.strip_edges() if is_instance_valid(_answer_edit) else ""
	if text == "":
		if is_instance_valid(_status_label):
			_status_label.text = "Type a number first."
		return
	var value := int(text)
	if value == _answer:
		AudioManager.play_correct()
		finish_session(1, 1 + _mistakes, _hints_used, true, "number_patterns")
		show_result_panel(_stack, "Sequence cracked! 🔢", [
			stars_for(_mistakes, _hints_used),
			"Rule: " + _rule_text,
			"The next number is %d." % _answer,
		], "")
		var again := make_again_button("Next sequence", ThemeManager.dept_color("arithmetic"))
		_stack.add_child(again)
	else:
		_mistakes += 1
		AudioManager.play_wrong()
		if is_instance_valid(_status_label):
			_status_label.text = "Not quite — the next number is not %d. Check the differences again. Mistake counted." % value
