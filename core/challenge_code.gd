class_name ChallengeCode
extends RefCounted
## Friend challenge codes (NEW). A short code carries game, difficulty
## and seed. The same code rebuilds the same puzzle on another phone.
## No account, no server, works offline.

const PREFIX := "TF1"

static func make_code(game_id: String, difficulty: int, seed_value: int) -> String:
	var payload := "%s-%s-%d-%d" % [PREFIX, game_id.to_upper(), clampi(difficulty, 0, 6), absi(seed_value) % 100000000]
	return _checksum_code(payload)


static func parse_code(code: String) -> Dictionary:
	var clean := code.strip_edges().to_upper()
	if clean == "":
		return {}
	var parts := clean.split("-")
	if parts.size() != 5:
		return {}
	if parts[0] != PREFIX:
		return {}
	var expect := _checksum(parts[0] + "-" + parts[1] + "-" + parts[2] + "-" + parts[3])
	if parts[4] != expect:
		return {}
	if not parts[2].is_valid_int() or not parts[3].is_valid_int():
		return {}
	return {
		"game_id": parts[1].to_lower(),
		"difficulty": clampi(int(parts[2]), 0, 6),
		"seed": int(parts[3]),
	}


static func _checksum_code(payload: String) -> String:
	return payload + "-" + _checksum(payload)


static func _checksum(payload: String) -> String:
	var h := 5381
	for i in range(payload.length()):
		h = ((h * 33) + payload.unicode_at(i)) % 100000
	return "%05d" % h


static func daily_seed(date_string: String, salt: String) -> int:
	return absi((date_string + "|" + salt).hash()) % 100000000
