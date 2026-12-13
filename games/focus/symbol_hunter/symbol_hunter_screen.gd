class_name SymbolHunterScreen
extends GameScreenBase

const SYMBOLS := ["★", "◆", "●", "▲", "■", "✿", "☀", "☾", "✚", "⬟"]
const DISTRACTOR_PAIRS := {
	"★": ["✩", "☆"],
	"◆": ["◇", "⬥"],
	"●": ["○", "◉"],
	"▲": ["△", "⬆"],
	"■": ["□", "▢"],
	"✿": ["❀", "✼"],
	"☀": ["☁", "✦"],
	"☾": ["☽", "◐"],
	"✚": ["✜", "＋"],
	"⬟": ["⬠", "⬢"],
}

var _target := ""
var _target_positions: Dictionary = {}
var _found: Dictionary = {}
var _mistakes := 0
var _hints_used := 0
var _stack: VBoxContainer
var _status_label: Label
var _grid: GridContainer


func build_ui() -> void:
	_stack = make_header("Symbol Hunter", "Find every target symbol. Look-alikes do not count")
	_mistakes = 0
	_hints_used = 0
	_found.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Time.get_ticks_msec() % 100000000) + difficulty * 43
	_target = SYMBOLS[rng.randi_range(0, SYMBOLS.size() - 1)]
	var distractors: Array = DISTRACTOR_PAIRS.get(_target, ["✩"])
	var distractors_count := 8 + difficulty * 4
	_target_positions.clear()
	_status_label = ThemeManager.make_label("", 17, ThemeManager.ink(), true)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stack.add_child(_status_label)

	_grid = GridContainer.new()
	_grid.columns = 6
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	_stack.add_child(_grid)

	var cells := []
	for i in range(36):
		var is_target := rng.randf() < (3.0 + float(difficulty)) / 36.0
		cells.append("target" if is_target else String(distractors[rng.randi_range(0, distractors.size() - 1)]))
	# Guarantee at least 3 targets.
	var target_count := 0
	for c in cells:
		if String(c) == "target":
			target_count += 1
	var guard := 0
	while target_count < 3 and guard < 100:
		var pos := rng.randi_range(0, 35)
		if String(cells[pos]) != "target":
			cells[pos] = "target"
			target_count += 1
		guard += 1

	_status_label.text = "Find all %d × %s symbols." % [target_count, _target]
	for i in range(36):
		var symbol := String(cells[i])
		var is_target_cell := symbol == "target"
		var glyph := _target if is_target_cell else symbol
		if is_target_cell:
			_target_positions[i] = true
		var btn := Button.new()
		btn.text = glyph
		btn.custom_minimum_size = ThemeManager.scaled_size(Vector2(62, 62))
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", ThemeManager.scaled(30))
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_color_override("font_color", ThemeManager.ink())
		var b := btn
		var idx := i
		var cell_target := is_target_cell
		btn.pressed.connect(func() -> void: _on_symbol(idx, cell_target, b))
		_grid.add_child(btn)

	var hint := ThemeManager.make_button("Hint", ThemeManager.dept_color("focus"))
	hint.pressed.connect(func() -> void:
		_hints_used += 1
		_status_label.text = "Hint: scan row by row. The target %s has solid filled points — its look-alikes are hollow or have extra ticks." % _target
	)
	_stack.add_child(hint)


func _on_symbol(index: int, is_target: bool, btn: Button) -> void:
	if _found.has(index):
		return
	if is_target:
		_found[index] = true
		AudioManager.play_place()
		btn.text = "✓"
		btn.add_theme_color_override("font_color", ThemeManager.text_color(ThemeManager.dept_color("critical")))
		var remaining := _target_positions.size() - _found.size()
		_status_label.text = "%d found · %d to go" % [_found.size(), remaining]
		if remaining <= 0:
			_win()
	else:
		_mistakes += 1
		AudioManager.play_wrong()
		btn.text = "✗"
		btn.add_theme_color_override("font_color", ThemeManager.text_color(ThemeManager.dept_color("focus")))
		_status_label.text = "That is a look-alike, not %s. Mistake counted." % _target
		await get_tree().create_timer(0.6).timeout
		if is_instance_valid(btn):
			btn.text = "·"


func _win() -> void:
	AudioManager.play_correct()
	var total := _target_positions.size()
	finish_session(total, total + _mistakes, _hints_used, true, "symbol_hunter")
	show_result_panel(_stack, "All targets found! 🎯", [
		"Found %d symbols with %d mistakes." % [total, _mistakes],
		stars_for(_mistakes, _hints_used),
	], "")
	var again := make_again_button("Play again", ThemeManager.dept_color("focus"))
	_stack.add_child(again)
	var back_btn := ThemeManager.make_button("Back to training", Color("#E8EBF7"), ThemeManager.ink())
	back_btn.pressed.connect(func() -> void: back_pressed.emit())
	_stack.add_child(back_btn)
