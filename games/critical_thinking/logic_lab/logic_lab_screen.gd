class_name LogicLabScreen
extends GameScreenBase

const QUESTIONS := [
	{
		"q": "All cats are mammals. Whiskers is a cat. What follows?",
		"choices": ["Whiskers is a mammal", "All mammals are cats", "Whiskers is not a mammal"],
		"answer": 0,
		"why": "Valid deduction: cats ⊂ mammals, and Whiskers is in the cat set, so Whiskers is in the mammal set. choice 2 reverses the direction — a common fallacy.",
	},
	{
		"q": "If it rains, the pitch gets wet. The pitch is wet. What follows?",
		"choices": ["It must have rained", "It may have rained — something else (a hose, sprinklers) could also wet the pitch", "It definitely did not rain"],
		"answer": 1,
		"why": "Only the forward direction is guaranteed (rain → wet). Wet pitch does not prove rain; this is affirming the consequent. The honest answer: possibly rained, not proven.",
	},
	{
		"q": "Every student in class 3B passed the quiz. Mara is in class 3B. So:",
		"choices": ["Mara failed", "Mara passed", "Nothing can be concluded"],
		"answer": 1,
		"why": "Universal statement plus membership gives the conclusion directly. This is textbook modus ponens.",
	},
	{
		"q": "A shop claims: 'Our shampoo helped 9 out of 10 users grow longer hair in a month.' What is the strongest criticism?",
		"choices": ["Hair cannot grow longer in a month", "No control group, no blinding, no definition of 'helped' — the claim is untested", "Shampoo never works"],
		"answer": 1,
		"why": "Good evidence needs a comparison group, a measurable outcome defined in advance, and protection against expectation effects. Size alone doesn't fix design flaws.",
	},
	{
		"q": "Ice-cream sales and sunburn both rise in summer. Therefore ice cream causes sunburn. The error is:",
		"choices": ["Affirming the consequent", "Confusing correlation with causation (a third factor drives both)", "Circular reasoning"],
		"answer": 1,
		"why": "Summer heat drives both. When two things move together, always ask what else changed at the same time before claiming cause and effect.",
	},
]

var _mistakes := 0
var _hints_used := 0
var _stack: VBoxContainer
var _status_label: Label
var _question: Dictionary = {}


func build_ui() -> void:
	_stack = make_header("Logic Lab", "Valid reasoning, fallacies and counterexamples")
	_mistakes = 0
	_hints_used = 0
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Time.get_ticks_msec() % 100000000) + difficulty * 13
	_question = QUESTIONS[rng.randi_range(0, QUESTIONS.size() - 1)]
	var q: Dictionary = _question
	var prompt := ThemeManager.make_label(String(q["q"]), 19, ThemeManager.INK, true)
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stack.add_child(prompt)
	_status_label = ThemeManager.make_label("", 15, ThemeManager.INK)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stack.add_child(_status_label)
	var choices: Array = q["choices"]
	for i in range(choices.size()):
		var btn := ThemeManager.make_button(String(choices[i]), ThemeManager.dept_color("critical"))
		btn.custom_minimum_size = Vector2(0, 58)
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var idx := i
		btn.pressed.connect(func() -> void: _on_choice(idx, q))
		_stack.add_child(btn)
	var hint := ThemeManager.make_button("Hint", Color("#E8EBF7"), ThemeManager.INK)
	hint.pressed.connect(func() -> void:
		_hints_used += 1
		_status_label.text = "Hint: check the direction. 'If A then B' plus 'B' does not prove A. And 'all A are B' does not make all B into A."
	)
	_stack.add_child(hint)


func _on_choice(idx: int, q: Dictionary) -> void:
	if idx == int(q.get("answer", 0)):
		AudioManager.play_correct()
		finish_session(1, 1 + _mistakes, _hints_used, true, "logic_lab")
		show_result_panel(_stack, "Sound reasoning! ◎", [
			stars_for(_mistakes, _hints_used),
			String(q.get("why", "")),
		], "")
		var again := ThemeManager.make_button("Next question", ThemeManager.dept_color("critical"))
		again.pressed.connect(func() -> void: start_game(department_id, difficulty))
		_stack.add_child(again)
		var back_btn := ThemeManager.make_button("Back to training", Color("#E8EBF7"), ThemeManager.INK)
		back_btn.pressed.connect(func() -> void: back_pressed.emit())
		_stack.add_child(back_btn)
	else:
		_mistakes += 1
		AudioManager.play_wrong()
		_status_label.text = "That conclusion does not follow. Look for the direction error or the missing evidence. Mistake counted."
