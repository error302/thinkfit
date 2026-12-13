class_name PrintPacksScreen
extends Control
## Printable puzzle packs (NEW). Generates Math Grid puzzles and writes
## a plain-text pack the teacher can copy or print. Pupils without
## phones can practise on paper.

signal back_pressed

var _status: Label
var _preview: Label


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
	stack.add_child(ThemeManager.make_label("Printable packs", 26, ThemeManager.ink(), true))
	stack.add_child(ThemeManager.make_label("Make a class set of Math Grid puzzles on paper.", 15, ThemeManager.ink_soft()))

	var make_btn := ThemeManager.make_button("Make a pack of 6 puzzles", ThemeManager.BRAND_BLUE)
	make_btn.pressed.connect(_on_make_pack)
	stack.add_child(make_btn)
	_status = ThemeManager.make_label("", 15, ThemeManager.ink())
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(_status)
	_preview = ThemeManager.make_label("", 13, ThemeManager.ink_soft())
	_preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(_preview)


func _on_make_pack() -> void:
	var diff := clampi(AppState.adaptive_level("arithmetic") - 1, 0, 6)
	var lines: Array = []
	lines.append("THINK FIT — Math Grid pack")
	lines.append("Fill each blank so every row and column equation is true. One solution only.")
	lines.append("")
	var base_seed := int(Time.get_ticks_msec() % 100000000)
	for n in range(6):
		var puzzle := MathGridGenerator.generate(diff, base_seed + n * 104729)
		if puzzle.is_empty():
			continue
		lines.append("Puzzle %d (%s)" % [n + 1, String(puzzle.get("difficulty_name", ""))])
		lines.append(_render_puzzle(puzzle))
		lines.append("")
	var text := "\n".join(lines)
	var path := "user://thinkfit_puzzle_pack.txt"
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		_status.text = "Could not save the pack on this device."
		return
	f.store_string(text)
	f.close()
	_status.text = "Pack saved (%d puzzles). Preview below — on a computer you can print the file." % mini(6, lines.size())
	_preview.text = text.left(1600)
	AudioManager.play_correct()


func _render_puzzle(puzzle: Dictionary) -> String:
	var given: Dictionary = puzzle.get("given", {})
	var row_ops: Array = puzzle.get("row_ops", [])
	var col_ops: Array = puzzle.get("col_ops", [])
	var out: Array = []
	for r in range(3):
		var row: Array = []
		for c in range(3):
			var key := "c%d" % (r * 3 + c)
			if given.has(key):
				row.append("%8s" % MathExpression.to_display(given[key]))
			else:
				row.append("     ___")
			if c < 2:
				row.append(" %s " % String(row_ops[r]))
		out.append("".join(row))
		if r < 2:
			var dots: Array = []
			for c in range(3):
				dots.append("     %s" % String(col_ops[c]))
				if c < 2:
					dots.append("   ")
			out.append("".join(dots))
	return "\n".join(out)
