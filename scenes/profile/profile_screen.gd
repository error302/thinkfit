class_name ProfileScreen
extends Control

signal open_game(game_id: String, dept_id: String, difficulty: int)
signal open_department(dept_id: String)
signal start_workout


func show_screen() -> void:
	for child in get_children():
		child.queue_free()
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	scroll.add_child(body)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	body.add_child(margin)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 14)
	margin.add_child(stack)

	stack.add_child(ThemeManager.make_label("Profile", 28, ThemeManager.ink(), true))
	stack.add_child(ThemeManager.make_label("Rank: %s · Level %d · %d XP" % [AppState.get_rank(), AppState.get_level(), AppState.get_xp()], 15, ThemeManager.ink_soft()))

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 10)
	var name_edit := LineEdit.new()
	name_edit.text = String(AppState.profile.get("display_name", "Player"))
	name_edit.placeholder_text = "Display name"
	name_edit.add_theme_font_size_override("font_size", ThemeManager.scaled(16))
	name_edit.add_theme_color_override("font_color", ThemeManager.ink())
	name_edit.add_theme_color_override("font_placeholder_color", ThemeManager.ink_soft())
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.custom_minimum_size = ThemeManager.scaled_size(Vector2(0, 48))
	name_row.add_child(name_edit)
	var save_name := ThemeManager.make_button("Save", ThemeManager.BRAND_BLUE)
	save_name.custom_minimum_size = ThemeManager.scaled_size(Vector2(90, 48))
	save_name.pressed.connect(func() -> void:
		AppState.profile["display_name"] = name_edit.text.strip_edges() if name_edit.text.strip_edges() != "" else "Player"
		AppState.save()
		AudioManager.play_click()
	)
	name_row.add_child(save_name)
	stack.add_child(name_row)

	stack.add_child(ThemeManager.make_label("Settings", 20, ThemeManager.ink(), true))
	stack.add_child(_toggle_row("Sound effects", "sound_on"))
	stack.add_child(_toggle_row("Haptics (vibration)", "haptics"))
	stack.add_child(_toggle_row("Reduced motion", "reduced_motion"))
	stack.add_child(_toggle_row("High contrast", "high_contrast"))

	stack.add_child(ThemeManager.make_label(Tr.t("Language"), 16, ThemeManager.ink(), true))
	var lang_row := HBoxContainer.new()
	lang_row.add_theme_constant_override("separation", 8)
	for pair in [["en", "English"], ["sw", "Kiswahili"]]:
		var code := String(pair[0])
		var label_txt := String(pair[1])
		var lb := ThemeManager.make_button(label_txt, ThemeManager.BRAND_BLUE if String(AppState.settings.get("language", "en")) == code else Color("#D8DCEC"), Color.WHITE if String(AppState.settings.get("language", "en")) == code else ThemeManager.ink())
		var c := code
		lb.pressed.connect(func() -> void:
			AppState.settings["language"] = c
			AppState.save()
		)
		lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lang_row.add_child(lb)
	stack.add_child(lang_row)
	stack.add_child(ThemeManager.make_label("Text size", 16, ThemeManager.ink(), true))
	var text_row := HBoxContainer.new()
	text_row.add_theme_constant_override("separation", 8)
	for size_value in [0.9, 1.0, 1.15, 1.3]:
		var b := ThemeManager.make_button("%d%%" % int(size_value * 100.0), ThemeManager.BRAND_BLUE if is_equal_approx(float(AppState.settings.get("text_scale", 1.0)), size_value) else Color("#D8DCEC"), Color.WHITE if is_equal_approx(float(AppState.settings.get("text_scale", 1.0)), size_value) else ThemeManager.ink())
		var v: float = float(size_value)
		b.pressed.connect(func() -> void:
			AppState.settings["text_scale"] = v
			AppState.save()
			# AppState.settings_changed rebuilds this screen (see main.gd).
		)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_row.add_child(b)
	stack.add_child(text_row)

	stack.add_child(ThemeManager.make_label("Your data", 20, ThemeManager.ink(), true))
	stack.add_child(ThemeManager.make_label("Think Fit works fully offline. Your progress stays on this device. No account, no tracking.", 14, ThemeManager.ink_soft()))
	var export_btn := ThemeManager.make_button("Export progress", Color("#25B5A1"))
	export_btn.pressed.connect(func() -> void:
		var text := JSON.stringify({"profile": AppState.profile, "settings": AppState.settings}, "\t")
		var file := FileAccess.open("user://thinkfit_export.json", FileAccess.WRITE)
		if file != null:
			file.store_string(text)
			file.close()
			AudioManager.play_correct()
	)
	stack.add_child(export_btn)

	var reset_btn := ThemeManager.make_button("Reset all progress", Color("#F16D79"))
	reset_btn.pressed.connect(func() -> void:
		AppState.reset_all_data()
		show_screen()
	)
	stack.add_child(reset_btn)

	stack.add_child(ThemeManager.make_label("About", 20, ThemeManager.ink(), true))
	stack.add_child(ThemeManager.make_label("Think Fit by error302 Studios. Train. Think. Improve. Recreational mental exercises — Think Fit does not measure IQ or diagnose any condition.", 14, ThemeManager.ink_soft()))
	stack.add_child(ThemeManager.make_label("Package: com.error302studios.thinkfit (provisional)", 13, ThemeManager.ink_soft()))


func _toggle_row(title: String, key: String) -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", ThemeManager.card_style(16))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)
	var label := ThemeManager.make_label(title, 16, ThemeManager.ink())
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var toggle := CheckBox.new()
	toggle.add_theme_font_size_override("font_size", ThemeManager.scaled(16))
	toggle.add_theme_color_override("font_color", ThemeManager.ink())
	toggle.button_pressed = bool(AppState.settings.get(key, false))
	toggle.custom_minimum_size = ThemeManager.scaled_size(Vector2(52, 44))
	toggle.toggled.connect(func(on: bool) -> void:
		AppState.settings[key] = on
		AppState.save()
		AudioManager.play_click()
		# high_contrast changes rebuild this screen via settings_changed.
	)
	row.add_child(toggle)
	return panel
