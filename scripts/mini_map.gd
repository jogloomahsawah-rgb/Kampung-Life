extends Control
class_name KLMiniMap

var game: Node
var _press := Vector2.ZERO

func _ready() -> void:
	custom_minimum_size = Vector2(0, 176)
	mouse_filter = Control.MOUSE_FILTER_PASS

func _point(p: Vector2) -> Vector2:
	return (p / (KLMap.LIMIT * 2.0) + Vector2(0.5, 0.5)) * size

# Ketuk peta untuk memasang tujuan. Dibedakan dari gerakan menggeser daftar.
func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
		return
	if event.pressed:
		_press = event.global_position
	elif event.global_position.distance_to(_press) < 12.0:
		pick(event.position)

func pick(at: Vector2) -> void:
	var best := ""
	var distance := 34.0
	for place in KLMap.location_names():
		var d := at.distance_to(_point(KLMap.entrance(place)))
		if d < distance:
			distance = d
			best = place
	if best.is_empty():
		var world := (at / size - Vector2(0.5, 0.5)) * KLMap.LIMIT * 2.0
		if KLMap.is_walkable(world):
			game.report(game.set_waypoint(world, "titik di peta"))
		return
	game.report(game.set_waypoint(KLMap.entrance(best), best))

func _draw() -> void:
	draw_style_box(KLUi.style(Color("#a7c97a"), 12, 0), Rect2(Vector2.ZERO, size))
	for i in KLMap.RIVER.size() - 1:
		var a := _point(KLMap.to_world(KLMap.RIVER[i]))
		var b := _point(KLMap.to_world(KLMap.RIVER[i + 1]))
		if a.x > size.x or b.x < 0:
			# Potong ruas yang keluar dari kotak peta.
			var edge := size.x if a.x > size.x else 0.0
			var cut := a.lerp(b, (edge - a.x) / (b.x - a.x))
			if a.x > size.x: a = cut
			else: b = cut
		draw_line(a, b, Color("#4d9db4"), 6.0, true)
	var road := Color("#e9d7a8")
	for x in KLMap.ROADS_X:
		draw_line(_point(KLMap.to_world(Vector2(x, -58))), _point(KLMap.to_world(Vector2(x, 47.5))), road, 4.0)
	for r in KLMap.ROADS_Z:
		draw_line(_point(KLMap.to_world(Vector2(r[1], r[0]))), _point(KLMap.to_world(Vector2(r[2], r[0]))), road, 4.0)
	for place in KLMap.location_names():
		var icon: String = "🌾" if place == "Sawah" else KLMap.PLACES[place].icon
		var at: Vector2 = KLMap.plot_center(2) if place == "Sawah" else KLMap.to_world(KLMap.PLACES[place].at)
		draw_string(KLUi.font(), _point(at) + Vector2(-13, 8), icon, HORIZONTAL_ALIGNMENT_LEFT, -1, 21)
	var guide: Vector2 = game.outdoor_target()
	if guide.is_finite():
		draw_arc(_point(guide), 13, 0, TAU, 24, KLUi.RED, 3.0, true)
	var me := _point(game.player_pos)
	draw_circle(me, 8, Color.WHITE)
	draw_circle(me, 5.5, Color("#d8433b"))
