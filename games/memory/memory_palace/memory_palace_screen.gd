class_name MemoryPalaceScreen
extends GameScreenBase

const ROOMS := [
	{
		"name": "The Study",
		"items": ["🕰 clock", "📚 books", "🕯 candle", "🪑 chair", "🔑 key", "✉ letter"],
		"questions": [
			{"q": "Where is the key?", "choices": ["On the bookshelf", "Beside the candle", "Under the chair"], "answer": 0, "why": "The key hangs beside the bookshelf in the study scene."},
			{"q": "What is next to the chair?", "choices": ["The letter", "The clock", "The candle"], "answer": 0, "why": "The letter rests on the seat of the chair."},
		],
	},
	{
		"name": "The Kitchen Garden",
		"items": ["🌻 sunflower", "🍅 tomato", "🪣 bucket", "🐌 snail", "🧺 basket", "🌧 watering can"],
		"questions": [
			{"q": "What did you NOT see in the garden?", "choices": ["A sunflower", "A bicycle", "A basket"], "answer": 1, "why": "There is no bicycle in the garden scene — everything else was there."},
			{"q": "Where is the snail?", "choices": ["On the tomato plant", "In the bucket", "Beside the sunflower"], "answer": 0, "why": "The snail sits on the tomato plant."},
		],
	},
]


func build_ui() -> void:
	_stack = make_header("Memory Palace", "Study the room, then answer from memory")
	_mistakes = 0
	_hints_used = 0
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Time.get_ticks_msec() % 100000000) + difficulty * 7
	var room: Dictionary = ROOMS[rng.randi_range(0, ROOMS.size() - 1)]
	_room = room

	var scene := PanelContainer.new()
	scene.add_theme_stylebox_override("panel", ThemeManager.card_style(20, Color("#FFF3E0"), Color("#F5A447")))
	var scene_box := VBoxContainer.new()
	scene_box.add_theme_constant_override("separation", 10)
	scene.add_child(scene_box)
	scene_box.add_child(ThemeManager.make_label(room["name"], 22, ThemeManager.INK, true))
	var items_text := ThemeManager.make_label("", 18, ThemeManager.INK)
	items_text.text = "  ·  ".join(room["items"])
	items_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scene_box.add_child(items_text)
	scene_box.add_child(ThemeManager.make_label("Look carefully — positions matter. The scene will disappear.", 13, ThemeManager.INK_SOFT))
	_stack.add_child(scene)

	_status_label = ThemeManager.make_label("Memorise…", 16, ThemeManager.INK, true)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stack.add_child(_status_label)
	_questions_box = VBoxContainer.new()
	_questions_box.add_theme_constant_override("separation", 10)
	_stack.add_child(_questions_box)
	var duration := maxf(4.0, 8.0 - float(difficulty) * 0.6)
	await get_tree().create_timer(duration).timeout
	if not is_instance_valid(scene):
		return
	scene.visible = false
	_status_label.text = "From memory:"
	_show_question(0)


var _room: Dictionary = {}
var _q_index := 0
var _correct_count := 0
var _mistakes := 0
var _hints_used := 0
var _stack: VBoxContainer
var _status_label: Label
var _questions_box: VBoxContainer


func _show_question(index: int) -> void:
	for child in _questions_box.get_children():
		child.queue_free()
	var questions: Array = _room.get("questions", [])
	if index >= questions.size():
		_finish()
		return
	_q_index = index
	var q: Dictionary = questions[index]
	_questions_box.add_child(ThemeManager.make_label(String(q["q"]), 19, ThemeManager.INK, true))
	var choices: Array = q["choices"]
	for i in range(choices.size()):
		var btn := ThemeManager.make_button(String(choices[i]), ThemeManager.dept_color("memory"))
		btn.custom_minimum_size = Vector2(0, 56)
		var choice_idx := i
		btn.pressed.connect(func() -> void: _on_choice(choice_idx, q))
		_questions_box.add_child(btn)
	var hint_btn := ThemeManager.make_button("Hint — show the room again", Color("#E8EBF7"), ThemeManager.INK)
	hint_btn.pressed.connect(func() -> void:
		_hints_used += 1
		_status_label.text = "Peek again — hint used."
		AudioManager.play_click()
		# Re-show questions summary by flashing the items via status is avoided;
		# a full re-show would restart the timer, so instead reveal a text cue.
		_questions_box.add_child(ThemeManager.make_label("Cue: " + " · ".join(_room.get("items", [])), 13, ThemeManager.INK_SOFT))
	)
	_questions_box.add_child(hint_btn)


func _on_choice(choice_idx: int, q: Dictionary) -> void:
	var answer := int(q.get("answer", 0))
	if choice_idx == answer:
		_correct_count += 1
		AudioManager.play_correct()
		_status_label.text = "Correct. " + String(q.get("why", ""))
	else:
		_mistakes += 1
		AudioManager.play_wrong()
		_status_label.text = "Not quite. " + String(q.get("why", ""))
	await get_tree().create_timer(1.2).timeout
	if is_instance_valid(_questions_box):
		_show_question(_q_index + 1)


func _finish() -> void:
	var total: int = (_room.get("questions", []) as Array).size()
	finish_session(_correct_count, total + _mistakes, _hints_used, _correct_count == total, "memory_palace")
	show_result_panel(_stack, "Room recalled!", [
		"You answered %d of %d questions correctly. Mistakes: %d." % [_correct_count, total, _mistakes],
		stars_for(_mistakes, _hints_used),
	], "")
	var again := ThemeManager.make_button("Another room", ThemeManager.dept_color("memory"))
	again.pressed.connect(func() -> void: start_game(department_id, difficulty))
	_stack.add_child(again)
	var back_btn := ThemeManager.make_button("Back to training", Color("#E8EBF7"), ThemeManager.INK)
	back_btn.pressed.connect(func() -> void: back_pressed.emit())
	_stack.add_child(back_btn)
