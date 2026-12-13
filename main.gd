extends Control
## Think Fit entry point: splash, then the app shell with bottom navigation.
## Screens are built in code (see DESIGN_SYSTEM.md) to keep the mobile layout
## responsive to any screen size without a pile of .tscn files.

var _content: Control
var _nav_buttons: Dictionary = {}
var _current_tab := "home"
var _splash_done := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_splash()
	await get_tree().create_timer(1.4).timeout
	if not _splash_done:
		_finish_splash()


func _build_splash() -> void:
	var bg := ColorRect.new()
	bg.color = ThemeManager.BRAND_BLUE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := VBoxContainer.new()
	center.set_anchors_preset(Control.PRESET_CENTER)
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 10)
	add_child(center)
	var title := ThemeManager.make_label("think fit.", 56, Color.WHITE, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(title)
	var tag := ThemeManager.make_label("Train. Think. Improve.", 18, Color(1, 1, 1, 0.85))
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(tag)
	var studio := ThemeManager.make_label("error302 Studios", 13, Color(1, 1, 1, 0.6))
	studio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(studio)
	center.position = Vector2(-180, -90)
	center.custom_minimum_size = Vector2(360, 180)
	if not AppState.settings.get("reduced_motion", false):
		var tween := create_tween()
		tween.tween_property(center, "position:y", -110.0, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(center, "modulate:a", 1.0, 0.5)


func _finish_splash() -> void:
	_splash_done = true
	for child in get_children():
		child.queue_free()
	_build_shell()
	_show_tab("home")


func _build_shell() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	_content = Control.new()
	_content.custom_minimum_size = Vector2(0, 0)
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_content)

	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	nav.add_theme_constant_override("separation", 6)
	var nav_bg := PanelContainer.new()
	var nav_style := StyleBoxFlat.new()
	nav_style.bg_color = Color("#FFFFFF")
	nav_style.border_color = ThemeManager.LINE
	nav_style.set_border_width_all(1)
	nav_style.content_margin_left = 10
	nav_style.content_margin_right = 10
	nav_style.content_margin_top = 8
	nav_style.content_margin_bottom = 10
	nav_bg.add_theme_stylebox_override("panel", nav_style)
	nav_bg.add_child(nav)
	root.add_child(nav_bg)

	var tabs := [["home", "Home", "⌂"], ["train", "Train", "▶"], ["learn", "Learn", "☰"], ["progress", "Progress", "↗"], ["profile", "Profile", "●"]]
	for tab in tabs:
		var btn := Button.new()
		btn.text = "%s\n%s" % [tab[2], tab[1]]
		btn.add_theme_font_size_override("font_size", 12)
		btn.custom_minimum_size = Vector2(64, 56)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.focus_mode = Control.FOCUS_NONE
		var tid: String = tab[0]
		btn.pressed.connect(func() -> void: _show_tab(tid))
		nav.add_child(btn)
		_nav_buttons[tid] = btn
	_update_nav_highlight()


func _update_nav_highlight() -> void:
	for tid in _nav_buttons.keys():
		var btn: Button = _nav_buttons[tid]
		var active: bool = tid == _current_tab
		btn.add_theme_color_override("font_color", ThemeManager.BRAND_BLUE if active else ThemeManager.INK_SOFT)
		btn.add_theme_color_override("font_hover_color", ThemeManager.BRAND_BLUE if active else ThemeManager.INK_SOFT)
		btn.add_theme_color_override("font_pressed_color", ThemeManager.BRAND_BLUE)


func _show_tab(tab_id: String) -> void:
	_current_tab = tab_id
	_update_nav_highlight()
	for child in _content.get_children():
		child.queue_free()
	var screen: Control
	match tab_id:
		"home":
			screen = HomeScreen.new()
		"train":
			screen = TrainScreen.new()
		"learn":
			screen = LearnScreen.new()
		"progress":
			screen = ProgressScreen.new()
		"profile":
			screen = ProfileScreen.new()
		_:
			screen = HomeScreen.new()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_content.add_child(screen)
	screen.show_screen()
	if screen.has_signal("open_game"):
		screen.open_game.connect(func(game_id: String, dept_id: String, difficulty: int) -> void:
			_open_game(game_id, dept_id, difficulty)
		)
	if screen.has_signal("open_department"):
		screen.open_department.connect(func(dept_id: String) -> void:
			_open_department(dept_id)
		)
	if screen.has_signal("start_workout"):
		screen.start_workout.connect(func(difficulty: int) -> void:
			_start_workout(difficulty)
		)


func _open_game(game_id: String, dept_id: String, difficulty: int) -> void:
	_launch_game(game_id, dept_id, difficulty)


func _open_department(_dept_id: String) -> void:
	_show_tab("train")


func _start_workout(_difficulty: int) -> void:
	_show_tab("train")


func _launch_game(game_id: String, dept_id: String, difficulty: int) -> void:
	for child in _content.get_children():
		child.queue_free()
	var screen: Control
	match game_id:
		"math_grid":
			screen = MathGridScreen.new()
		"target_number":
			screen = TargetNumberScreen.new()
		"number_patterns":
			screen = NumberPatternsScreen.new()
		"equation_lab":
			screen = EquationLabScreen.new()
		"memory_grid":
			screen = MemoryGridScreen.new()
		"sequence_master":
			screen = SequenceMasterScreen.new()
		"memory_palace":
			screen = MemoryPalaceScreen.new()
		"route_recall":
			screen = RouteRecallScreen.new()
		"block_escape":
			screen = BlockEscapeScreen.new()
		"tower_master":
			screen = TowerMasterScreen.new()
		"logic_grid":
			screen = LogicGridScreen.new()
		"resource_architect":
			screen = ResourceArchitectScreen.new()
		"detective_files":
			screen = DetectiveFilesScreen.new()
		"logic_lab":
			screen = LogicLabScreen.new()
		"evidence_inspector":
			screen = EvidenceInspectorScreen.new()
		"decision_room":
			screen = DecisionRoomScreen.new()
		"symbol_hunter":
			screen = SymbolHunterScreen.new()
		"spot_change":
			screen = SpotChangeScreen.new()
		"focus_switch":
			screen = FocusSwitchScreen.new()
		"signal_match":
			screen = SignalMatchScreen.new()
		"shape_rotation":
			screen = ShapeRotationScreen.new()
		"tangram_studio":
			screen = TangramStudioScreen.new()
		"cube_challenge":
			screen = CubeChallengeScreen.new()
		"path_designer":
			screen = PathDesignerScreen.new()
		_:
			screen = HomeScreen.new()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_content.add_child(screen)
	if screen.has_method("start_game"):
		screen.call("start_game", dept_id, difficulty)
	elif screen.has_method("show_screen"):
		screen.show_screen()
	if screen.has_signal("back_pressed"):
		screen.back_pressed.connect(func() -> void: _show_tab("train"))
	if screen.has_signal("session_finished"):
		screen.session_finished.connect(func(result: Dictionary) -> void:
			AppState.record_result(result)
		)


func open_game(game_id: String, dept_id: String, difficulty: int) -> void:
	_launch_game(game_id, dept_id, difficulty)
