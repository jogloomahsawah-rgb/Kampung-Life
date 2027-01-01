extends Control
class_name KLHudUI

# Tampilan permainan: judul & misi di kiri atas, uang & jam di kanan atas, peta bulat, tombol aksi.
signal open_page(page: String)
signal action_pressed

const NEEDS := [["⚡", "energy", "#ffc81f"], ["🍚", "hunger", "#ff9a4d"], ["💧", "thirst", "#55b7ee"], ["❤", "health", "#ff6a57"], ["🙂", "mood", "#c39bf0"]]

var action_button: Button
var run_button: Button
var toast_box: VBoxContainer
var map: KLMiniMap
# Mode sentuh: peta pindah ke kiri atas karena kiri bawah dipakai joystick.
var touch := false
var _panel_open := false
var _clock: Label
var _cash: Label
var _level: Label
var _bars := {}
var _tag: Label
var _quest_title: Label
var _quest_text: Label
var _quest_card: PanelContainer
var _quest: VBoxContainer
var _right: VBoxContainer
var _place: VBoxContainer
var _district: Label
var _street: Label
var _hints: HBoxContainer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = KLUi.theme()
	touch = DisplayServer.is_touchscreen_available()
	_build_map()
	_build_quest()
	_build_status()
	_build_action()
	_build_hints()
	toast_box = VBoxContainer.new()
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast_box)
	# Tombol ini tidak berada di daftar yang digeser, jadi sentuhannya jangan diteruskan ke kamera.
	for b: Button in find_children("*", "Button", true, false):
		b.mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(func(): layout(_panel_open))
	layout()

func _shadow(l: Label) -> Label:
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.06, 0.75))
	l.add_theme_constant_override("outline_size", 5)
	return l

func _build_map() -> void:
	map = KLMiniMap.new()
	map.compact = true
	add_child(map)
	_place = VBoxContainer.new()
	_place.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place.add_theme_constant_override("separation", -3)
	add_child(_place)
	_district = _shadow(KLUi.heading("", 12, KLUi.GOLD))
	_place.add_child(_district)
	_street = _shadow(KLUi.heading("", 17, Color.WHITE))
	_place.add_child(_street)

func _build_quest() -> void:
	_quest = VBoxContainer.new()
	_quest.add_theme_constant_override("separation", 3)
	_quest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_quest)
	var tag := PanelContainer.new()
	var skew := KLUi.style(KLUi.GOLD, 0, 1)
	skew.skew = Vector2(0.22, 0)
	skew.content_margin_left = 10
	skew.content_margin_right = 10
	tag.add_theme_stylebox_override("panel", skew)
	tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quest.add_child(tag)
	_tag = KLUi.heading("", 12, KLUi.PAPER)
	tag.add_child(_tag)
	_quest_title = _shadow(KLUi.heading("", 23, Color.WHITE))
	_quest_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quest.add_child(_quest_title)
	_quest_card = PanelContainer.new()
	_quest_card.add_theme_stylebox_override("panel", KLUi.edge(KLUi.GOLD, KLUi.SHADE, 8))
	_quest_card.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed:
			open_page.emit("quests"))
	_quest.add_child(_quest_card)
	_quest_text = KLUi.label("", 14, Color("#e6ebf1"), true)
	_quest_card.add_child(_quest_text)

