extends CanvasLayer
class_name KLMobileControls

var move_vector := Vector2.ZERO
var touch_id := -1
var origin := Vector2.ZERO
var stick_base: Panel
var stick_knob: Panel
var interact_callback: Callable
var work_callback: Callable
var rest_callback: Callable

func _ready() -> void:
	layer = 10
	_build_controls()
	get_viewport().size_changed.connect(_layout)
	_layout()

func _round_panel(parent: Control, size: Vector2, fill: Color, border: Color, border_width: int) -> Panel:
	var panel := Panel.new()
	panel.custom_minimum_size = size
	panel.size = size
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(100)
	panel.add_theme_stylebox_override("panel",style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(panel)
	return panel

func _build_controls() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	stick_base = _round_panel(root,Vector2(142,142),Color(0.07,0.10,0.09,0.42),Color(0.88,0.78,0.48,0.65),2)
	stick_knob = _round_panel(root,Vector2(58,58),Color(0.90,0.78,0.51,0.72),Color(1.0,0.91,0.68,0.85),1)

func _layout() -> void:
	var viewport := get_viewport().get_visible_rect().size
	stick_base.position = Vector2(30,viewport.y-174)
	origin = stick_base.position + Vector2(71,71)
	stick_knob.position = origin - Vector2(29,29)

func _input(event: InputEvent) -> void:
	var viewport := get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		if event.pressed and event.position.x < viewport.x*0.40 and event.position.y > viewport.y*0.48:
			touch_id = event.index
			_update_stick(event.position)
		elif not event.pressed and event.index == touch_id:
			touch_id = -1
			move_vector = Vector2.ZERO
			stick_knob.position = origin-Vector2(29,29)
	elif event is InputEventScreenDrag and event.index == touch_id:
		_update_stick(event.position)

func _update_stick(position: Vector2) -> void:
	var delta := position-origin
	move_vector = delta.limit_length(55.0)/55.0
	stick_knob.position = origin+move_vector*55.0-Vector2(29,29)
