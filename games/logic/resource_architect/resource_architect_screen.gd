class_name ResourceArchitectScreen
extends GameScreenBase

# Deliver packages to houses within a fuel budget. Pick the route order;
# fuel cost is Manhattan distance, and the budget must be respected.
var _houses: Array = []  # {name, x, y}
var _order: Array = []   # indices into _houses, in visit order
var _fuel_budget := 0
var _mistakes := 0
var _hints_used := 0
var _stack: VBoxContainer
var _status_label: Label
var _route_label: Label
var _house_box: VBoxContainer


func build_ui() -> void:
	_stack = make_header("Resource Architect", "Order the deliveries. Visit every house within the fuel budget")
	_mistakes = 0
	_hints_used = 0
	_order.clear()
	_generate()
	_status_label = ThemeManager.make_label("", 15, ThemeManager.INK)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stack.add_child(_status_label)
	_route_label = ThemeManager.make_label("", 17, ThemeManager.INK, true)
	_route_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stack.add_child(_route_label)
	_house_box = VBoxContainer.new()
	_house_box.add_theme_constant_override("separation", 8)
	_stack.add_child(_house_box)
	_rebuild_houses()

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var undo := ThemeManager.make_button("Undo", Color("#E8EBF7"), ThemeManager.INK)
	undo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	undo.pressed.connect(func() -> void:
		if not _order.is_empty():
			_order.pop_back()
			AudioManager.play_remove()
			_rebuild_houses()
	)
	row.add_child(undo)
	var hint := ThemeManager.make_button("Hint", ThemeManager.dept_color("logic"))
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.pressed.connect(func() -> void:
		_hints_used += 1
		_status_label.text = "Hint: nearest-first greedy routes are strong. If that still busts the budget, swap the two farthest-apart consecutive stops."
	)
	row.add_child(hint)
	var check := ThemeManager.make_button("Drive route", Color("#25B5A1"))
	check.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	check.pressed.connect(_on_check)
	row.add_child(check)
	_stack.add_child(row)


func _generate() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Time.get_ticks_msec() % 100000000) + difficulty * 53
	var count := 4 + mini(difficulty, 2)
	_houses = [{"name": "Depot", "x": 0, "y": 0}]
	var used: Dictionary = {"0,0": true}
	for i in range(count):
		var x := 0
		var y := 0
		var key := "0,0"
		for _try in range(50):
			x = rng.randi_range(-4, 4)
			y = rng.randi_range(-4, 4)
			key = "%d,%d" % [x, y]
			if not used.has(key) and not (x == 0 and y == 0):
				break
		used[key] = true
		_houses.append({"name": "House %d" % (i + 1), "x": x, "y": y})
	# Budget: optimal greedy cost + small slack (computed by nearest-neighbour from depot).
	var greedy := _greedy_cost()
	_fuel_budget = greedy + rng.randi_range(2, 5)


func _dist(a: Dictionary, b: Dictionary) -> int:
	return absi(int(a["x"]) - int(b["x"])) + absi(int(a["y"]) - int(b["y"]))


func _greedy_cost() -> int:
	var unvisited: Array = []
	for i in range(1, _houses.size()):
		unvisited.append(i)
	var current := 0
	var cost := 0
	while not unvisited.is_empty():
		var best := -1
		var best_d := 999
		for i in unvisited:
			var d := _dist(_houses[current], _houses[int(i)])
			if d < best_d:
				best_d = d
				best = int(i)
		cost += best_d
		current = best
		unvisited.erase(best)
	return cost


func _route_cost() -> int:
	if _order.is_empty():
		return 0
	var cost := _dist(_houses[0], _houses[int(_order[0])])
	for i in range(1, _order.size()):
		cost += _dist(_houses[int(_order[i - 1])], _houses[int(_order[i])])
	return cost


func _rebuild_houses() -> void:
	for child in _house_box.get_children():
		child.queue_free()
	for i in range(1, _houses.size()):
		var house: Dictionary = _houses[i]
		var visited_pos := _order.find(i)
		var btn := ThemeManager.make_button("%s (%d, %d) %s" % [String(house["name"]), int(house["x"]), int(house["y"]), "— stop %d ✓" % (visited_pos + 1) if visited_pos >= 0 else ""], ThemeManager.dept_color("logic") if visited_pos < 0 else Color("#9AD1A5"), Color.WHITE if visited_pos < 0 else ThemeManager.INK)
		btn.custom_minimum_size = Vector2(0, 52)
		var idx := i
		btn.pressed.connect(func() -> void:
			if not _order.has(idx):
				_order.append(idx)
				AudioManager.play_place()
				_rebuild_houses()
		)
		_house_box.add_child(btn)
	_route_label.text = "Route: Depot%s · Fuel %d / %d" % [
		(" → " + " → ".join(_order.map(func(x: Variant) -> String: return "H%d" % (int(x)))) if not _order.is_empty() else ""),
		_route_cost(), _fuel_budget]


func _on_check() -> void:
	if _order.size() < _houses.size() - 1:
		_status_label.text = "Visit every house before driving."
		return
	var cost := _route_cost()
	if cost <= _fuel_budget:
		AudioManager.play_correct()
		var efficiency := 100 - int(float(cost - _greedy_cost()) / float(maxi(_greedy_cost(), 1)) * 100.0)
		finish_session(1, 1 + _mistakes, _hints_used, true, "resource_architect")
		show_result_panel(_stack, "Delivered! 🚚", [
			"Fuel used: %d of %d (nearest-first route: %d)" % [cost, _fuel_budget, _greedy_cost()],
			stars_for(_mistakes, _hints_used),
		], "")
		var again := ThemeManager.make_button("New route", ThemeManager.dept_color("logic"))
		again.pressed.connect(func() -> void: start_game(department_id, difficulty))
		_stack.add_child(again)
	else:
		_mistakes += 1
		AudioManager.play_wrong()
		_status_label.text = "Fuel %d exceeds budget %d by %d. Undo and try nearest-first from the depot." % [cost, _fuel_budget, cost - _fuel_budget]
