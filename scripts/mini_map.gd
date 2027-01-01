extends Control
class_name KLMiniMap

# Dua wujud: peta bulat kecil di layar permainan (berputar mengikuti kamera) dan peta besar di menu.
const SPAN := 92.0 # meter yang terlihat di peta kecil

var game: Node
var compact := false
var _press := Vector2.ZERO
var _material: ShaderMaterial
var _land: ColorRect
var _marks: Control
var _center := Vector2.ZERO
var _span := Vector2.ONE
var _forward := Vector2(0, -1)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE if compact else Control.MOUSE_FILTER_PASS
	if not compact:
		custom_minimum_size = Vector2(0, 300)
	_material = ShaderMaterial.new()
	_material.shader = load("res://shaders/map.gdshader")
	_material.set_shader_parameter("map_a", KLMap.ground("a"))
	_material.set_shader_parameter("map_b", KLMap.ground("b"))
	_material.set_shader_parameter("round_mask", 1.0 if compact else 0.0)
	_land = ColorRect.new()
	_land.material = _material
	_land.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_land.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_land)
	_marks = Control.new()
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.clip_contents = not compact
	_marks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_marks.draw.connect(_draw_marks)
	add_child(_marks)

func _process(_delta: float) -> void:
	if game == null or not is_visible_in_tree():
		return
	if compact:
		_center = game.player_pos
		_span = Vector2.ONE * SPAN
		_forward = Vector2(sin(game.view.yaw), cos(game.view.yaw))
	else:
		# Seluruh dunia muat di dalam kotak, apa pun bentuk layarnya.
		var world := KLMap.LIMIT * 2.0 + Vector2(6, 6)
		var scale := maxf(world.x / maxf(1.0, size.x), world.y / maxf(1.0, size.y))
		_span = size * scale
	_material.set_shader_parameter("center", _center)
	_material.set_shader_parameter("span", _span)
	_material.set_shader_parameter("forward", _forward)
	_marks.queue_redraw()

func _point(p: Vector2) -> Vector2:
	var d := p - _center
	return Vector2(d.dot(Vector2(-_forward.y, _forward.x)), -d.dot(_forward)) / _span * size + size * 0.5

func _world(at: Vector2) -> Vector2:
	var q := (at - size * 0.5) / size * _span
	return _center + Vector2(-_forward.y, _forward.x) * q.x - _forward * q.y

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
	var distance := 26.0
	for place in KLMap.location_names():
		var d := at.distance_to(_point(KLMap.entrance(place)))
		if d < distance:
			distance = d
			best = place
	if best.is_empty():
		var world := _world(at)
		if KLMap.is_walkable(world):
			game.report(game.set_waypoint(world, "titik di peta"))
		return
	game.report(game.set_waypoint(KLMap.entrance(best), best))

# Titik di luar lingkaran ditarik ke tepinya.
func _clamped(p: Vector2, margin := 9.0) -> Vector2:
	if not compact:
		return p
	var d := p - size * 0.5
	return size * 0.5 + d.limit_length(size.x * 0.5 - margin)

func _draw_marks() -> void:
	var font := KLUi.font()
	for place in KLMap.location_names():
		var at := _point(KLMap.entrance(place))
		if compact:
			if at.distance_to(size * 0.5) < size.x * 0.5 - 8.0:
				_marks.draw_circle(at, 3.6, Color("#1a1f27"))
				_marks.draw_circle(at, 2.6, KLUi.GOLD)
			continue
		var icon: String = "🌾" if place == "Sawah" else KLMap.PLACES[place].icon
		_marks.draw_circle(at, 12, Color(0.06, 0.08, 0.11, 0.85))
		_marks.draw_string(font, at + Vector2(-9, 6), icon, HORIZONTAL_ALIGNMENT_LEFT, -1, 15)
	if not compact:
		for entry in [[KLKota.village_title(KLMap.city_id), -105.0], [KLKota.city_title(KLMap.city_id), 23.0]]:
			var wide := KLUi.title_font().get_string_size(entry[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			var corner := _point(Vector2(KLMap.CITY_X + float(entry[1]) * KLMap.CITY_SIDE, -58))
			if KLMap.CITY_SIDE < 0.0:
				corner.x -= wide
			corner.x = clampf(corner.x, 4.0, size.x - wide - 4.0)
			_marks.draw_string_outline(KLUi.title_font(), corner, entry[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 6, Color(0, 0, 0, 0.6))
			_marks.draw_string(KLUi.title_font(), corner, entry[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, KLUi.GOLD)
	var guide: Vector2 = game.outdoor_target()
	if guide.is_finite():
		var at := _clamped(_point(guide))
		for step in [[8.5, Color("#14181f")], [6.5, KLUi.GOLD]]:
			var r: float = step[0]
			_marks.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r * 0.8, 0), at + Vector2(0, r), at + Vector2(-r * 0.8, 0)]), step[1])
	var me := _point(game.player_pos)
	var way: float = game.view.avatar.rotation.y
	var tip := _point(game.player_pos + Vector2(sin(way), cos(way))) - me
	tip = tip.normalized()
	for step in [[11.0, Color("#14181f")], [8.5, Color.WHITE]]:
		var r: float = step[0]
		_marks.draw_colored_polygon(PackedVector2Array([me + tip * r, me + tip.orthogonal() * r * 0.75 - tip * r * 0.8, me - tip * r * 0.35, me - tip.orthogonal() * r * 0.75 - tip * r * 0.8]), step[1])
