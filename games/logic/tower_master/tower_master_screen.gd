class_name TowerMasterScreen
extends GameScreenBase

var _pegs: Array = [[], [], []]
var _selected_peg := -1
var _moves := 0
var _mistakes := 0
var _hints_used := 0
var _disc_count := 3
var _stack: VBoxContainer
var _status_label: Label
var _peg_labels: Array = []


func build_ui() -> void:
	_stack = make_header("Tower Master", "Move the whole tower to the third peg. Never place a big disc on a small one")
	_mistakes = 0
	_hints_used = 0
	_moves = 0
	_selected_peg = -1
	_disc_count = 3 + mini(difficulty, 2)
	_pegs = [[], [], []]
	for d in range(_disc_count, 0, -1):
		_pegs[0].append(d)
	_status_label = ThemeManager.make_label("Tap a peg to pick up its top disc, then tap where to put it.", 15, ThemeManager.INK)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stack.add_child(_status_label)

	var towers_row := HBoxContainer.new()
	towers_row.add_theme_constant_override("separation", 10)
	_stack.add_child(towers_row)
	_peg_labels.clear()
	for p in range(3):
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 4)
		towers_row.add_child(col)
		var discs := VBoxContainer.new()
		discs.name = "discs_%d" % p
		discs.custom_minimum_size = Vector2(0, 190)
		discs.alignment = BoxContainer.ALIGNMENT_END
		col.add_child(discs)
		var btn := ThemeManager.make_button("Peg %d %s" % [p + 1, ["(start)", "(spare)", "(target)"][p]], Color("#E8EBF7"), ThemeManager.INK)
		var peg_idx := p
		btn.pressed.connect(func() -> void: _on_peg(peg_idx))
		col.add_child(btn)
		_peg_labels.append(discs)

	var hint_btn := ThemeManager.make_button("Hint", ThemeManager.dept_color("logic"))
	hint_btn.pressed.connect(func() -> void:
		_hints_used += 1
		_status_label.text = "Hint: move the tower above the biggest disc out of the way (to the spare peg), move the big disc, then rebuild on top. Minimum moves for %d discs: %d." % [_disc_count, int(pow(2.0, float(_disc_count))) - 1]
		AudioManager.play_click()
	)
	_stack.add_child(hint_btn)
	_redraw()


func _redraw() -> void:
	for p in range(3):
		var discs_box: VBoxContainer = _peg_labels[p]
		for child in discs_box.get_children():
			child.queue_free()
		var peg: Array = _pegs[p]
		# Draw bottom disc first (largest at index 0 in our array).
		for i in range(peg.size()):
			var size_disc := int(peg[i])
			var panel := PanelContainer.new()
			var width := 34.0 + float(size_disc) * 22.0
			panel.custom_minimum_size = Vector2(width, 34)
			panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			var style := StyleBoxFlat.new()
			var palette := [Color("#4385F5"), Color("#F5A447"), Color("#25B5A1"), Color("#F16D79"), Color("#9464E8")]
			style.bg_color = palette[(size_disc - 1) % palette.size()]
			if p == _selected_peg and i == peg.size() - 1:
				style.border_color = Color("#1D2440")
				style.set_border_width_all(3)
			style.corner_radius_top_left = 8
			style.corner_radius_top_right = 8
			style.corner_radius_bottom_left = 8
			style.corner_radius_bottom_right = 8
			panel.add_theme_stylebox_override("panel", style)
			discs_box.add_child(panel)
		var base := ThemeManager.make_label("▬▬▬", 16, ThemeManager.INK_SOFT)
		base.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		discs_box.add_child(base)


func _on_peg(peg_idx: int) -> void:
	if _selected_peg == -1:
		if _pegs[peg_idx].is_empty():
			_status_label.text = "Peg %d is empty — nothing to pick up." % (peg_idx + 1)
			return
		_selected_peg = peg_idx
		AudioManager.play_click()
		_status_label.text = "Picked up disc %d from peg %d. Now tap a peg to place it." % [int(_pegs[peg_idx].back()), peg_idx + 1]
		_redraw()
		return
	if peg_idx == _selected_peg:
		_selected_peg = -1
		_redraw()
		return
	var source: Array = _pegs[_selected_peg]
	var dest: Array = _pegs[peg_idx]
	var disc := int(source.back())
	if not dest.is_empty() and int(dest.back()) < disc:
		_mistakes += 1
		AudioManager.play_wrong()
		_status_label.text = "A bigger disc cannot sit on a smaller one. Mistake counted."
		_selected_peg = -1
		_redraw()
		return
	source.pop_back()
	dest.append(disc)
	_moves += 1
	_selected_peg = -1
	AudioManager.play_place()
	_status_label.text = "Moves: %d · Minimum for %d discs: %d" % [_moves, _disc_count, int(pow(2.0, float(_disc_count))) - 1]
	_redraw()
	if _pegs[2].size() == _disc_count:
		_win()


func _win() -> void:
	AudioManager.play_correct()
	var optimal := int(pow(2.0, float(_disc_count))) - 1
	finish_session(maxi(1, optimal + 2 - _moves), optimal + _mistakes, _hints_used, true, "tower_master")
	show_result_panel(_stack, "Tower moved! 🗼", [
		"Moves: %d (minimum %d) · Mistakes: %d" % [_moves, optimal, _mistakes],
		stars_for(_mistakes, _hints_used),
		"Strategy: to move n discs, move the top n−1 aside, move the biggest once, then rebuild.",
	], "")
	var again := ThemeManager.make_button("Play again", ThemeManager.dept_color("logic"))
	again.pressed.connect(func() -> void: start_game(department_id, difficulty))
	_stack.add_child(again)
	var back_btn := ThemeManager.make_button("Back to training", Color("#E8EBF7"), ThemeManager.INK)
	back_btn.pressed.connect(func() -> void: back_pressed.emit())
	_stack.add_child(back_btn)
