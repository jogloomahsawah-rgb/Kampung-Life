extends Control
class_name KLTimingGame

# Minigame ketepatan: hentikan penanda di zona hijau.
signal finished(score: float)

const BAR := Vector2(440, 46)

var rounds := 4
var _round := 0
var _score := 0.0
var _position := 0.0
var _speed := 0.8
var _zone := 0.5
var _zone_half := 0.13
var _pause := 0.0
var _title: Label
var _feedback: Label
var _bar: Control
var _button: Button

func start(title: String, total_rounds: int) -> void:
	rounds = total_rounds
	theme = KLUi.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.45)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", KLUi.edge(KLUi.GOLD, KLUi.PAPER, 20))
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	_title = KLUi.heading(title, 24)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title)
	_feedback = KLUi.label("Tekan saat penanda di zona hijau", 17, KLUi.MUTED)
	_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_feedback)
	_bar = Control.new()
	_bar.custom_minimum_size = BAR
	_bar.draw.connect(_draw_bar)
	box.add_child(_bar)
	_button = KLUi.button("SEKARANG!", hit, KLUi.GOLD, KLUi.PAPER, Vector2(0, 68))
	# Reaksi saat ditekan, bukan saat dilepas.
	_button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	_button.add_theme_font_size_override("font_size", 24)
	box.add_child(_button)
	_next_round()

func _next_round() -> void:
	_zone = randf_range(0.2, 0.8)
	_zone_half = maxf(0.075, 0.13 - _round * 0.015)
	_speed = 0.75 + _round * 0.16
	_position = 0.0

func _process(delta: float) -> void:
	if _pause > 0.0:
		_pause -= delta
		if _pause <= 0.0:
			_round += 1
			if _round >= rounds:
				finished.emit(_score / rounds)
				queue_free()
				return
			_next_round()
	else:
		_position += delta * _speed
	_bar.queue_redraw()

func marker() -> float:
	return pingpong(_position, 1.0)

func hit() -> void:
	if _pause > 0.0:
		return
	var miss := absf(marker() - _zone)
	if miss <= _zone_half * 0.4:
		_score += 1.0
		_say("Sempurna!", KLUi.GREEN, "coin")
	elif miss <= _zone_half:
		_score += 0.75
		_say("Bagus!", KLUi.GREEN, "hit")
	else:
		_say("Meleset", KLUi.RED, "error")
	_pause = 0.6

func _say(text: String, color: Color, sound: String) -> void:
	_feedback.text = "%s   (%d/%d)" % [text, _round + 1, rounds]
	_feedback.add_theme_color_override("font_color", color)
	KLSfx.play(sound)

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_E]:
		get_viewport().set_input_as_handled()
		hit()

func _draw_bar() -> void:
	var w := _bar.size.x
	_bar.draw_style_box(KLUi.style(Color("#2a3340"), 6, 0), Rect2(Vector2.ZERO, _bar.size))
	_bar.draw_rect(Rect2((_zone - _zone_half) * w, 5, _zone_half * 2 * w, BAR.y - 10), Color("#2f7d50"))
	_bar.draw_rect(Rect2((_zone - _zone_half * 0.4) * w, 5, _zone_half * 0.8 * w, BAR.y - 10), KLUi.GREEN)
	_bar.draw_rect(Rect2(marker() * (w - 10), -5, 10, BAR.y + 10), KLUi.INK)
