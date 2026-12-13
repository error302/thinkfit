class_name MathGridSolver
extends RefCounted
## Constraint solver for Math Grid (spec section 6.2).
## Counts solutions under a multiset tile inventory using MRV backtracking.
## Identical tiles are indistinguishable: equal values in place of each other
## count as the same solution.

const MAX_COUNT := 2


static func count_solutions_wrapped(puzzle: Dictionary, limit: int = MAX_COUNT) -> int:
	var unknowns: Array = (puzzle.get("unknowns", []) as Array).duplicate()
	var given: Dictionary = puzzle.get("given", {})
	var inventory: Dictionary = puzzle.get("inventory", {})
	var equations: Array = puzzle.get("equations", [])
	var state: Dictionary = {}
	for key in given.keys():
		state[key] = given[key]
	var remaining: Dictionary = inventory.duplicate()
	var counter := [0, limit]
	_search(state, unknowns, 0, remaining, equations, counter)
	return int(counter[0])


static func _search(state: Dictionary, unknowns: Array, index: int, remaining: Dictionary, equations: Array, counter: Array) -> void:
	if int(counter[0]) >= int(counter[1]):
		return
	if index >= unknowns.size():
		if _all_satisfied(state, equations):
			counter[0] = int(counter[0]) + 1
		return
	var best_pos := -1
	var best_candidates: Array = []
	for i in range(index, unknowns.size()):
		var cell: String = unknowns[i]
		var candidates := _candidates_for(cell, state, remaining, equations)
		if candidates.is_empty():
			return
		if best_pos == -1 or candidates.size() < best_candidates.size():
			best_pos = i
			best_candidates = candidates
			if candidates.size() == 1:
				break
	var cell: String = unknowns[best_pos]
	var tmp: String = unknowns[index]
	unknowns[index] = unknowns[best_pos]
	unknowns[best_pos] = tmp
	for value in best_candidates:
		var vkey := _value_key(value)
		state[cell] = value
		remaining[vkey] = int(remaining.get(vkey, 0)) - 1
		if _consistent(state, equations):
			_search(state, unknowns, index + 1, remaining, equations, counter)
		remaining[vkey] = int(remaining.get(vkey, 0)) + 1
		state.erase(cell)
		if int(counter[0]) >= int(counter[1]):
			break
	unknowns[best_pos] = tmp


static func _candidates_for(cell: String, state: Dictionary, remaining: Dictionary, equations: Array) -> Array:
	var out: Array = []
	for vkey in remaining.keys():
		if int(remaining[vkey]) <= 0:
			continue
		var value := _key_to_value(vkey)
		if value.is_empty():
			continue
		state[cell] = value
		if _consistent(state, equations):
			out.append(value)
		state.erase(cell)
	return out


static func _consistent(state: Dictionary, equations: Array) -> bool:
	for eq in equations:
		var a: Variant = state.get(eq["a"], null)
		var op: String = eq.get("op", "")
		var b: Variant = state.get(eq["b"], null)
		var c: Variant = state.get(eq["c"], null)
		var known := 0
		for v in [a, b, c]:
			if v != null:
				known += 1
		if known == 3:
			if not MathExpression.satisfies(a, op, b, c):
				return false
		elif known == 2:
			if solve_missing(a, op, b, c).is_empty():
				return false
	return true


static func _all_satisfied(state: Dictionary, equations: Array) -> bool:
	for eq in equations:
		if not state.has(eq["a"]) or not state.has(eq["b"]) or not state.has(eq["c"]):
			return false
		if not MathExpression.satisfies(state[eq["a"]], eq.get("op", ""), state[eq["b"]], state[eq["c"]]):
			return false
	return true


static func solve_missing(a: Variant, op: String, b: Variant, c: Variant) -> Array:
	if a != null and b != null and c != null:
		return []
	if a == null and b != null and c != null:
		match op:
			"+":
				return MathExpression.rat_sub(c, b)
			"−", "-":
				return MathExpression.rat_add(c, b)
			"×", "*":
				return MathExpression.rat_div(c, b)
			"÷", "/":
				return MathExpression.rat_mul(c, b)
	elif b == null and a != null and c != null:
		match op:
			"+":
				return MathExpression.rat_sub(c, a)
			"−", "-":
				return MathExpression.rat_sub(a, c)
			"×", "*":
				return MathExpression.rat_div(c, a)
			"÷", "/":
				if int(c[0]) == 0:
					return []
				return MathExpression.rat_div(a, c)
	elif c == null and a != null and b != null:
		return MathExpression.apply_op(a, op, b)
	return []


static func _value_key(value: Array) -> String:
	return "%d/%d" % [int(value[0]), int(value[1])]


static func _key_to_value(key: String) -> Array:
	var parts := key.split("/")
	if parts.size() != 2:
		return []
	return MathExpression.make_rational(int(parts[0]), int(parts[1]))
