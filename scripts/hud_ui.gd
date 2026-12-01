extends Control
class_name KLHudUI

# HUD ringan bergaya realistis: hanya StyleBoxFlat + Label (tanpa tekstur).
const C_PANEL := Color(0.10, 0.08, 0.06, 0.80)
const C_BORDER := Color(0.96, 0.79, 0.27, 1.0)
const C_YELLOW := Color("#F6C945")
const C_TEXT := Color("#FFF4DC")
const C_SUB := Color("#5FB8E8")
const C_DARK := Color("#1E1A16")

var clock_label: Label
var date_label: Label
var place_label: Label
var stars_label: Label
var energy_label: Label
var energy_bar: ProgressBar
var rank_label: Label
var mission_count: Label
var mission_title_label: Label
var mission_desc_label: Label
var mission_due_label: Label
var mission_body: VBoxContainer
var place_pill: PanelContainer
var place_pill_label: Label
var action_button: Button
var phone_badge: Label

var on_menu: Callable
var on_phone: Callable
var on_action: Callable

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_top_left()
	_build_top_right()
	_build_mission()
	_build_phone()
	_build_place_pill()
	_build_action()

func _style(fill: Color, border: Color, bw: int, radius: int, margin: int = 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = margin + 2
	s.content_margin_right = margin + 2
	s.content_margin_top = margin - 2
	s.content_margin_bottom = margin - 2
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 4
	s.shadow_offset = Vector2(0, 2)
	return s

func _label(text: String, size: int, color: Color, parent: Node) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
	l.add_theme_constant_override("outline_size", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func _build_top_left() -> void:
	var card := PanelContainer.new()
	card.position = Vector2(14, 12)
	card.add_theme_stylebox_override("panel", _style(C_PANEL, Color(1, 1, 1, 0.06), 1, 16, 12))
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	card.add_child(row)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", -2)
	row.add_child(left)
	clock_label = _label("07.00", 34, Color.WHITE, left)
	date_label = _label("SENIN, HARI 1", 15, C_TEXT, left)
	place_label = _label("DESA SUKAMAJU", 13, C_SUB, left)

	var mid := VBoxContainer.new()
	mid.add_theme_constant_override("separation", 4)
	row.add_child(mid)
	_label("REPUTASI WARUNG", 12, C_YELLOW, mid)
	stars_label = _label("★★★★★", 22, Color("#8A7A4A"), mid)

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 6)
	row.add_child(right)
	energy_label = _label("ENERGI 100%", 12, C_TEXT, right)
	energy_bar = ProgressBar.new()
	energy_bar.custom_minimum_size = Vector2(150, 12)
	energy_bar.max_value = 100
	energy_bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.14)
	bg.set_corner_radius_all(6)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#5ED06F")
	fill.set_corner_radius_all(6)
	energy_bar.add_theme_stylebox_override("background", bg)
	energy_bar.add_theme_stylebox_override("fill", fill)
	right.add_child(energy_bar)

func _build_top_right() -> void:
	var box := HBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	box.offset_left = -330
	box.offset_right = -14
	box.offset_top = 12
	box.add_theme_constant_override("separation", 10)
	add_child(box)

	var rank_card := PanelContainer.new()
	rank_card.add_theme_stylebox_override("panel", _style(C_PANEL, Color(1, 1, 1, 0.06), 1, 14, 8))
	rank_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(rank_card)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", -2)
	rank_card.add_child(rv)
	_label("PERINGKAT", 11, C_YELLOW, rv)
	rank_label = _label("🏆 #1", 20, C_TEXT, rv)

	var menu := Button.new()
	menu.text = "☰"
	menu.custom_minimum_size = Vector2(56, 52)
	menu.add_theme_font_size_override("font_size", 26)
	menu.add_theme_color_override("font_color", C_DARK)
	var ms := _style(C_YELLOW, Color("#B8901C"), 2, 14, 6)
	menu.add_theme_stylebox_override("normal", ms)
	menu.add_theme_stylebox_override("hover", ms)
	menu.add_theme_stylebox_override("pressed", _style(Color("#D9AE2E"), Color("#B8901C"), 2, 14, 6))
	menu.pressed.connect(func(): if on_menu.is_valid(): on_menu.call())
	box.add_child(menu)

func _build_mission() -> void:
	var card := PanelContainer.new()
	card.position = Vector2(14, 118)
	card.custom_minimum_size = Vector2(330, 0)
	card.add_theme_stylebox_override("panel", _style(C_PANEL, Color(1, 1, 1, 0.06), 1, 14, 12))
	add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	v.add_child(head)
	var title := _label("◆ MISI", 17, C_YELLOW, head)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mission_count = _label("0/31", 13, C_TEXT, head)
	var toggle := Button.new()
	toggle.text = "▾"
	toggle.flat = true
	toggle.add_theme_color_override("font_color", C_TEXT)
	toggle.pressed.connect(func(): mission_body.visible = not mission_body.visible)
	head.add_child(toggle)

	mission_body = VBoxContainer.new()
	mission_body.add_theme_constant_override("separation", 4)
	v.add_child(mission_body)
	var badge := PanelContainer.new()
	badge.add_theme_stylebox_override("panel", _style(C_YELLOW, C_YELLOW, 0, 10, 4))
	badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mission_body.add_child(badge)
	_label("MISI UTAMA", 11, C_DARK, badge).add_theme_constant_override("outline_size", 0)
	mission_title_label = _label("Mulai Bekerja", 16, C_YELLOW, mission_body)
	mission_desc_label = _label("", 14, C_TEXT, mission_body)
	mission_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mission_desc_label.custom_minimum_size.x = 290
	mission_due_label = _label("", 12, C_SUB, mission_body)

