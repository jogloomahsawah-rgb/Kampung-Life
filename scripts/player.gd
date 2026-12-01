extends CharacterBody2D
class_name KLPlayer

@export var speed: float = 210.0
var touch_move := Vector2.ZERO

func _physics_process(_delta: float) -> void:
    var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
    if touch_move.length() > 0.12:
        input_dir = touch_move
    # Convert a flat input direction into an isometric screen-space direction.
    var iso_dir := Vector2(input_dir.x - input_dir.y, (input_dir.x + input_dir.y) * 0.5)
    velocity = iso_dir.normalized() * speed if iso_dir.length() > 0.01 else Vector2.ZERO
    move_and_slide()
    queue_redraw()

func _draw() -> void:
    # Shadow and simple placeholder character; replace with sprite animations later.
    draw_set_transform(Vector2(0, 13), 0.0, Vector2(1.8, 0.55))
    draw_circle(Vector2.ZERO, 8.0, Color(0, 0, 0, 0.22))
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    draw_circle(Vector2.ZERO, 11, Color("#f1c49a"))
    draw_circle(Vector2(0, -13), 8, Color("#e9b58b"))
    draw_rect(Rect2(-8, -8, 16, 17), Color("#273b52"))
    draw_arc(Vector2.ZERO, 11, 0, TAU, 32, Color("#17212b"), 1.5)
