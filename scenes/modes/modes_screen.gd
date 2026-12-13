class_name ModesScreen
extends Control
## Game modes (spec section 15): Daily Puzzle, Endless Challenge, Zen Mode.
## All three reuse the existing games. Daily Puzzle is seeded by date,
## Endless raises difficulty each level, Zen removes the timer pressure.

signal back_pressed
signal open_game(game_id: String, dept_id: String, difficulty: int)
signal open_notebook
signal open_challenge

var _dept := "arithmetic"
var _game_id := "math_grid"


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
	stack.add_child(ThemeManager.make_label("Modes", 26, ThemeManager.ink(), true))
	stack.add_child(ThemeManager.make_label("Daily Puzzle, Endless Challenge and Zen Mode.", 15, ThemeManager.ink_soft()))

	stack.add_child(_mode_card("Daily Puzzle", "One seeded puzzle for today — the same for everyone who opens the app today.", ThemeManager.BRAND_BLUE, func() -> void:
		var seed := ChallengeCode.daily_seed(Time.get_date_string_from_system(), "daily")
		AppState.profile["daily_puzzle_seed"] = seed
		AppState.profile["forced_seed"] = seed
		AppState.profile["daily_puzzle_next"] = true
		AppState.save()
		open_game.emit("math_grid", "arithmetic", clampi(AppState.adaptive_level("arithmetic"), 0, 6))
	))
	stack.add_child(_mode_card("Endless Challenge", "Clear a puzzle to climb. Difficulty rises each level. Best: %d levels." % int(AppState.profile.get("endless_best", 0)), Color("#F5A447"), func() -> void:
		var level := int(AppState.profile.get("endless_level", 1))
		AppState.profile["endless_level"] = maxi(level, 1)
		AppState.profile["endless_next"] = true
		AppState.save()
		open_game.emit("math_grid", "arithmetic", clampi(level - 1, 0, 6))
	))
	stack.add_child(_mode_card("Zen Mode", "Untimed and relaxed. No clock pressure — just the puzzle.", Color("#25B5A1"), func() -> void:
		AppState.profile["zen_next"] = true
		AppState.save()
		open_game.emit("math_grid", "arithmetic", clampi(AppState.adaptive_level("arithmetic") - 1, 0, 6))
	))
	stack.add_child(_mode_card("Mistake Notebook", "Try again the questions you got wrong.", Color("#9464E8"), func() -> void:
		open_notebook.emit()
	))
	stack.add_child(_mode_card("Friend Challenge", "Make a code, or solve a friend's code.", Color("#F16D79"), func() -> void:
		open_challenge.emit()
	))


func _mode_card(title: String, desc: String, color: Color, action: Callable) -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", ThemeManager.card_style(18))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	box.add_child(ThemeManager.make_label(title, 19, ThemeManager.ink(), true))
	box.add_child(ThemeManager.make_label(desc, 14, ThemeManager.ink_soft()))
	var btn := ThemeManager.make_button("Start", color)
	btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		action.call()
	)
	box.add_child(btn)
	return panel
