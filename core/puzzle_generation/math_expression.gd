class_name MathExpression
extends RefCounted
## Exact rational arithmetic for equations a op b = c (spec section 6.2).
## Values are stored as Rational [numerator, denominator] with denominator > 0.

const OPS := ["+", "−", "×", "÷"]


static func make_rational(num: int, den: int = 1) -> Array:
	if den == 0:
		return []
	if den < 0:
		num = -num
		den = -den
	if num == 0:
		return [0, 1]
	var g := _gcd(absi(num), den)
	return [num / g, den / g]


static func _gcd(a: int, b: int) -> int:
	while b != 0:
		var t := b
		b = a % b
		a = t
	return maxi(a, 1)


static func is_rational(value: Variant) -> bool:
	return value is Array and (value as Array).size() == 2


static func rat_eq(a: Array, b: Array) -> bool:
	return int(a[0]) * int(b[1]) == int(b[0]) * int(a[1])


static func rat_to_float(a: Array) -> float:
	return float(int(a[0])) / float(int(a[1]))


static func rat_add(a: Array, b: Array) -> Array:
	return make_rational(int(a[0]) * int(b[1]) + int(b[0]) * int(a[1]), int(a[1]) * int(b[1]))


static func rat_sub(a: Array, b: Array) -> Array:
	return make_rational(int(a[0]) * int(b[1]) - int(b[0]) * int(a[1]), int(a[1]) * int(b[1]))


static func rat_mul(a: Array, b: Array) -> Array:
	return make_rational(int(a[0]) * int(b[0]), int(a[1]) * int(b[1]))


static func rat_div(a: Array, b: Array) -> Array:
	if int(b[0]) == 0:
		return []
	return make_rational(int(a[0]) * int(b[1]), int(a[1]) * int(b[0]))


static func apply_op(a: Array, op: String, b: Array) -> Array:
	match op:
		"+":
			return rat_add(a, b)
		"−", "-":
			return rat_sub(a, b)
		"×", "*":
			return rat_mul(a, b)
		"÷", "/":
			return rat_div(a, b)
	return []


static func satisfies(a: Array, op: String, b: Array, c: Array) -> bool:
	var result := apply_op(a, op, b)
	if result.is_empty():
		return false
	return rat_eq(result, c)


static func is_integer(a: Array) -> bool:
	return int(a[1]) == 1


static func to_display(a: Array) -> String:
	var num := int(a[0])
	var den := int(a[1])
	if den == 1:
		return str(num)
	if den == 2 or den == 4 or den == 5 or den == 10:
		var value := rat_to_float(a)
		var text := ("%.2f" % value).rstrip("0").rstrip(".")
		return text
	return "%d/%d" % [num, den]


static func from_int(n: int) -> Array:
	return [n, 1]


static func operator_name(op: String) -> String:
	match op:
		"+":
			return "add"
		"−", "-":
			return "subtract"
		"×", "*":
			return "multiply"
		"÷", "/":
			return "divide"
	return "calculate"
