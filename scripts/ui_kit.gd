extends RefCounted
class_name KLUi

const INK := Color("#2b2118")
const PAPER := Color("#fbf3df")
const PAPER_DARK := Color("#efe1c0")
const GOLD := Color("#f4b93e")
const GREEN := Color("#4f9a52")
const RED := Color("#c94d3b")
const MUTED := Color("#7b6a54")
const SHADE := Color(0.13, 0.10, 0.07, 0.78)

static var _font: Font
static var _theme: Theme

# Font dibundel beserta emoji: export web tidak bisa memakai font sistem.
static func font() -> Font:
	if _font == null:
		var base: FontFile = load("res://assets/fonts/Baloo2-SemiBold.ttf")
		var emoji: FontFile = load("res://assets/fonts/NotoColorEmoji-subset.ttf")
		base.fallbacks = [emoji]
		_font = base
	return _font

static func style(color: Color, radius := 14, margin := 10, border := Color.TRANSPARENT) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(margin)
	if border.a > 0.0:
		s.border_color = border
		s.set_border_width_all(2)
	return s

static func theme() -> Theme:
	if _theme != null:
		return _theme
	_theme = Theme.new()
	_theme.default_font = font()
	_theme.default_font_size = 18
	_theme.set_color("font_color", "Label", INK)
	style_type("Button", GREEN, PAPER)
	style_type("OptionButton", PAPER_DARK, INK)
	for state in ["normal", "focus"]:
		_theme.set_stylebox(state, "LineEdit", style(Color.WHITE, 10, 10, Color("#cdb98d") if state == "normal" else GOLD))
	_theme.set_color("font_color", "LineEdit", INK)
	_theme.set_color("caret_color", "LineEdit", INK)
	_theme.set_color("font_placeholder_color", "LineEdit", Color("#a3937a"))
	_theme.set_stylebox("panel", "PanelContainer", style(PAPER))
	_theme.set_stylebox("background", "ProgressBar", style(Color(0, 0, 0, 0.28), 6, 0))
	_theme.set_stylebox("fill", "ProgressBar", style(GOLD, 6, 0))
	return _theme

static func style_type(type: String, fill: Color, text: Color) -> void:
	for entry in button_styles(fill):
		_theme.set_stylebox(entry[0], type, entry[1])
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		_theme.set_color(state, type, text)
	_theme.set_color("font_disabled_color", type, Color(INK, 0.45))

static func button_styles(fill: Color) -> Array:
	var normal := style(fill, 12, 8)
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	normal.border_color = fill.darkened(0.25)
	normal.border_width_bottom = 4
	var hover := normal.duplicate()
	hover.bg_color = fill.lightened(0.08)
	var pressed := normal.duplicate()
	pressed.bg_color = fill.darkened(0.1)
	pressed.border_width_bottom = 1
	var disabled := normal.duplicate()
	disabled.bg_color = Color("#d9ccae")
	disabled.border_color = Color("#c5b692")
	return [["normal", normal], ["hover", hover], ["pressed", pressed], ["disabled", disabled], ["focus", StyleBoxEmpty.new()]]

static func button(text: String, callback: Callable, fill := GREEN, text_color := PAPER, min_size := Vector2(0, 50)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS # supaya daftar bisa digeser dari atas tombol
	if fill != GREEN:
		for entry in button_styles(fill):
			b.add_theme_stylebox_override(entry[0], entry[1])
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(state, text_color)
	b.pressed.connect(func():
		KLSfx.play("tap")
		callback.call())
	return b

static func label(text: String, size := 18, color := INK, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

static func bar(color: Color, size := Vector2(74, 9)) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = size
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_stylebox_override("fill", style(color, 5, 0))
	b.add_theme_stylebox_override("background", style(Color(1, 1, 1, 0.2), 5, 0))
	return b
