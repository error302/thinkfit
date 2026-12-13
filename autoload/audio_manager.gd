extends Node
## Procedural sound effects generated at runtime — no external audio assets needed.
## Independent volume settings live in AppState; signals are emitted by AudioManager.

signal session_completed(xp_earned: int, accuracy: float)


func play_click() -> void:
	_play_tone(660.0, 0.06, 0.18)


func play_place() -> void:
	_play_tone(880.0, 0.07, 0.20)
	_play_tone_later(1320.0, 0.05, 0.12, 0.045)


func play_remove() -> void:
	_play_tone(330.0, 0.07, 0.16)


func play_correct() -> void:
	_play_tone(523.25, 0.10, 0.20)
	_play_tone_later(659.25, 0.10, 0.20, 0.07)
	_play_tone_later(783.99, 0.14, 0.20, 0.14)


func play_wrong() -> void:
	_play_tone(196.0, 0.14, 0.16)
	_play_tone_later(174.61, 0.16, 0.14, 0.09)


func play_complete() -> void:
	for i in range(5):
		_play_tone_later(523.25 * pow(1.2599, float(i)), 0.16, 0.22, float(i) * 0.09)


func play_achievement() -> void:
	_play_tone(1046.5, 0.12, 0.20)
	_play_tone_later(1567.98, 0.20, 0.20, 0.10)


func vibrate(duration_ms: int = 30) -> void:
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(duration_ms)


func _play_tone(freq: float, duration: float, volume: float) -> void:
	var player := _make_player(freq, duration, volume)
	player.play()


func _play_tone_later(freq: float, duration: float, volume: float, delay: float) -> void:
	var timer := get_tree().create_timer(delay)
	var player := _make_player(freq, duration, volume)
	timer.timeout.connect(func() -> void:
		if is_instance_valid(player):
			player.play()
	)


func _make_player(freq: float, duration: float, volume: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = _tone_stream(freq, duration, volume)
	player.finished.connect(player.queue_free)
	add_child(player)
	return player


func _tone_stream(freq: float, duration: float, volume: float) -> AudioStreamWAV:
	var sample_rate := 22050
	var frames := int(duration * float(sample_rate))
	var data := PackedByteArray()
	data.resize(frames * 2)
	for i in range(frames):
		var t := float(i) / float(sample_rate)
		var envelope := 1.0 - float(i) / float(frames)
		var sample := sin(TAU * freq * t) * envelope * volume
		var value := int(clampf(sample, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, value)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = data
	return stream
