extends CanvasLayer
class_name KLMobileControls

var move_vector := Vector2.ZERO
var touch_id := -1
var origin := Vector2.ZERO

var stick_base: ColorRect
var stick_knob: ColorRect
var interact_callback: Callable
var work_callback: Callable
var rest_callback: Callable

func _ready() -> void:
	layer = 10
	_build_controls()
	get_viewport().size_changed.connect(_layout)
	_layout()

func _panel(parent: Control, color: Color, size: Vector2) -> ColorRect:
	var p := ColorRect.new()
	p.color = color
	p.size = size
	parent.add_child(p)
	return p

func _build_controls() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	stick_base = _panel(root, Color(0.08,0.12,0.10,0.48), Vector2(150,150))
	stick_knob = _panel(root, Color(0.88,0.78,0.48,0.85), Vector2(62,62))

	var interact := _button(root, "AKSI", Vector2(86,86))
	interact.pressed.connect(func():
		if interact_callback.is_valid(): interact_callback.call()
	)

	var work := _button(root, "KERJA", Vector2(76,76))
	work.pressed.connect(func():
		if work_callback.is_valid(): work_callback.call()
	)

	var rest := _button(root, "ISTIRAHAT", Vector2(76,76))
	rest.pressed.connect(func():
		if rest_callback.is_valid(): rest_callback.call()
	)

func _button(parent: Control, label: String, dimensions: Vector2) -> Button:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = dimensions
	b.size = dimensions
	b.add_theme_font_size_override("font_size", 17)
	parent.add_child(b)
	return b

func _layout() -> void:
	var viewport := get_viewport().get_visible_rect().size
	stick_base.position = Vector2(34, viewport.y - 184)
	stick_knob.position = stick_base.position + Vector2(44,44)

	var buttons := get_child(0).get_children()
	var right := viewport.x - 112
	buttons[2].position = Vector2(right, viewport.y - 126)
	buttons[3].position = Vector2(right - 94, viewport.y - 92)
	buttons[4].position = Vector2(right - 84, viewport.y - 190)

func _input(event: InputEvent) -> void:
	var viewport := get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		if event.pressed and event.position.x < viewport.x * 0.42 and event.position.y > viewport.y * 0.48:
			touch_id = event.index
			origin = stick_base.position + Vector2(75,75)
			_update_stick(event.position)
		elif not event.pressed and event.index == touch_id:
			touch_id = -1
			move_vector = Vector2.ZERO
			stick_knob.position = stick_base.position + Vector2(44,44)
	elif event is InputEventScreenDrag and event.index == touch_id:
		_update_stick(event.position)

func _update_stick(position: Vector2) -> void:
	var delta := position - origin
	move_vector = delta.limit_length(58.0) / 58.0
	stick_knob.position = origin + move_vector * 58.0 - Vector2(31,31)
