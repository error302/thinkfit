class_name ChallengeScreen
extends Control
## Friend challenge codes (NEW). Create a code, or enter a friend's code.
## The same code rebuilds the same puzzle on another phone (offline).

signal back_pressed
signal open_game(game_id: String, dept_id: String, difficulty: int, seed_value: int)

var _code_label: Label
var _status: Label


func show_screen() -> void:
	for child in get_children():
		child.queue_free()
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	scroll.add_child(body)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	body.add_child(margin)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 12)
	margin.add_child(stack)

	var back := ThemeManager.make_button("Back", Color("#E8EBF7"), ThemeManager.ink())
	back.custom_minimum_size = ThemeManager.scaled_size(Vector2(104, 48))
	back.pressed.connect(func() -> void:
		AudioManager.play_click()
		back_pressed.emit()
	)
	stack.add_child(back)
	stack.add_child(ThemeManager.make_label("Friend Challenge", 26, ThemeManager.ink(), true))
	stack.add_child(ThemeManager.make_label("Send a code to a friend. Both of you solve the same puzzle, then compare scores.", 15, ThemeManager.ink_soft()))

	stack.add_child(ThemeManager.make_label("Make a code", 18, ThemeManager.ink(), true))
	var make_btn := ThemeManager.make_button("Make my code", ThemeManager.BRAND_BLUE)
	make_btn.pressed.connect(_on_make_code)
	stack.add_child(make_btn)
	_code_label = ThemeManager.make_label("", 16, ThemeManager.ink(), true)
	_code_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(_code_label)
	var copy_hint := ThemeManager.make_label("Write the code on paper or in a message, then send it.", 13, ThemeManager.ink_soft())
	stack.add_child(copy_hint)

	stack.add_child(ThemeManager.make_label("Solve a friend's code", 18, ThemeManager.ink(), true))
	var edit := LineEdit.new()
	edit.placeholder_text = "Paste code here, e.g. TF1-MATH_GRID-2-12345678-00000"
	edit.add_theme_font_size_override("font_size", ThemeManager.scaled(15))
	edit.add_theme_color_override("font_color", ThemeManager.ink())
	edit.add_theme_color_override("font_placeholder_color", ThemeManager.ink_soft())
	edit.custom_minimum_size = ThemeManager.scaled_size(Vector2(0, 48))
	stack.add_child(edit)
	var play_btn := ThemeManager.make_button("Play this puzzle", Color("#25B5A1"))
	play_btn.pressed.connect(func() -> void: _on_play_code(edit.text))
	stack.add_child(play_btn)
	_status = ThemeManager.make_label("", 15, ThemeManager.ink())
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(_status)


func _on_make_code() -> void:
	var seed := int(Time.get_ticks_msec() % 100000000)
	var diff := clampi(AppState.adaptive_level("arithmetic") - 1, 0, 6)
	var code := ChallengeCode.make_code("math_grid", diff, seed)
	_code_label.text = "Your code: " + code
	AppState.profile["challenges_created"] = int(AppState.profile.get("challenges_created", 0)) + 1
	AppState.unlock_achievement("copilot_creator")
	AppState.save()
	AudioManager.play_correct()


func _on_play_code(text: String) -> void:
	var parsed := ChallengeCode.parse_code(text)
	if parsed.is_empty():
		_status.text = "That code does not look right. Check the letters and numbers, then try again."
		AudioManager.play_wrong()
		return
	var game_id := String(parsed.get("game_id", "math_grid"))
	var dept := "arithmetic"
	if game_id != "math_grid":
		_status.text = "This build only supports Math Grid challenge codes."
		return
	AppState.profile["challenge_seed"] = int(parsed.get("seed", 0))
	AppState.profile["challenge_next"] = true
	AppState.profile["challenges_solved"] = int(AppState.profile.get("challenges_solved", 0)) + 1
	AppState.unlock_achievement("friend_match")
	AppState.save()
	AudioManager.play_correct()
	open_game.emit(game_id, dept, int(parsed.get("difficulty", 0)), int(parsed.get("seed", 0)))
