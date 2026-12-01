extends Node2D
class_name KLVillageLife

const TW := 72.0
const TH := 36.0

var citizens: Array[Dictionary] = []
var elapsed := 0.0
var update_accumulator := 0.0

var homes := [
	Vector2(1,5), Vector2(5,2), Vector2(-5,1),
	Vector2(8,-3), Vector2(0,5), Vector2(-3,-2)
]

var destinations := [
	Vector2(5,2), Vector2(-5,1), Vector2(8,-3),
	Vector2(0,5), Vector2(-3,-2), Vector2(1,5),
	Vector2(-5,-1), Vector2(0,-8)
]

var clothes := [
	Color("#d96b54"), Color("#527da6"), Color("#e0b64e"),
	Color("#7a9b68"), Color("#986da8"), Color("#d18c54")
]

func _ready() -> void:
	for i in range(6):
		var start: Vector2 = homes[i % homes.size()]
		citizens.append({
			"pos": start + Vector2(randf_range(-1,1), randf_range(-1,1)),
			"target": destinations[randi() % destinations.size()],
			"speed": randf_range(0.45, 0.8),
			"color": clothes[i % clothes.size()],
			"phase": randf_range(0, 6.28),
			"activity": ["JALAN","BELANJA","BEKERJA","PULANG"][i % 4]
		})
	queue_redraw()

func _process(delta: float) -> void:
	# NPC simulation is deliberately throttled for low-end Android devices.
	elapsed += delta
	update_accumulator += delta
	if update_accumulator < 0.16:
		return
	var step := update_accumulator
	update_accumulator = 0.0
	for citizen in citizens:
		var pos: Vector2 = citizen.pos
		var target: Vector2 = citizen.target
		var direction := target - pos
		if direction.length() < 0.12:
			citizen.target = destinations[randi() % destinations.size()]
			citizen.activity = ["JALAN","BELANJA","BEKERJA","PULANG"][randi() % 4]
		else:
			citizen.pos = pos + direction.normalized() * float(citizen.speed) * step
	queue_redraw()

func _iso(p: Vector2) -> Vector2:
	return Vector2((p.x-p.y)*TW*0.5, (p.x+p.y)*TH*0.5)

func _draw() -> void:
	for citizen in citizens:
		var p := _iso(citizen.pos)
		var bob := sin(elapsed * 8.0 + float(citizen.phase)) * 2.0
		_draw_oval(p+Vector2(0,7), Vector2(9,4), Color("#52664b"))
		draw_line(p+Vector2(-3,4), p+Vector2(-4,15+bob), Color("#51463e"), 3.0)
		draw_line(p+Vector2(3,4), p+Vector2(4,15-bob), Color("#51463e"), 3.0)
		draw_rect(Rect2(p.x-6,p.y-13+bob,12,18), citizen.color)
		draw_circle(p+Vector2(0,-19+bob), 6.5, Color("#dca77f"))
		draw_arc(p+Vector2(0,-19+bob), 6.5, PI, TAU, 12, Color("#49372d"), 3.0)
		if citizen.activity != "JALAN":
			draw_string(ThemeDB.fallback_font, p+Vector2(-23,-34), citizen.activity, HORIZONTAL_ALIGNMENT_LEFT, 70, 8, Color("#fff4d6"))

func _draw_oval(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(13):
		var angle := TAU * float(i) / 12.0
		points.append(center + Vector2(cos(angle)*radius.x, sin(angle)*radius.y))
	draw_colored_polygon(points, color)
