extends RefCounted
class_name KLUi

# Gaya: kartu gelap, aksen kuning, judul tebal miring.
const INK := Color("#eef1f5")
const PAPER := Color("#12161d")
const PAPER_DARK := Color("#222a36")
const GOLD := Color("#ffc81f")
const GREEN := Color("#4cc47a")
const RED := Color("#ff6a57")
const MUTED := Color("#9aa6b5")
const SHADE := Color(0.05, 0.065, 0.09, 0.80)

static var _font: Font
static var _theme: Theme

static var _bold: Font
static var _title: Font

# Font dibundel beserta emoji: export web tidak bisa memakai font sistem.
static func font() -> Font:
	if _font == null:
		_font = _load("PlusJakartaSans-600")
	return _font

static func bold() -> Font:
	if _bold == null:
		_bold = _load("PlusJakartaSans-800")
	return _bold

static func title_font() -> Font:
	if _title == null:
		_title = _load("PlusJakartaSans-800Italic")
	return _title

static func _load(name: String) -> Font:
	var base: FontFile = load("res://assets/fonts/%s.ttf" % name)
	var emoji: FontFile = load("res://assets/fonts/NotoColorEmoji-subset.ttf")
	base.fallbacks = [emoji]
	return base

# Kartu misi: gelap dengan garis kuning di kiri.
static func edge(color := GOLD, fill := SHADE, margin := 10) -> StyleBoxFlat:
	var s := style(fill, 5, margin)
	s.border_color = color
	s.border_width_left = 4
	s.content_margin_left = margin + 4
	return s

static func style(color: Color, radius := 14, margin := 10, border := Color.TRANSPARENT) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(margin)
	if border.a > 0.0:
		s.border_color = border
		s.set_border_width_all(1)
	return s

static func theme() -> Theme:
	if _theme != null:
		return _theme
	_theme = Theme.new()
	_theme.default_font = font()
	_theme.default_font_size = 17
	_theme.set_color("font_color", "Label", INK)
	style_type("Button", GOLD, PAPER)
	_theme.set_font("font", "Button", bold())
	style_type("OptionButton", PAPER_DARK, INK)
	for state in ["normal", "focus"]:
		_theme.set_stylebox(state, "LineEdit", style(Color("#1b222d"), 7, 10, Color("#3a4656") if state == "normal" else GOLD))
	_theme.set_color("font_color", "LineEdit", INK)
	_theme.set_color("caret_color", "LineEdit", INK)
	_theme.set_color("font_placeholder_color", "LineEdit", Color("#75818f"))
	_theme.set_stylebox("panel", "PanelContainer", style(PAPER, 10))
	_theme.set_stylebox("background", "ProgressBar", style(Color(1, 1, 1, 0.14), 3, 0))
	_theme.set_stylebox("fill", "ProgressBar", style(GOLD, 3, 0))
	return _theme

static func style_type(type: String, fill: Color, text: Color) -> void:
	for entry in button_styles(fill):
		_theme.set_stylebox(entry[0], type, entry[1])
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		_theme.set_color(state, type, text)
	_theme.set_color("font_disabled_color", type, Color(INK, 0.45))

static func button_styles(fill: Color) -> Array:
	var normal := style(fill, 7, 8)
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	var hover := normal.duplicate()
	hover.bg_color = fill.lightened(0.12)
	var pressed := normal.duplicate()
	pressed.bg_color = fill.darkened(0.18)
	var disabled := normal.duplicate()
	disabled.bg_color = Color("#2a3340")
	return [["normal", normal], ["hover", hover], ["pressed", pressed], ["disabled", disabled], ["focus", StyleBoxEmpty.new()]]

static func button(text: String, callback: Callable, fill := GOLD, text_color := PAPER, min_size := Vector2(0, 50), b: Button = null) -> Button:
	if b == null:
		b = Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS # supaya daftar bisa digeser dari atas tombol
	if fill != GOLD:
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

static func heading(text: String, size := 26, color := INK) -> Label:
	var l := label(text, size, color)
	l.add_theme_font_override("font", title_font())
	return l

static func bar(color: Color, size := Vector2(74, 9)) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = size
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_stylebox_override("fill", style(color, 3, 0))
	b.add_theme_stylebox_override("background", style(Color(1, 1, 1, 0.16), 3, 0))
	return b
