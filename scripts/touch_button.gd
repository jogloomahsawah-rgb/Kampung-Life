extends Button
class_name KLTouchButton

# Tombol layar permainan. Godot hanya membuat klik tiruan dari jari pertama, jadi tombol
# biasa diam saja selama jempol kiri menahan joystick. Tombol ini membaca sentuhan langsung.
var _finger := -1

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		accept_event()
		if event.pressed:
			_hold(event.index)
		elif event.index == _finger:
			_hold(-1)
			if not event.canceled and not disabled and is_visible_in_tree() and Rect2(Vector2.ZERO, size).has_point(event.position):
				_tap()
	elif event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		accept_event() # klik tiruan dari jari yang sama: jangan dihitung dua kali

func _tap() -> void:
	if toggle_mode:
		button_pressed = not button_pressed
	pressed.emit()

func _hold(finger: int) -> void:
	_finger = finger
	self_modulate = Color(0.8, 0.8, 0.8) if finger != -1 else Color.WHITE

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and _finger != -1 and not is_visible_in_tree():
		_hold(-1)
