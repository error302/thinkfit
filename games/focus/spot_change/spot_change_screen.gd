class_name SpotChangeScreen
extends GameScreenBase

const SCENES := [
	{
		"title": "The Garden",
		"items": ["🌻", "🍅", "🌳", "🐌", "🧺", "🪣", "🦋", "🌧", "🍎", "🌼", "🐝", "🪴"],
		"change_desc": "The basket is now a bucket (position 6).",
		"changed_index": 5,
	},
	{
		"title": "The Desk",
		"items": ["📚", "✏️", "☕", "⌚", "📱", "🔑", "🧮", "📎", "✉️", "🖱", "📏", "🗓"],
		"change_desc": "The mug became a clock (position 4).",
		"changed_index": 3,
	},
	{
		"title": "The Beach",
		"items": ["🏖", "🌊", "🐚", "🦀", "⛱", "🏐", "🪣", "🐙", "⭐", "🦩", "🍦", "🚣"],
		"change_desc": "The shell became a starfish (position 9).",
		"changed_index": 8,
	},
]

var _scene: Dictionary = {}
var _mistakes := 0
var _hints_used := 0
var _stack: VBoxContainer
var _status_label: Label


func build_ui() -> void:
	_mistakes = 0
	_hints_used = 0
	_stack = make_header("Spot the Change", "Memorise Scene A, then find what changed in Scene B")
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Time.get_ticks_msec() % 100000000) + difficulty * 59
	_scene = SCENES[rng.randi_range(0, SCENES.size() - 1)]
	var items: Array = _scene["items"]
	_status_label = ThemeManager.make_label("Scene A — memorise:", 17, ThemeManager.ink(), true)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stack.add_child(_status_label)
	var grid_a := _make_grid(items, false, -1)
	_stack.add_child(grid_a)
	await get_tree().create_timer(maxf(3.5, 6.0 - float(difficulty) * 0.4)).timeout
	if not is_instance_valid(grid_a):
		return
	grid_a.queue_free()
	_status_label.text = "Scene B — tap the one that changed:"
	var grid_b := _make_grid(items, true, int(_scene["changed_index"]))
	_stack.add_child(grid_b)


func _make_grid(items: Array, interactive: bool, changed_index: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	for i in range(items.size()):
		var btn := Button.new()
		btn.text = String(items[i])
		btn.custom_minimum_size = ThemeManager.scaled_size(Vector2(96, 84))
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", ThemeManager.scaled(34))
		btn.add_theme_color_override("font_color", ThemeManager.ink())
		btn.add_theme_color_override("font_disabled_color", ThemeManager.ink())
		btn.add_theme_color_override("font_hover_color", ThemeManager.ink())
		btn.focus_mode = Control.FOCUS_NONE
		btn.disabled = not interactive
		if interactive:
			var idx := i
			btn.pressed.connect(func() -> void: _on_pick(idx, btn))
		grid.add_child(btn)
	return grid


func _on_pick(index: int, _btn: Button) -> void:
	if index == int(_scene.get("changed_index", -1)):
		AudioManager.play_correct()
		finish_session(1, 1 + _mistakes, _hints_used, true, "spot_change")
		show_result_panel(_stack, "Found it! 👁", [
			String(_scene.get("change_desc", "")),
			stars_for(_mistakes, _hints_used),
		], "")
		var again := make_again_button("Play again", ThemeManager.dept_color("focus"))
		_stack.add_child(again)
		var back_btn := ThemeManager.make_button("Back to training", Color("#E8EBF7"), ThemeManager.ink())
		back_btn.pressed.connect(func() -> void: back_pressed.emit())
		_stack.add_child(back_btn)
	else:
		_mistakes += 1
		AudioManager.play_wrong()
		_status_label.text = "That one is the same. Compare position by position. Mistake counted."
