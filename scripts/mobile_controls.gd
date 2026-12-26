extends Control
class_name KLMobileControls

# Joystick mengambang: muncul di titik jari menyentuh separuh kiri layar.
const RADIUS := 62.0
const KNOB := 27.0

var move_vector := Vector2.ZERO
var _touch := -1
var _center := Vector2.ZERO
var _used_touch := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_used_touch = DisplayServer.is_touchscreen_available()
	resized.connect(queue_redraw)

func _home() -> Vector2:
	return Vector2(98, size.y - 98)

func _draw() -> void:
	if not _used_touch:
		return
	var center := _center if _touch != -1 else _home()
	var alpha := 0.55 if _touch != -1 else 0.35
	draw_circle(center, RADIUS, Color(0.1, 0.08, 0.05, alpha * 0.7))
	draw_arc(center, RADIUS, 0, TAU, 40, Color(1, 0.95, 0.8, alpha), 3.0, true)
	draw_circle(center + move_vector * (RADIUS - 12), KNOB, Color(1, 0.93, 0.76, alpha + 0.3))

# _unhandled_input: tombol UI selalu didahulukan daripada joystick.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_used_touch = true
		if event.pressed and _touch == -1 and event.position.x < size.x * 0.6:
			_touch = event.index
			_center = event.position
			_center.x = maxf(_center.x, RADIUS + 8)
			_center.y = minf(_center.y, size.y - RADIUS - 8)
			_update(event.position)
	elif event is InputEventScreenDrag and event.index == _touch:
		_update(event.position)

# Pelepasan jari ditangkap di _input supaya joystick tak pernah "nyangkut".
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not event.pressed and event.index == _touch:
		release()

func release() -> void:
	_touch = -1
	move_vector = Vector2.ZERO
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		release()

func _update(at: Vector2) -> void:
	move_vector = ((at - _center) / (RADIUS - 12)).limit_length(1.0)
	queue_redraw()
