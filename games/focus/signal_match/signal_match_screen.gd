class_name SignalMatchScreen
extends GameScreenBase

const SIGNALS := ["🔴", "🟢", "🔵", "🟡"]
const SHAPES := ["●", "▲", "■", "◆"]

var _score := 0
var _missed := 0
var _false_alarms := 0
var _hints_used := 0
var _round := 0
var _target_rounds := 12
var _waiting := false
var _current_is_target := false
var _stack: VBoxContainer
var _status_label: Label
var _signal_label: Label


func build_ui() -> void:
	_stack = make_header("Signal Match", "Tap RESPOND only when the shape is a circle. Ignore everything else")
	_score = 0
	_missed = 0
	_false_alarms = 0
	_hints_used = 0
	_round = 0
	_target_rounds = 10 + difficulty * 2
	_signal_label = ThemeManager.make_label("", 90, ThemeManager.INK)
	_signal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stack.add_child(_signal_label)
	_status_label = ThemeManager.make_label("Watch the centre…", 17, ThemeManager.INK, true)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stack.add_child(_status_label)
	var respond := ThemeManager.make_button("RESPOND", ThemeManager.dept_color("focus"), Color.WHITE, 24)
	respond.custom_minimum_size = Vector2(0, 76)
	respond.pressed.connect(_on_respond)
	_stack.add_child(respond)
	var ignore := ThemeManager.make_button("Wait (ignore)", Color("#E8EBF7"), ThemeManager.INK)
	ignore.custom_minimum_size = Vector2(0, 56)
	ignore.pressed.connect(_on_ignore)
	_stack.add_child(ignore)
	_next_signal()


func _next_signal() -> void:
	_round += 1
	if _round > _target_rounds:
		_win()
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Time.get_ticks_msec() % 100000000) + _round * 104729 + difficulty * 7
	_current_is_target = rng.randf() < 0.4
	var shape_idx := 0 if _current_is_target else rng.randi_range(1, SHAPES.size() - 1)
	var color: String = String(SIGNALS[rng.randi_range(0, SIGNALS.size() - 1)])
	# Show shape glyph coloured by tinting via font colour approximation.
	_signal_label.text = SHAPES[shape_idx] + color
	_signal_label.text = SHAPES[shape_idx]
	_signal_label.add_theme_color_override("font_color", ThemeManager.INK)
	_status_label.text = "Round %d/%d — circle? Tap RESPOND fast." % [_round, _target_rounds]
	_waiting = true
	var timeout := maxf(1.1, 2.0 - float(difficulty) * 0.12)
	await get_tree().create_timer(timeout).timeout
	if not is_instance_valid(_signal_label):
		return
	if _waiting:
		_waiting = false
		if _current_is_target:
			_missed += 1
			_status_label.text = "Too slow — that was a circle. Missed."
			AudioManager.play_wrong()
		_next_signal()


func _on_respond() -> void:
	if not _waiting:
		return
	_waiting = false
	if _current_is_target:
		_score += 1
		AudioManager.play_place()
		_status_label.text = "Correct response!"
	else:
		_false_alarms += 1
		AudioManager.play_wrong()
		_status_label.text = "False alarm — that was not a circle."
	_next_signal()


func _on_ignore() -> void:
	if not _waiting:
		return
	_waiting = false
	if _current_is_target:
		_missed += 1
		_status_label.text = "Missed — that was a circle."
		AudioManager.play_wrong()
	else:
		_score += 1
		AudioManager.play_place()
		_status_label.text = "Correctly ignored."
	_next_signal()


func _win() -> void:
	AudioManager.play_correct()
	finish_session(_score, _score + _missed + _false_alarms, _hints_used, true, "signal_match")
	show_result_panel(_stack, "Signals mastered! ●", [
		"Hits + correct ignores: %d · Missed targets: %d · False alarms: %d" % [_score, _missed, _false_alarms],
		stars_for(_missed + _false_alarms, _hints_used),
	], "")
	var again := ThemeManager.make_button("Play again", ThemeManager.dept_color("focus"))
	again.pressed.connect(func() -> void: start_game(department_id, difficulty))
	_stack.add_child(again)
	var back_btn := ThemeManager.make_button("Back to training", Color("#E8EBF7"), ThemeManager.INK)
	back_btn.pressed.connect(func() -> void: back_pressed.emit())
	_stack.add_child(back_btn)