func _build_status() -> void:
	_right = VBoxContainer.new()
	_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right.add_theme_constant_override("separation", 1)
	_right.alignment = BoxContainer.ALIGNMENT_BEGIN
	_right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_right.offset_right = -14
	_right.offset_left = -14
	_right.offset_top = 8
	add_child(_right)
	_cash = _shadow(KLUi.heading("", 25, Color.WHITE))
	_clock = _shadow(KLUi.label("", 14, Color("#dfe5ec")))
	_level = _shadow(KLUi.label("", 13, KLUi.GOLD))
	for l in [_cash, _clock, _level]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_right.add_child(l)
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", KLUi.style(KLUi.SHADE, 5, 6))
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.size_flags_horizontal = Control.SIZE_SHRINK_END
	_right.add_child(pill)
	var needs := HBoxContainer.new()
	needs.add_theme_constant_override("separation", 7)
	pill.add_child(needs)
	for need in NEEDS:
		var one := VBoxContainer.new()
		one.add_theme_constant_override("separation", 2)
		needs.add_child(one)
		var icon := KLUi.label(need[0], 13, Color.WHITE)
		icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		one.add_child(icon)
		var bar := KLUi.bar(Color(need[2]), Vector2(29, 5))
		_bars[need[1]] = bar
		one.add_child(bar)
	var row := HBoxContainer.new()
	row.name = "Buttons"
	row.add_theme_constant_override("separation", 7)
	row.size_flags_horizontal = Control.SIZE_SHRINK_END
	var gap := Control.new()
	gap.custom_minimum_size.y = 4
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right.add_child(gap)
	_right.add_child(row)
	for entry in [["🎒", "bag"], ["🗺", "travel"], ["📱", "phone"]]:
		var b := KLUi.button(entry[0], func(): open_page.emit(entry[1]), KLUi.SHADE, KLUi.INK, Vector2(54, 48))
		b.add_theme_font_size_override("font_size", 22)
		b.name = entry[1]
		row.add_child(b)

func _build_action() -> void:
	action_button = KLUi.button("", func(): action_pressed.emit(), KLUi.GOLD, KLUi.PAPER, Vector2(150, 60))
	action_button.add_theme_font_override("font", KLUi.title_font())
	action_button.add_theme_font_size_override("font_size", 19)
	action_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	action_button.visible = false
	add_child(action_button)
	run_button = KLUi.button("🏃", func(): pass, KLUi.SHADE, KLUi.INK, Vector2(64, 60))
	run_button.toggle_mode = true
	run_button.add_theme_font_size_override("font_size", 26)
	for state in ["pressed", "hover_pressed"]:
		run_button.add_theme_stylebox_override(state, KLUi.style(KLUi.GOLD, 7, 8))
	run_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	run_button.offset_left = -82
	run_button.offset_right = -18
	run_button.offset_top = -150
	run_button.offset_bottom = -90
	add_child(run_button)

# Petunjuk tombol untuk pemain dengan papan ketik.
func _build_hints() -> void:
	_hints = HBoxContainer.new()
	_hints.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hints.add_theme_constant_override("separation", 5)
	_hints.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_hints.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_hints.offset_left = -16
	_hints.offset_right = -16
	_hints.offset_top = -36
	add_child(_hints)
	for entry in [["E", "Aksi"], ["SHIFT", "Lari"], ["M", "Peta"], ["TAB", "Menu"]]:
		var chip := PanelContainer.new()
		var box := KLUi.style(KLUi.SHADE, 4, 3)
		box.content_margin_left = 8
		box.content_margin_right = 8
		chip.add_theme_stylebox_override("panel", box)
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var row := HBoxContainer.new()
		chip.add_child(row)
		var key := KLUi.label(entry[0], 11, KLUi.GOLD)
		key.add_theme_font_override("font", KLUi.bold())
		row.add_child(key)
		row.add_child(KLUi.label(entry[1], 11, Color("#dfe5ec")))
		_hints.add_child(chip)

func set_touch(on: bool) -> void:
	if touch != on:
		touch = on
		layout(_panel_open)

