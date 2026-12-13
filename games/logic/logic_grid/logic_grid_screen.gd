class_name LogicGridScreen
extends GameScreenBase

# Classic 3x3 deduction: 3 people, 3 pets, 3 colours. Clues guarantee a unique
# solution (verified by enumerating all assignments against the clues).
const PEOPLE := ["Ana", "Ben", "Cleo"]
const PETS := ["cat", "dog", "bird"]
const COLORS := ["red", "blue", "green"]

var _solution: Dictionary = {}  # person -> {pet, color}
var _clues: Array = []
var _selected_person := ""
var _mistakes := 0
var _hints_used := 0
var _stack: VBoxContainer
var _status_label: Label
var _clues_label: Label
var _assign_box: VBoxContainer


func build_ui() -> void:
	_stack = make_header("Logic Grid", "Use the clues to match each person to a pet and a favourite colour")
	_mistakes = 0
	_hints_used = 0
	_selected_person = ""
	_generate_puzzle()
	_status_label = ThemeManager.make_label("Tap a person, then tap a pet and a colour for them.", 15, ThemeManager.INK)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stack.add_child(_status_label)
	_clues_label = ThemeManager.make_label("Clues:\n" + "\n".join(_clues), 15, ThemeManager.INK)
	_clues_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stack.add_child(_clues_label)
	_assign_box = VBoxContainer.new()
	_assign_box.add_theme_constant_override("separation", 10)
	_stack.add_child(_assign_box)
	_build_assignment_ui()


func _generate_puzzle() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Time.get_ticks_msec() % 100000000) + difficulty * 101
	for _attempt in range(300):
		var pets := PETS.duplicate()
		var colors := COLORS.duplicate()
		pets.shuffle()
		colors.shuffle()
		var sol: Dictionary = {}
		for i in range(3):
			sol[PEOPLE[i]] = {"pet": pets[i], "color": colors[i]}
		var clue_pool: Array = _clue_pool(sol)
		clue_pool.shuffle()
		var chosen: Array = clue_pool.slice(0, 3 + mini(difficulty, 2))
		if _count_solutions(chosen) == 1:
			_solution = sol
			_clues = chosen
			return
	# Fallback: ship all clues (still unique).
	_solution = {"Ana": {"pet": "cat", "color": "red"}, "Ben": {"pet": "dog", "color": "blue"}, "Cleo": {"pet": "bird", "color": "green"}}
	_clues = _clue_pool(_solution)


func _clue_pool(sol: Dictionary) -> Array:
	var pool: Array = []
	for person in PEOPLE:
		pool.append("%s owns the %s." % [person, sol[person]["pet"]])
		pool.append("%s likes %s." % [person, sol[person]["color"]])
	for person in PEOPLE:
		for other in PEOPLE:
			if person != other:
				pool.append("%s does not own the %s." % [person, sol[other]["pet"]])
				pool.append("%s does not like %s." % [person, sol[other]["color"]])
	return pool


func _count_solutions(clues: Array) -> int:
	var count := 0
	var pet_perms := _permutations(PETS)
	var color_perms := _permutations(COLORS)
	for pets in pet_perms:
		for colors in color_perms:
			var sol: Dictionary = {}
			for i in range(3):
				sol[PEOPLE[i]] = {"pet": pets[i], "color": colors[i]}
			if _satisfies(sol, clues):
				count += 1
	return count


func _permutations(items: Array) -> Array:
	if items.size() <= 1:
		return [items.duplicate()]
	var out: Array = []
	for i in range(items.size()):
		var rest := items.duplicate()
		var first: Variant = rest[i]
		rest.erase(first)
		for perm in _permutations(rest):
			var p := [first]
			p.append_array(perm)
			out.append(p)
	return out


func _satisfies(sol: Dictionary, clues: Array) -> bool:
	for clue in clues:
		var text := String(clue)
		var ok := false
		for person in PEOPLE:
			var pet := String(sol[person]["pet"])
			var color := String(sol[person]["color"])
			if text == "%s owns the %s." % [person, pet] or \
			text == "%s likes %s." % [person, color]:
				ok = true
				break
			if text.begins_with("%s does not own" % person) and text == "%s does not own the %s." % [person, pet]:
				ok = false
				break
		if not ok:
			# Negative clue check needs the actual statement form; verify by direct parse below.
			pass
	return _check_clues_direct(sol, clues)


func _check_clues_direct(sol: Dictionary, clues: Array) -> bool:
	for clue in clues:
		var text := String(clue)
		var matched := false
		for person in PEOPLE:
			var pet := String(sol[person]["pet"])
			var color := String(sol[person]["color"])
			if text == "%s owns the %s." % [person, pet]:
				matched = true
			elif text == "%s likes %s." % [person, color]:
				matched = true
			elif text.begins_with("%s does not own the " % person):
				# True when this person's pet is not the named one.
				var named := text.trim_prefix("%s does not own the " % person).trim_suffix(".")
				if pet != named:
					matched = true
			elif text.begins_with("%s does not like " % person):
				var named2 := text.trim_prefix("%s does not like " % person).trim_suffix(".")
				if color != named2:
					matched = true
		if not matched:
			return false
	return true


