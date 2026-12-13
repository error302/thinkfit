class_name DecisionRoomScreen
extends GameScreenBase

const SCENARIOS := [
	{
		"title": "The School Fair Budget",
		"story": "You have KSh 1,000 for the fair. Options: (A) decorations, KSh 400, sure to look good; (B) a raffle prize, KSh 300, might raise KSh 900 or nothing; (C) extra drinks, KSh 500, sure to sell for KSh 700.",
		"question": "A sensible plan under uncertainty is:",
		"choices": [
			"All on the raffle — highest possible return",
			"Mix: drinks (sure profit) + decorations, keep KSh 100 spare; skip the gamble",
			"Nothing can be decided — all choices are equal",
		],
		"answer": 1,
		"why": "Good decisions balance sure gains against gambles and keep a buffer. The raffle's expected value is unknown (no probability given), so treating it as certain money is a reasoning error.",
	},
	{
		"title": "Choosing a Study Method",
		"story": "Exam in 5 days. Method 1: re-read notes (feels easy, weak retention). Method 2: self-quizzing (harder now, much better retention in tests). Method 3: Cram everything the night before.",
		"question": "Best-supported choice?",
		"choices": [
			"Re-reading — it feels most productive",
			"Self-quizzing spread over the 5 days",
			"Cramming — maximum freshness",
		],
		"answer": 1,
		"why": "Decades of learning research: retrieval practice and spacing beat re-reading and cramming for retention. Feeling easy is a poor guide to learning.",
	},
	{
		"title": "The Shared Charger",
		"story": "One charger, three people. Phone A: 5% battery, owner needs maps home. Phone B: 40%, owner is at home all evening. Phone C: 80%, owner asleep.",
		"question": "Fairest efficient order?",
		"choices": [
			"Random order",
			"A first (urgent need), then B, then C",
			"C first — fill it to 100%",
		],
		"answer": 1,
		"why": "Prioritise by need and deadline: A faces a hard cutoff (maps home), B has hours, C is nearly full. Efficiency here means waiting time where it costs least.",
	},
]

var _mistakes := 0
var _hints_used := 0
var _stack: VBoxContainer
var _status_label: Label


func build_ui() -> void:
	_stack = make_header("Decision Room", "Weigh trade-offs. Some choices are gambles — treat them that way")
	_mistakes = 0
	_hints_used = 0
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Time.get_ticks_msec() % 100000000) + difficulty * 37
	var scenario: Dictionary = SCENARIOS[rng.randi_range(0, SCENARIOS.size() - 1)]

	_stack.add_child(ThemeManager.make_label(String(scenario["title"]), 20, ThemeManager.INK, true))
	var story := ThemeManager.make_label(String(scenario["story"]), 16, ThemeManager.INK)
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stack.add_child(story)
	_status_label = ThemeManager.make_label("", 15, ThemeManager.INK)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stack.add_child(_status_label)
	_stack.add_child(ThemeManager.make_label(String(scenario["question"]), 17, ThemeManager.INK, true))
	var choices: Array = scenario["choices"]
	for i in range(choices.size()):
		var btn := ThemeManager.make_button(String(choices[i]), ThemeManager.dept_color("critical"))
		btn.custom_minimum_size = Vector2(0, 60)
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var idx := i
		btn.pressed.connect(func() -> void: _on_choice(idx, scenario))
		_stack.add_child(btn)
	var hint := ThemeManager.make_button("Hint", Color("#E8EBF7"), ThemeManager.INK)
	hint.pressed.connect(func() -> void:
		_hints_used += 1
		_status_label.text = "Hint: separate sure outcomes from gambles. If no probability is given, do not treat the gamble as certain."
	)
	_stack.add_child(hint)


func _on_choice(idx: int, scenario: Dictionary) -> void:
	if idx == int(scenario.get("answer", 0)):
		AudioManager.play_correct()
		finish_session(1, 1 + _mistakes, _hints_used, true, "decision_room")
		show_result_panel(_stack, "Well weighed! ⚖️", [
			stars_for(_mistakes, _hints_used),
			String(scenario.get("why", "")),
		], "")
		var again := ThemeManager.make_button("Next decision", ThemeManager.dept_color("critical"))
		again.pressed.connect(func() -> void: start_game(department_id, difficulty))
		_stack.add_child(again)
		var back_btn := ThemeManager.make_button("Back to training", Color("#E8EBF7"), ThemeManager.INK)
		back_btn.pressed.connect(func() -> void: back_pressed.emit())
		_stack.add_child(back_btn)
	else:
		_mistakes += 1
		AudioManager.play_wrong()
		_status_label.text = "Re-weigh the options: what is certain, what is a gamble, and what does each choice cost if wrong? Mistake counted."
