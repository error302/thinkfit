class_name MathGridGenerator
extends RefCounted
## Procedural Math Grid generator (spec section 6.2).
## Builds a completed 3x3 board where every row and column is a valid equation,
## hides cells, derives the tile inventory, then verifies exactly one solution
## with MathGridSolver before the puzzle is handed to the player.

const DIFFICULTY_NAMES := ["Beginner", "Easy", "Medium", "Hard", "Expert", "Master", "Grandmaster"]
const MAX_ATTEMPTS := 120


static func generate(difficulty: int, seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for attempt in range(MAX_ATTEMPTS):
		var puzzle := _try_generate(difficulty, rng, seed_value + attempt * 7919)
		if not puzzle.is_empty():
			return puzzle
	return {}


static func _try_generate(difficulty: int, rng: RandomNumberGenerator, seed_value: int) -> Dictionary:
	var board := _generate_completed_board(difficulty, rng)
	if board.is_empty():
		return {}
	var values: Array = board["values"]
	var row_ops: Array = board["row_ops"]
	var col_ops: Array = board["col_ops"]
	var equations: Array = []
	for r in range(3):
		equations.append({"a": _cell_key(r * 3), "op": row_ops[r], "b": _cell_key(r * 3 + 1), "c": _cell_key(r * 3 + 2), "kind": "row", "index": r})
	for c in range(3):
		equations.append({"a": _cell_key(c), "op": col_ops[c], "b": _cell_key(3 + c), "c": _cell_key(6 + c), "kind": "col", "index": c})
	var hidden_count := _hidden_count_for(difficulty, rng)
	var hidden := _choose_hidden(hidden_count, rng)
	var solution: Dictionary = {}
	for i in range(9):
		solution[_cell_key(i)] = values[i]
	var given: Dictionary = {}
	var inventory: Dictionary = {}
	for i in range(9):
		var key := _cell_key(i)
		if hidden.has(i):
			var vkey := _value_key(values[i])
			inventory[vkey] = int(inventory.get(vkey, 0)) + 1
		else:
			given[key] = values[i]
	var unknowns: Array = []
	for i in hidden:
		unknowns.append(_cell_key(int(i)))
	var puzzle := {
		"difficulty": difficulty,
		"difficulty_name": DIFFICULTY_NAMES[clampi(difficulty, 0, 6)],
		"seed": seed_value,
		"values": values,
		"row_ops": row_ops,
		"col_ops": col_ops,
		"solution": solution,
		"given": given,
		"unknowns": unknowns,
		"inventory": inventory,
		"equations": equations,
	}
	var solver_view := {
		"unknowns": unknowns.duplicate(),
		"given": given,
		"inventory": inventory.duplicate(),
		"equations": equations,
	}
	if MathGridSolver.count_solutions_wrapped(solver_view, 2) != 1:
		return {}
	puzzle["tile_values"] = _tile_values(inventory)
	return puzzle


static func _tile_values(inventory: Dictionary) -> Array:
	var tiles: Array = []
	for vkey in inventory.keys():
		var value := value_from_key(vkey)
		for _i in range(int(inventory[vkey])):
			tiles.append(value)
	return tiles


static func _generate_completed_board(difficulty: int, rng: RandomNumberGenerator) -> Dictionary:
	# Choose the top-left 2x2 block and the four operators around it.
	# Row 0, Row 1, Col 0, Col 1 then fix the right column and bottom row.
	# The bottom-right cell must satisfy both Row 2 and Col 2.
	for _attempt in range(400):
		var ops := _allowed_ops(difficulty)
		var row0_op: String = ops[rng.randi_range(0, ops.size() - 1)]
		var row1_op: String = ops[rng.randi_range(0, ops.size() - 1)]
		var col0_op: String = ops[rng.randi_range(0, ops.size() - 1)]
		var col1_op: String = ops[rng.randi_range(0, ops.size() - 1)]
		var a := _rand_operand(difficulty, rng)
		var b := _rand_operand(difficulty, rng)
		var d := _rand_operand(difficulty, rng)
		var e := _rand_operand(difficulty, rng)
		# e must also satisfy Col 1 with b, i.e. replace e by a consistent value:
		e = MathExpression.apply_op(b, col1_op, _rand_operand(difficulty, rng))
		if e.is_empty():
			continue
		var c := MathExpression.apply_op(a, row0_op, b)
		var f := MathExpression.apply_op(d, row1_op, e)
		var g := MathExpression.apply_op(a, col0_op, d)
		var h := MathExpression.apply_op(b, col1_op, e)
		if c.is_empty() or f.is_empty() or g.is_empty() or h.is_empty():
			continue
		# Bottom-right: need op_row2 with g,h == op_col2 with c,f.
		var row2_op := ""
		var col2_op := ""
		var i_value: Array = []
		for op_r in ops:
			var candidate := MathExpression.apply_op(g, op_r, h)
			if candidate.is_empty():
				continue
			for op_c in ops:
				var other := MathExpression.apply_op(c, op_c, f)
				if not other.is_empty() and MathExpression.rat_eq(candidate, other):
					row2_op = op_r
					col2_op = op_c
					i_value = candidate
					break
			if row2_op != "":
				break
		if row2_op == "":
			continue
		var values := [a, b, c, d, e, f, g, h, i_value]
		var all_ok := true
		for v in values:
			if not _in_band(v, difficulty):
				all_ok = false
				break
		if not all_ok:
			continue
		# Beginner band stays integer-only from the operand check plus this guard.
		return {
			"values": values,
			"row_ops": [row0_op, row1_op, row2_op],
			"col_ops": [col0_op, col1_op, col2_op],
		}
	return {}


static func _allowed_ops(difficulty: int) -> Array:
	if difficulty == 0:
		return ["+", "−"]
	return ["+", "−", "×", "÷"]


static func _rand_operand(difficulty: int, rng: RandomNumberGenerator) -> Array:
	match difficulty:
		0:
			return MathExpression.from_int(rng.randi_range(1, 9))
		1:
			return MathExpression.from_int(rng.randi_range(2, 12))
		2:
			return MathExpression.from_int(rng.randi_range(2, 15))
		3:
			return MathExpression.from_int(rng.randi_range(3, 25))
		4:
			if rng.randf() < 0.25:
				return MathExpression.make_rational(rng.randi_range(1, 17), 2)
			return MathExpression.from_int(rng.randi_range(2, 20))
		5:
			return MathExpression.from_int(rng.randi_range(3, 30))
		_:
			return MathExpression.from_int(rng.randi_range(2, 20))


static func _in_band(value: Array, difficulty: int) -> bool:
	if value.is_empty():
		return false
	var f := MathExpression.rat_to_float(value)
	if f == 0.0:
		return false
	match difficulty:
		0:
			return f > 0.0 and f <= 20.0 and MathExpression.is_integer(value)
		1:
			return f > 0.0 and f <= 144.0 and MathExpression.is_integer(value)
		2:
			return f > 0.0 and f <= 225.0 and MathExpression.is_integer(value)
		3:
			return f > 0.0 and f <= 625.0 and MathExpression.is_integer(value)
		4:
			return absf(f) <= 400.0
		5:
			return f > 0.0 and f <= 900.0 and MathExpression.is_integer(value)
		_:
			return absf(f) <= 400.0
	return true


static func _hidden_count_for(difficulty: int, rng: RandomNumberGenerator) -> int:
	match difficulty:
		0:
			return rng.randi_range(2, 3)
		1:
			return rng.randi_range(3, 4)
		2:
			return rng.randi_range(4, 5)
		3:
			return rng.randi_range(4, 6)
		4:
			return rng.randi_range(5, 6)
		_:
			return rng.randi_range(5, 7)


static func _choose_hidden(count: int, rng: RandomNumberGenerator) -> Array:
	var pool := [0, 1, 2, 3, 4, 5, 6, 7, 8]
	pool.shuffle()
	var hidden: Array = [4]
	pool.erase(4)
	for i in range(count - 1):
		if i < pool.size():
			hidden.append(pool[i])
	return hidden


static func _cell_key(index: int) -> String:
	return "c%d" % index


static func cell_index(key: String) -> int:
	return int(key.trim_prefix("c"))


static func _value_key(value: Array) -> String:
	return "%d/%d" % [int(value[0]), int(value[1])]


static func value_from_key(key: String) -> Array:
	var parts := key.split("/")
	if parts.size() != 2:
		return []
	return MathExpression.make_rational(int(parts[0]), int(parts[1]))


static func key_order() -> Array:
	var keys: Array = []
	for i in range(9):
		keys.append(_cell_key(i))
	return keys
