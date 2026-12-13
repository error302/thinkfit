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


func ink() -> Color:
	return Color.BLACK if high_contrast() else INK


func ink_soft() -> Color:
	return Color.BLACK if high_contrast() else INK_SOFT


func line_color() -> Color:
	return INK if high_contrast() else LINE


func _contrast_color(color: Color) -> Color:
	if not high_contrast():
		return color
	if color.is_equal_approx(Color.WHITE):
		return color
	if color.r < 0.98 and color.g < 0.98 and color.b < 0.98:
		return Color.BLACK
	return color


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
	style.bg_color = Color.WHITE if high_contrast() and bg.is_equal_approx(CARD_WHITE) else bg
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


func button_style(bg: Color, radius: int = 16) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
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
	button.custom_minimum_size = Vector2(0, 52)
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