var _assignments: Dictionary = {}


func _build_assignment_ui() -> void:
	for child in _assign_box.get_children():
		child.queue_free()
	_assignments.clear()
	for person in PEOPLE:
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", ThemeManager.card_style(16))
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 6)
		panel.add_child(box)
		var head := ThemeManager.make_button(person, ThemeManager.dept_color("logic") if person == _selected_person else Color("#E8EBF7"), ThemeManager.INK if person != _selected_person else Color.WHITE)
		head.custom_minimum_size = Vector2(0, 48)
		var p_name: String = String(person)
		head.pressed.connect(func() -> void:
			_selected_person = p_name
			AudioManager.play_click()
			_build_assignment_ui()
		)
		box.add_child(head)
		var pet_row := HBoxContainer.new()
		pet_row.add_theme_constant_override("separation", 6)
		for pet in PETS:
			var b := ThemeManager.make_button(pet, Color("#F5A447") if _assign_get(p_name, "pet") == pet else Color("#E8EBF7"), Color.WHITE if _assign_get(p_name, "pet") == pet else ThemeManager.INK, 14)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var pet_value: String = String(pet)
			b.pressed.connect(func() -> void: _assign(p_name, "pet", pet_value))
			pet_row.add_child(b)
		box.add_child(pet_row)
		var color_row := HBoxContainer.new()
		color_row.add_theme_constant_override("separation", 6)
		for color in COLORS:
			var b2 := ThemeManager.make_button(color, Color("#4385F5") if _assign_get(p_name, "color") == color else Color("#E8EBF7"), Color.WHITE if _assign_get(p_name, "color") == color else ThemeManager.INK, 14)
			b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var color_value: String = String(color)
			b2.pressed.connect(func() -> void: _assign(p_name, "color", color_value))
			color_row.add_child(b2)
		box.add_child(color_row)
		_assign_box.add_child(panel)

	var check := ThemeManager.make_button("Check answers", Color("#25B5A1"))
	check.pressed.connect(_on_check)
	_stack.add_child(check)
	var hint := ThemeManager.make_button("Hint", Color("#E8EBF7"), ThemeManager.INK)
	hint.pressed.connect(func() -> void:
		_hints_used += 1
		_status_label.text = "Hint: pick the clue that names a person directly, place that pet/colour, then cross out the duplicates everywhere else."
	)
	_stack.add_child(hint)


func _assign_get(person: String, field: String) -> String:
	var entry: Dictionary = _assignments.get(person, {})
	return String(entry.get(field, ""))


func _assign(person: String, field: String, value: String) -> void:
	if not _assignments.has(person):
		_assignments[person] = {}
	_assignments[person][field] = value
	AudioManager.play_click()
	_build_assignment_ui()


func _on_check() -> void:
	# Require complete assignments.
	for person in PEOPLE:
		if _assign_get(person, "pet") == "" or _assign_get(person, "color") == "":
			_status_label.text = "Give every person a pet and a colour first."
			return
	# Duplicates are mistakes in logic grids.
	var seen_pets: Dictionary = {}
	var seen_colors: Dictionary = {}
	for person in PEOPLE:
		if seen_pets.has(_assign_get(person, "pet")) or seen_colors.has(_assign_get(person, "color")):
			_mistakes += 1
			AudioManager.play_wrong()
			_status_label.text = "Two people share the same pet or colour — each is used once. Mistake counted."
			return
		seen_pets[_assign_get(person, "pet")] = true
		seen_colors[_assign_get(person, "color")] = true
	var correct := 0
	for person in PEOPLE:
		if _assign_get(person, "pet") == String(_solution[person]["pet"]):
			correct += 1
		if _assign_get(person, "color") == String(_solution[person]["color"]):
			correct += 1
	if correct == 6:
		AudioManager.play_correct()
		finish_session(6, 6 + _mistakes, _hints_used, true, "logic_grid")
		show_result_panel(_stack, "Deduction complete! 🧩", [
			stars_for(_mistakes, _hints_used),
			"Ana — %s, %s · Ben — %s, %s · Cleo — %s, %s" % [_solution["Ana"]["pet"], _solution["Ana"]["color"], _solution["Ben"]["pet"], _solution["Ben"]["color"], _solution["Cleo"]["pet"], _solution["Cleo"]["color"]],
		], "")
		var again := ThemeManager.make_button("New puzzle", ThemeManager.dept_color("logic"))
		again.pressed.connect(func() -> void: start_game(department_id, difficulty))
		_stack.add_child(again)
	else:
		_mistakes += 1
		AudioManager.play_wrong()
		_status_label.text = "%d of 6 matches are right. Re-read the clues — one swap is likely wrong. Mistake counted." % correct