func _build_phone() -> void:
	var phone := PanelContainer.new()
	phone.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	phone.offset_left = -78
	phone.offset_right = -16
	phone.offset_top = -40
	phone.offset_bottom = 70
	phone.add_theme_stylebox_override("panel", _style(Color("#1B1B1F"), Color("#55555F"), 2, 12, 6))
	add_child(phone)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	phone.add_child(v)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 3)
	v.add_child(grid)
	var cols := [Color("#4CC764"), Color("#4CA7F0"), Color("#F5A53D"), Color("#9B6DF0"), Color("#EE5C5C"), Color("#46C6C2"), Color("#F0D24C"), Color("#8E8E99"), Color("#E872B4")]
	for c in cols:
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(12, 12)
		var s := StyleBoxFlat.new()
		s.bg_color = c
		s.set_corner_radius_all(3)
		dot.add_theme_stylebox_override("panel", s)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid.add_child(dot)
	var hp := _label("HP", 14, C_TEXT, v)
	hp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	phone_badge = _label("2", 11, Color.WHITE, phone)
	phone_badge.position = Vector2(44, -6)
	var tap := Button.new()
	tap.flat = true
	tap.set_anchors_preset(Control.PRESET_FULL_RECT)
	tap.pressed.connect(func(): if on_phone.is_valid(): on_phone.call())
	phone.add_child(tap)

func _build_place_pill() -> void:
	place_pill = PanelContainer.new()
	place_pill.set_anchors_preset(Control.PRESET_CENTER_TOP)
	place_pill.offset_left = -80
	place_pill.offset_right = 80
	place_pill.offset_top = 80
	place_pill.add_theme_stylebox_override("panel", _style(C_DARK, C_BORDER, 3, 22, 8))
	place_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(place_pill)
	place_pill_label = _label("", 20, C_TEXT, place_pill)
	place_pill_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	place_pill.visible = false

func _build_action() -> void:
	action_button = Button.new()
	action_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	action_button.offset_left = -260
	action_button.offset_right = -18
	action_button.offset_top = -84
	action_button.offset_bottom = -20
	action_button.text = "Interaksi"
	action_button.add_theme_font_size_override("font_size", 22)
	action_button.add_theme_color_override("font_color", C_DARK)
	action_button.add_theme_color_override("font_hover_color", C_DARK)
	action_button.add_theme_color_override("font_pressed_color", C_DARK)
	action_button.add_theme_stylebox_override("normal", _style(Color("#F8D56B"), Color("#FFF1BF"), 3, 22, 8))
	action_button.add_theme_stylebox_override("hover", _style(Color("#F8D56B"), Color("#FFF1BF"), 3, 22, 8))
	action_button.add_theme_stylebox_override("pressed", _style(Color("#E0B93F"), Color("#FFF1BF"), 3, 22, 8))
	action_button.pressed.connect(func(): if on_action.is_valid(): on_action.call())
	add_child(action_button)

# Dipanggil dari main.gd setiap refresh (murah: hanya set teks/nilai).
func refresh(d: Dictionary) -> void:
	clock_label.text = "%02d.%02d" % [int(d.get("hour", 0)), int(d.get("minute", 0))]
	date_label.text = "SENIN, HARI %d" % int(d.get("day", 1))
	place_label.text = "DESA SUKAMAJU"
	var energy := int(d.get("energy", 100))
	energy_label.text = "ENERGI %d%%" % energy
	energy_bar.value = energy
	var rep := int(d.get("reputation", 0))
	var lit := clampi(1 + rep / 20, 0, 5)
	stars_label.text = "★".repeat(lit) + "☆".repeat(5 - lit)
	stars_label.add_theme_color_override("font_color", C_YELLOW if lit > 0 else Color("#8A7A4A"))
	rank_label.text = "🏆 #%d" % int(d.get("rank", 1))
	mission_count.text = str(d.get("mission_count", "0/0"))
	mission_title_label.text = str(d.get("mission_title", ""))
	mission_desc_label.text = str(d.get("mission_desc", ""))
	mission_due_label.text = str(d.get("mission_due", ""))
	var nearby := str(d.get("nearby", "Jalan Desa"))
	var on_street := nearby == "Jalan Desa"
	place_pill.visible = not on_street
	place_pill_label.text = nearby.to_upper()
	action_button.text = "Interaksi" if on_street else "Masuk " + nearby.to_lower()
