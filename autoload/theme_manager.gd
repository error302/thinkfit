extends Node
## Design system (spec section 16): brand colours, reusable styleboxes, buttons, labels.
## Colours are never the only feedback signal; text/symbols always accompany colour.

const BRAND_BLUE := Color("#4968F2")
const BACKGROUND := Color("#F5F6FC")
const CARD_WHITE := Color("#FFFFFF")
const INK := Color("#1D2440")
const INK_SOFT := Color("#5B6478")
const LINE := Color("#E3E6F2")

const DEPARTMENT_COLORS := {
	"arithmetic": Color("#4385F5"),
	"memory": Color("#9464E8"),
	"logic": Color("#F5A447"),
	"critical": Color("#25B5A1"),
	"focus": Color("#F16D79"),
	"spatial": Color("#35B6D4"),
}

const DEPARTMENT_NAMES := {
	"arithmetic": "Arithmetic",
	"memory": "Memory",
	"logic": "Logic & Problem-Solving",
	"critical": "Critical Thinking",
	"focus": "Focus & Attention",
	"spatial": "Spatial Reasoning",
}

const DEPARTMENT_ICONS := {
	"arithmetic": "+−×",
	"memory": "◧",
	"logic": "⚙",
	"critical": "◎",
	"focus": "🎯",
	"spatial": "◆",
}


func text_scale() -> float:
	return clampf(float(AppState.settings.get("text_scale", 1.0)), 0.8, 1.5)


func high_contrast() -> bool:
	return bool(AppState.settings.get("high_contrast", false))


func scaled(size: int) -> int:
	return maxi(1, int(round(float(size) * text_scale())))


func scaled_size(v: Vector2) -> Vector2:
	# Grow fixed cell/button sizes with the text, width capped at the
	# 540-wide design width so grids still fit one row.
	var s := text_scale()
	return Vector2(minf(v.x * s, 504.0), v.y * s)


func ink() -> Color:
	return Color.BLACK if high_contrast() else INK


func ink_soft() -> Color:
	return Color.BLACK if high_contrast() else INK_SOFT


func line_color() -> Color:
	return INK if high_contrast() else LINE


func _contrast_color(color: Color) -> Color:
	# In high contrast, coloured text is darkened until it reads clearly
	# on a light card. White text (on coloured fills) stays white.
	if not high_contrast():
		return color
	if color.is_equal_approx(Color.WHITE):
		return color
	var out := color
	var guard := 0
	while _lum(out) > 0.42 and guard < 8:
		out = out.darkened(0.25)
		guard += 1
	return out


func _lum(c: Color) -> float:
	return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b


func text_color(color: Color) -> Color:
	# For code that sets font colours by hand (game states, marks).
	return _contrast_color(color)


func dept_color(dept_id: String) -> Color:
	return DEPARTMENT_COLORS.get(dept_id, BRAND_BLUE)


func make_label(text: String, size: int = 16, color: Color = INK, bold: bool = false) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", scaled(size))
	label.add_theme_color_override("font_color", _contrast_color(color))
	if bold or high_contrast():
		label.add_theme_constant_override("outline_size", 1)
		label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.08))
	return label


func card_style(radius: int = 20, bg: Color = CARD_WHITE, border: Color = LINE) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	var fill := bg
	if high_contrast() and not bg.is_equal_approx(CARD_WHITE) and not bg.is_equal_approx(LINE):
		# Large coloured cards (e.g. Home workout card): darken so their
		# white text stays readable. Light tints are left alone.
		fill = _darken_for_white_text(bg)
	style.bg_color = Color.WHITE if high_contrast() and bg.is_equal_approx(CARD_WHITE) else fill
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	style.border_color = line_color() if high_contrast() and border.is_equal_approx(LINE) else border
	style.set_border_width_all(2 if high_contrast() and border.is_equal_approx(LINE) else 1)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	style.shadow_color = Color(0.16, 0.2, 0.42, 0.08)
	style.shadow_size = 6
	style.shadow_offset = Vector2(0, 3)
	return style


func _darken_for_white_text(bg: Color) -> Color:
	# Darken a coloured fill until white text reads well on it. Light
	# grey/blue fills (used with dark text) are left alone.
	if _lum(bg) > 0.55:
		return bg
	var fill := bg
	var guard := 0
	while _lum(fill) > 0.30 and guard < 6:
		fill = fill.darkened(0.18)
		guard += 1
	return fill


func button_style(bg: Color, radius: int = 16) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = _darken_for_white_text(bg) if high_contrast() else bg
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	return style


func make_button(text: String, bg: Color = BRAND_BLUE, fg: Color = Color.WHITE, font_size: int = 17) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_size_override("font_size", scaled(font_size))
	button.add_theme_color_override("font_color", fg)
	button.add_theme_color_override("font_hover_color", fg)
	button.add_theme_color_override("font_pressed_color", fg)
	button.add_theme_stylebox_override("normal", button_style(bg))
	button.add_theme_stylebox_override("hover", button_style(bg.lightened(0.08)))
	button.add_theme_stylebox_override("pressed", button_style(bg.darkened(0.10)))
	button.add_theme_stylebox_override("focus", button_style(bg.lightened(0.04)))
	button.custom_minimum_size = Vector2(0, scaled(52))
	button.focus_mode = Control.FOCUS_ALL
	return button


func make_chip(text: String, bg: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", scaled(13))
	label.add_theme_color_override("font_color", Color.WHITE)
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.corner_radius_top_left = 999
	style.corner_radius_top_right = 999
	style.corner_radius_bottom_left = 999
	style.corner_radius_bottom_right = 999
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 5
	style.content_margin_bottom = 6
	label.add_theme_stylebox_override("normal", style)
	return label