func layout(panel_open := false) -> void:
	_panel_open = panel_open
	var portrait := size.x < size.y
	var side := 112.0 if touch else 148.0
	map.size = Vector2(side, side)
	_hints.visible = not touch
	run_button.visible = touch
	_place.reset_size()
	if touch:
		map.position = Vector2(12, 10)
		_place.position = Vector2(14, 14 + side)
		_quest.position = Vector2(side + 24, 10)
		_quest.size.x = minf(270, size.x - side - 24 - 196)
		if portrait: # layar tegak: misi turun ke bawah peta agar tidak berhimpit
			_quest.position = Vector2(14, side + 62)
			_quest.size.x = 290
	else:
		map.position = Vector2(16, size.y - side - 16)
		_place.position = Vector2(side + 28, size.y - 62)
		_quest.position = Vector2(16, 12)
		_quest.size.x = 300
	var width := minf(400, size.x - 24)
	toast_box.size = Vector2(width, 0)
	toast_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	if panel_open:
		# Panel terbuka: pesan pindah ke bawah supaya judul & tombol tidak tertutup.
		toast_box.position = Vector2((size.x - width) * 0.5, size.y - 150)
		toast_box.size.y = 140
		toast_box.alignment = BoxContainer.ALIGNMENT_END
	else:
		# Sedikit di atas tengah bawah, jauh dari joystick dan tombol aksi.
		toast_box.position = Vector2((size.x - width) * 0.5, size.y * (0.62 if portrait else 0.66))
		toast_box.size.y = 100
		toast_box.alignment = BoxContainer.ALIGNMENT_END
	_fit_action()

func set_action(text: String) -> void:
	text = KLKota.localize(text)
	action_button.visible = not text.is_empty()
	if action_button.text != text:
		action_button.text = text
		_fit_action()

func _fit_action() -> void:
	# Tumbuh ke kiri dari tepi kanan, sepanjang apa pun teksnya.
	var wanted := action_button.get_combined_minimum_size()
	var bottom := -20 if touch else -46
	action_button.offset_left = -16 - wanted.x
	action_button.offset_right = -16
	action_button.offset_top = bottom - wanted.y
	action_button.offset_bottom = bottom

func set_place(district: String, street: String) -> void:
	street = KLKota.localize(street)
	if _district.text != district or _street.text != street:
		_district.text = district
		_street.text = street
		_place.reset_size()

func refresh(state: KLGameState, raining: bool, tag: String, quest_title: String, quest_text: String) -> void:
	var weather := "🌧" if raining else ("🌙" if state.hour >= 18 or state.hour < 5 else "☀")
	_cash.text = KLGameState.money(state.cash)
	_clock.text = "%s %s, hari %d • %02d.%02d WIB" % [weather, state.day_name(), state.day, state.hour, state.minute]
	_level.text = "Level %d • Reputasi %d" % [state.level, state.reputation]
	for key in _bars:
		var value: int = state.get(key)
		_bars[key].value = value
		# Kedip merah saat kebutuhan kritis.
		_bars[key].modulate = Color(1, 0.35, 0.3) if value <= 20 and Time.get_ticks_msec() % 800 < 400 else Color.WHITE
	_quest.visible = not quest_title.is_empty()
	_tag.text = tag
	_quest_title.text = KLKota.localize(quest_title)
	_quest_text.text = KLKota.localize(quest_text)

func toast(message: String) -> void:
	var failed := message.begins_with("!")
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.add_theme_stylebox_override("panel", KLUi.edge(KLUi.RED if failed else KLUi.GOLD, Color(KLUi.SHADE, 0.88), 9))
	var plain := KLKota.localize(message.trim_prefix("!"))
	var text := KLUi.label(plain, 15, Color.WHITE)
	var wide := KLUi.font().get_string_size(plain, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	if wide > toast_box.size.x - 40:
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.custom_minimum_size.x = toast_box.size.x - 40
	card.add_child(text)
	toast_box.add_child(card)
	while toast_box.get_child_count() > 3:
		var oldest := toast_box.get_child(0)
		toast_box.remove_child(oldest)
		oldest.queue_free()
	var tween := card.create_tween()
	tween.tween_interval(2.2 + message.length() * 0.03)
	tween.tween_property(card, "modulate:a", 0.0, 0.4)
	tween.tween_callback(card.queue_free)
