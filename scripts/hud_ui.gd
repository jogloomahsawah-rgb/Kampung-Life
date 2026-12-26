extends Control
class_name KLHudUI

signal open_page(page: String)
signal action_pressed

const NEEDS := [["⚡", "energy", "#f4c542"], ["🍚", "hunger", "#e98b3f"], ["💧", "thirst", "#4aa8dc"], ["❤", "health", "#e2574c"], ["🙂", "mood", "#b98ae0"]]

var action_button: Button
var run_button: Button
var toast_box: VBoxContainer
var _clock: Label
var _date: Label
var _cash: Label
var _level: Label
var _bars := {}
var _quest_title: Label
var _quest_text: Label
var _quest_card: PanelContainer
var _card: PanelContainer
var _left: VBoxContainer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = KLUi.theme()
	_build_status()
	_build_buttons()
	_build_action()
	toast_box = VBoxContainer.new()
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	add_child(toast_box)
	resized.connect(layout)
	layout()

func _build_status() -> void:
	_left = VBoxContainer.new()
	_left.position = Vector2(12, 10)
	_left.add_theme_constant_override("separation", 6)
	_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_left)
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", KLUi.style(KLUi.SHADE, 16, 10))
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left.add_child(_card)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 2)
	_card.add_child(rows)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	rows.add_child(top)
	_clock = KLUi.label("07.00", 26, Color.WHITE)
	top.add_child(_clock)
	_date = KLUi.label("", 14, Color("#e8d8b4"))
	_date.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_date)
	_level = KLUi.label("", 14, KLUi.GOLD)
	top.add_child(_level)
	_cash = KLUi.label("", 22, Color("#ffe08a"))
	rows.add_child(_cash)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 0)
	rows.add_child(grid)
	for need in NEEDS:
		grid.add_child(KLUi.label(need[0], 15, Color.WHITE))
		var bar := KLUi.bar(Color(need[2]), Vector2(52, 9))
		_bars[need[1]] = bar
		grid.add_child(bar)

	_quest_card = PanelContainer.new()
	_quest_card.add_theme_stylebox_override("panel", KLUi.style(KLUi.SHADE, 14, 9))
	_quest_card.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed:
			open_page.emit("quests"))
	_left.add_child(_quest_card)
	var quest := VBoxContainer.new()
	quest.add_theme_constant_override("separation", -2)
	_quest_card.add_child(quest)
	_quest_title = KLUi.label("", 16, KLUi.GOLD)
	quest.add_child(_quest_title)
	_quest_text = KLUi.label("", 14, Color("#fff4dc"), true)
	quest.add_child(_quest_text)

func _build_buttons() -> void:
	var row := HBoxContainer.new()
	row.name = "Buttons"
	row.add_theme_constant_override("separation", 8)
	row.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	row.offset_right = -12
	row.offset_left = -12
	row.offset_top = 10
	add_child(row)
	for entry in [["🎒", "bag"], ["🗺", "travel"], ["📱", "phone"]]:
		var b := KLUi.button(entry[0], func(): open_page.emit(entry[1]), KLUi.PAPER, KLUi.INK, Vector2(56, 54))
		b.add_theme_font_size_override("font_size", 25)
		b.name = entry[1]
		row.add_child(b)

func _build_action() -> void:
	action_button = KLUi.button("", func(): action_pressed.emit(), KLUi.GOLD, KLUi.INK, Vector2(170, 66))
	action_button.add_theme_font_size_override("font_size", 21)
	action_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	action_button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	action_button.grow_vertical = Control.GROW_DIRECTION_BEGIN
	action_button.offset_left = -18
	action_button.offset_right = -18
	action_button.offset_top = -22
	action_button.offset_bottom = -22
	action_button.visible = false
	add_child(action_button)

	run_button = KLUi.button("🏃", func(): pass, KLUi.PAPER, KLUi.INK, Vector2(66, 60))
	run_button.toggle_mode = true
	run_button.add_theme_font_size_override("font_size", 27)
	run_button.add_theme_stylebox_override("pressed", KLUi.style(KLUi.GOLD, 12, 8, Color("#8a6410")))
	run_button.add_theme_stylebox_override("hover_pressed", KLUi.style(KLUi.GOLD, 12, 8, Color("#8a6410")))
	run_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	run_button.offset_left = -84
	run_button.offset_right = -18
	run_button.offset_top = -162
	run_button.offset_bottom = -102
	add_child(run_button)

func layout(panel_open := false) -> void:
	var portrait := size.x < size.y
	_left.custom_minimum_size.x = 286
	var width := minf(420, size.x - 24)
	toast_box.size = Vector2(width, 0)
	toast_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	if panel_open:
		# Panel terbuka: pesan pindah ke bawah supaya judul & tombol tidak tertutup.
		toast_box.position = Vector2((size.x - width) * 0.5, size.y - 150)
		toast_box.size.y = 140
		toast_box.alignment = BoxContainer.ALIGNMENT_END
	elif portrait:
		toast_box.position = Vector2((size.x - width) * 0.5, 262)
	else:
		# Di antara kartu status kiri dan tombol kanan.
		toast_box.position = Vector2(clampf((size.x - width) * 0.5, 306, maxf(306, size.x - width - 200)), 12)

func set_action(text: String) -> void:
	action_button.visible = not text.is_empty()
	if action_button.text != text:
		action_button.text = text
		# Tumbuh ke kiri dari tepi kanan, sepanjang apa pun teksnya.
		var wanted := action_button.get_combined_minimum_size()
		action_button.offset_left = -18 - wanted.x
		action_button.offset_right = -18
		action_button.offset_top = -22 - wanted.y
		action_button.offset_bottom = -22

func refresh(state: KLGameState, raining: bool, quest_title: String, quest_text: String) -> void:
	_clock.text = "%02d.%02d" % [state.hour, state.minute]
	var weather := "🌧" if raining else ("🌙" if state.hour >= 18 or state.hour < 5 else "☀")
	_date.text = "%s %s\nHari ke-%d" % [weather, state.day_name(), state.day]
	_level.text = "⭐ Lv %d\n👍 %d" % [state.level, state.reputation]
	_cash.text = KLGameState.money(state.cash)
	for key in _bars:
		var value: int = state.get(key)
		_bars[key].value = value
		# Kedip merah saat kebutuhan kritis.
		_bars[key].modulate = Color(1, 0.35, 0.3) if value <= 20 and Time.get_ticks_msec() % 800 < 400 else Color.WHITE
	_quest_card.visible = not quest_title.is_empty()
	_quest_title.text = quest_title
	_quest_text.text = quest_text

func toast(message: String) -> void:
	var failed := message.begins_with("!")
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", KLUi.style(Color("#8f3528") if failed else Color("#2f6b45"), 12, 9, Color(1, 1, 1, 0.35)))
	var text := KLUi.label(message.trim_prefix("!"), 16, Color.WHITE, true)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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
