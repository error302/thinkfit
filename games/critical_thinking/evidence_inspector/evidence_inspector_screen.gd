class_name EvidenceInspectorScreen
extends GameScreenBase

const SCENARIOS := [
	{
		"claim": "Claim: 'Students who eat breakfast score higher in maths.'",
		"evidence": "A school tracked 400 students for a term. Breakfast eaters averaged 78%, skippers 71%. Students who eat breakfast also tend to live nearer school and have parents who help with homework.",
		"question": "What is the best judgement?",
		"choices": ["Proven: breakfast causes higher scores", "Correlation shown; other factors (distance, parental help) could explain it — causation not proven", "Disproven: skip breakfast instead"],
		"answer": 1,
		"why": "A real association with a plausible confounder is not proof of cause. Better: compare similar students, or run a trial where breakfast is provided randomly.",
	},
	{
		"claim": "Claim: 'This study proves the new textbook works.'",
		"evidence": "One class of 12 used the book for a week; scores rose 5%. No other class was compared. The teacher also changed homework that week.",
		"question": "What is the best judgement?",
		"choices": ["Proven — scores went up", "Insufficient: tiny sample, no comparison group, and homework changed too", "The book is harmful"],
		"answer": 1,
		"why": "Too many moving parts: practice effects, novelty, teacher enthusiasm and the homework change could all explain a 5% rise in 12 students.",
	},
	{
		"claim": "Claim: 'Most accidents happen near home, so driving near home is the most dangerous.'",
		"evidence": "70% of reported accidents occur within 5 km of home. Drivers also spend most trips — and most time — near home.",
		"question": "What is the best judgement?",
		"choices": ["True: near home is most dangerous per trip", "Misleading: need accidents per kilometre or per trip; exposure matters", "False: accidents never happen near home"],
		"answer": 1,
		"why": "Base rates: if 70% of distance is near home, 70% of accidents there could mean equal risk everywhere. Always divide by exposure.",
	},
]

var _mistakes := 0
var _hints_used := 0
var _stack: VBoxContainer
var _status_label: Label


func build_ui() -> void:
	_stack = make_header("Evidence Inspector", "Does the evidence support the claim?")
	_mistakes = 0
	_hints_used = 0
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Time.get_ticks_msec() % 100000000) + difficulty * 29
	var scenario: Dictionary = SCENARIOS[rng.randi_range(0, SCENARIOS.size() - 1)]

	var claim := ThemeManager.make_label(String(scenario["claim"]), 19, ThemeManager.INK, true)
	claim.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stack.add_child(claim)
	var ev := ThemeManager.make_label(String(scenario["evidence"]), 16, ThemeManager.INK)
	ev.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stack.add_child(ev)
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
		_status_label.text = "Hint: ask three questions — Was there a comparison? Was the sample big enough? Is there another explanation?"
	)
	_stack.add_child(hint)


func _on_choice(idx: int, scenario: Dictionary) -> void:
	if idx == int(scenario.get("answer", 0)):
		AudioManager.play_correct()
		finish_session(1, 1 + _mistakes, _hints_used, true, "evidence_inspector")
		show_result_panel(_stack, "Sharp inspection! 🔍", [
			stars_for(_mistakes, _hints_used),
			String(scenario.get("why", "")),
		], "")
		var again := ThemeManager.make_button("Next scenario", ThemeManager.dept_color("critical"))
		again.pressed.connect(func() -> void: start_game(department_id, difficulty))
		_stack.add_child(again)
		var back_btn := ThemeManager.make_button("Back to training", Color("#E8EBF7"), ThemeManager.INK)
		back_btn.pressed.connect(func() -> void: back_pressed.emit())
		_stack.add_child(back_btn)
	else:
		_mistakes += 1
		AudioManager.play_wrong()
		_status_label.text = "That judgement goes beyond the evidence. Look for confounders, base rates or missing comparisons. Mistake counted."
