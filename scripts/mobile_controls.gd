extends Control
class_name KLMobileControls

# Kiri layar: joystick mengambang. Kanan layar (atau tetikus): geser untuk melihat sekeliling.
signal looked(delta: Vector2)
signal touched

const RADIUS := 62.0
const KNOB := 25.0
const LOOK := 0.0062

var move_vector := Vector2.ZERO
var _touch := -1
var _look := -1
var _dragging := false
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
	var alpha := 0.6 if _touch != -1 else 0.35
	draw_circle(center, RADIUS, Color(0.05, 0.065, 0.09, alpha * 0.7))
	draw_arc(center, RADIUS, 0, TAU, 48, Color(1, 1, 1, alpha), 2.0, true)
	draw_circle(center + move_vector * (RADIUS - 12), KNOB, Color(1, 1, 1, alpha + 0.2))

# _unhandled_input: tombol UI selalu didahulukan daripada joystick.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if not _used_touch:
			_used_touch = true
			queue_redraw()
		touched.emit()
		if not event.pressed:
			return
		if _touch == -1 and event.position.x < size.x * 0.45:
			_touch = event.index
			_center = event.position
			_center.x = maxf(_center.x, RADIUS + 8)
			_center.y = minf(_center.y, size.y - RADIUS - 8)
			_update(event.position)
		elif _look == -1:
			_look = event.index
	elif event is InputEventScreenDrag:
		if event.index == _touch:
			_update(event.position)
		elif event.index == _look:
			looked.emit(event.relative * LOOK)
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		_dragging = event.pressed
	elif event is InputEventMouseMotion and _dragging and event.device != InputEvent.DEVICE_ID_EMULATION:
		looked.emit(event.relative * LOOK)

# Pelepasan jari ditangkap di _input supaya joystick tak pernah "nyangkut".
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not event.pressed:
		if event.index == _touch:
			release()
		if event.index == _look:
			_look = -1
	elif event is InputEventMouseButton and not event.pressed:
		_dragging = false

func release() -> void:
	_touch = -1
	_look = -1
	_dragging = false
	move_vector = Vector2.ZERO
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		release()

func _update(at: Vector2) -> void:
	move_vector = ((at - _center) / (RADIUS - 12)).limit_length(1.0)
	queue_redraw()
