class_name SequenceMasterScreen
extends GameScreenBase

const PAD_DEFS := [
	{"label": "▲", "name": "Triangle", "color": "#4385F5"},
	{"label": "●", "name": "Circle", "color": "#F5A447"},
	{"label": "◆", "name": "Diamond", "color": "#9464E8"},
	{"label": "■", "name": "Square", "color": "#25B5A1"},
]

var _sequence: Array = []
var _player_index := 0
var _mistakes := 0
var _hints_used := 0
var _stack: VBoxContainer
var _status_label: Label
var _pad_buttons: Array = []
var _accepting := false


func build_ui() -> void:
	_stack = make_header("Sequence Master", "Watch the pattern, then play it back in order")
	_mistakes = 0
	_hints_used = 0
	_player_index = 0
	_accepting = false
	_status_label = ThemeManager.make_label("Get ready…", 17, ThemeManager.ink(), true)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stack.add_child(_status_label)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_stack.add_child(grid)
	_pad_buttons.clear()
	for i in range(4):
		var btn := Button.new()
		btn.text = "%s\n%s" % [PAD_DEFS[i]["label"], PAD_DEFS[i]["name"]]
		btn.custom_minimum_size = ThemeManager.scaled_size(Vector2(0, 120))
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", ThemeManager.scaled(22))
		btn.focus_mode = Control.FOCUS_NONE
		_style_pad(btn, i, false)
		var idx := i
		btn.pressed.connect(func() -> void: _on_pad(idx))
		grid.add_child(btn)
		_pad_buttons.append(btn)

	var hint_btn := ThemeManager.make_button("Hint — replay sequence", Color("#E8EBF7"), ThemeManager.ink())
	hint_btn.pressed.connect(func() -> void:
		if _accepting:
			_hints_used += 1
			_play_sequence()
	)
	_stack.add_child(hint_btn)

	_new_sequence()


func _style_pad(btn: Button, index: int, lit: bool) -> void:
	var base_color := Color(PAD_DEFS[index]["color"])
	var style := StyleBoxFlat.new()
	style.bg_color = (base_color.lightened(0.45) if not lit else ThemeManager.fill_for_white_text(base_color))
	style.corner_radius_top_left = 20
	style.corner_radius_top_right = 20
	style.corner_radius_bottom_left = 20
	style.corner_radius_bottom_right = 20
	style.border_color = base_color.darkened(0.1)
	style.set_border_width_all(3)
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_stylebox_override("hover", style)
	btn.add_theme_stylebox_override("pressed", style)
	btn.add_theme_color_override("font_color", ThemeManager.text_color(Color.WHITE) if lit else ThemeManager.ink())


func _new_sequence() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Time.get_ticks_msec() % 100000000) + difficulty * 41
	var length := 3 + difficulty
	_sequence.clear()
	for _i in range(length):
		_sequence.append(rng.randi_range(0, 3))
	_player_index = 0
	_play_sequence()


func _play_sequence() -> void:
	_accepting = false
	_status_label.text = "Watch…"
	for i in range(_sequence.size()):
		var idx := int(_sequence[i])
		var delay := 0.55 + float(i) * 0.65
		get_tree().create_timer(delay).timeout.connect(func() -> void:
			if is_instance_valid(_pad_buttons[idx]):
				_flash_pad(idx)
		)
	get_tree().create_timer(0.55 + float(_sequence.size()) * 0.65 + 0.3).timeout.connect(func() -> void:
		if is_instance_valid(_status_label):
			_accepting = true
			_player_index = 0
			_status_label.text = "Your turn — %d steps" % _sequence.size()
	)


func _flash_pad(index: int) -> void:
	_style_pad(_pad_buttons[index], index, true)
	AudioManager.play_place()
	get_tree().create_timer(0.38).timeout.connect(func() -> void:
		if is_instance_valid(_pad_buttons[index]):
			_style_pad(_pad_buttons[index], index, false)
	)


func _on_pad(index: int) -> void:
	_flash_pad(index)
	if not _accepting:
		return
	var expected: int = _sequence[_player_index]
	if index == expected:
		_player_index += 1
		_status_label.text = "Right! %d/%d" % [_player_index, _sequence.size()]
		if _player_index >= _sequence.size():
			_accepting = false
			AudioManager.play_correct()
			finish_session(_sequence.size(), _sequence.size() + _mistakes, _hints_used, true, "sequence_master")
			show_result_panel(_stack, "Sequence complete! 🎵", [
				stars_for(_mistakes, _hints_used),
				"You reproduced a %d-step sequence." % _sequence.size(),
			], "")
			var again := make_again_button("Play again", ThemeManager.dept_color("memory"))
			_stack.add_child(again)
	else:
		_mistakes += 1
		AudioManager.play_wrong()
		_accepting = false
		_status_label.text = "That was step %d of %d — wrong pad. Watch again." % [_player_index + 1, _sequence.size()]
		await get_tree().create_timer(0.9).timeout
		_player_index = 0
		_play_sequence()
