class_name DetectiveFilesScreen
extends GameScreenBase

const CASES := [
	{
		"title": "Case 1: The Missing Trophy",
		"story": "The school trophy vanished from the hall during lunch. Three students were near the hall: Ana, Ben and Cleo.",
		"evidence": [
			"CCTV shows Ana entering the hall at 12:05 and leaving at 12:07, hands empty.",
			"A muddy footprint by the trophy case matches Ben's shoe size.",
			"Cleo was seen in the library all lunch by two teachers.",
			"Ben told the head: 'I went to my locker, not the hall.' His locker is on the other side of school.",
			"A silver ribbon, torn from the trophy, was found in Ben's bag (he says someone planted it)."
		],
		"question": "Who took the trophy?",
		"choices": ["Ana", "Ben", "Cleo"],
		"answer": 1,
		"why": "Evidence points to Ben: his footprint size at the case, the ribbon from the trophy in his bag, and a story that puts him far from where the footprint was found. Ana's hands were empty on CCTV; Cleo has two adult witnesses. Note: this is still an inference — in a real case you'd need more evidence (search of his locker, the trophy itself) before a firm conclusion.",
	},
	{
		"title": "Case 2: The Borrowed Calculator",
		"story": "A calculator disappeared from Room 4. Four students stayed late: Dan, Ela, Finn and Gia.",
		"evidence": [
			"Only Dan can use the room's key card after 4pm.",
			"Ela's bag was searched: no calculator.",
			"Finn clocked in at the gym door at 4:10 and took a photo there.",
			"Gia borrowed a calculator from another student at 4:05 — brand: Casio, like the missing one.",
		],
		"question": "What does the evidence best support?",
		"choices": ["Dan definitely took it", "Gia probably borrowed a different calculator — evidence is not enough to conclude theft", "Finn took it"],
		"answer": 1,
		"why": "The evidence shows opportunity (Dan) and a similar calculator (Gia's), but neither proves theft. Finn has an alibi photo. The honest conclusion is 'not enough evidence yet' — check purchase records and whether Gia's calculator has the same serial damage.",
	},
	{
		"title": "Case 3: The Wet Floor",
		"story": "Someone tracked water across the library floor. The floor was mopped dry at 9:00.",
		"evidence": [
			"Wet footprints lead from the entrance to the fiction shelf.",
			"It stopped raining at 8:40; the entrance mat is dry.",
			"A dripping umbrella stands by the door — staff say it has leaked all week.",
			"No wet footprints lead back out.",
		],
		"question": "Most supported conclusion?",
		"choices": ["A visitor deliberately flooded the floor", "The leaking umbrella explains wet feet arriving at opening time", "The mop was used after 9:00"],
		"answer": 1,
		"why": "A known dripping umbrella at the entrance, wet prints beginning there, and a dry mat (rain had stopped) fit one arrival shortly after 9:00. No evidence supports deliberate flooding or a later mopping.",
	},
]

var _case: Dictionary = {}
var _mistakes := 0
var _hints_used := 0
var _stack: VBoxContainer
var _status_label: Label


func build_ui() -> void:
	_stack = make_header("Detective Files", "Conclusions must be supported by the evidence — nothing more")
	_mistakes = 0
	_hints_used = 0
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Time.get_ticks_msec() % 100000000) + difficulty * 31
	_case = CASES[rng.randi_range(0, CASES.size() - 1)]
	var case_data: Dictionary = _case

	var title := ThemeManager.make_label(String(case_data["title"]), 22, ThemeManager.INK, true)
	_stack.add_child(title)
	var story := ThemeManager.make_label(String(case_data["story"]), 16, ThemeManager.INK)
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stack.add_child(story)

	_stack.add_child(ThemeManager.make_label("Evidence:", 17, ThemeManager.INK, true))
	for line in case_data["evidence"]:
		var bullet := ThemeManager.make_label("•  " + String(line), 15, ThemeManager.INK)
		bullet.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_stack.add_child(bullet)

	_status_label = ThemeManager.make_label("", 15, ThemeManager.INK)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stack.add_child(_status_label)

	_stack.add_child(ThemeManager.make_label(String(case_data["question"]), 18, ThemeManager.INK, true))
	var choices: Array = case_data["choices"]
	for i in range(choices.size()):
		var btn := ThemeManager.make_button(String(choices[i]), ThemeManager.dept_color("critical"))
		btn.custom_minimum_size = Vector2(0, 54)
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var idx := i
		btn.pressed.connect(func() -> void: _on_choice(idx, case_data))
		_stack.add_child(btn)

	var hint := ThemeManager.make_button("Hint", Color("#E8EBF7"), ThemeManager.INK)
	hint.pressed.connect(func() -> void:
		_hints_used += 1
		_status_label.text = "Hint: cross out choices the evidence contradicts. If two remain, choose 'not enough evidence' when neither is proven."
	)
	_stack.add_child(hint)


func _on_choice(idx: int, case_data: Dictionary) -> void:
	var answer := int(case_data.get("answer", 0))
	if idx == answer:
		AudioManager.play_correct()
		_status_label.text = String(case_data.get("why", ""))
		finish_session(1, 1 + _mistakes, _hints_used, true, "detective_files")
		show_result_panel(_stack, "Case closed! 🔎", [
			stars_for(_mistakes, _hints_used),
			String(case_data.get("why", "")),
		], "")
		var again := ThemeManager.make_button("Next case", ThemeManager.dept_color("critical"))
		again.pressed.connect(func() -> void: start_game(department_id, difficulty))
		_stack.add_child(again)
		var back_btn := ThemeManager.make_button("Back to training", Color("#E8EBF7"), ThemeManager.INK)
		back_btn.pressed.connect(func() -> void: back_pressed.emit())
		_stack.add_child(back_btn)
	else:
		_mistakes += 1
		AudioManager.play_wrong()
		_status_label.text = "The evidence does not support that. Re-read each clue, then try again. Mistake counted."
