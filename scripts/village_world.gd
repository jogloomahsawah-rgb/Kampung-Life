extends Node2D
class_name KLVillageWorld

const TW := 72.0
const TH := 36.0

var buildings := [
	{"name":"WARUNG", "at":Vector2(5,2), "w":2.0, "h":2.0, "wall":Color("#d6a36d"), "roof":Color("#934b35")},
	{"name":"RUMAH", "at":Vector2(1,5), "w":2.0, "h":2.0, "wall":Color("#e6c99b"), "roof":Color("#a64e3c")},
	{"name":"PASAR DESA", "at":Vector2(-5,1), "w":3.0, "h":2.0, "wall":Color("#e8d8ae"), "roof":Color("#668b68")},
	{"name":"BENGKEL", "at":Vector2(8,-3), "w":2.0, "h":2.0, "wall":Color("#a9b3b5"), "roof":Color("#586c79")},
	{"name":"BALAI DESA", "at":Vector2(0,5), "w":3.0, "h":2.0, "wall":Color("#e8d8ae"), "roof":Color("#8c6849")},
	{"name":"PENGGILINGAN", "at":Vector2(0,-8), "w":3.0, "h":2.0, "wall":Color("#c6b18a"), "roof":Color("#7b6248")}
]

func _ready() -> void:
	queue_redraw()

func iso(p: Vector2) -> Vector2:
	return Vector2((p.x-p.y)*TW*0.5, (p.x+p.y)*TH*0.5)

func diamond(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
	return PackedVector2Array([
		center + Vector2(0,-ry),
		center + Vector2(rx,0),
		center + Vector2(0,ry),
		center + Vector2(-rx,0)
	])

func poly(points: PackedVector2Array, color: Color) -> void:
	draw_colored_polygon(points, color)

func _draw() -> void:
	draw_rect(Rect2(-5000,-5000,10000,10000), Color("#a9c58a"))

	# Rumput berlapis dan petak-petak tanah
	for x in range(-18,19):
		for y in range(-18,19):
			var p := iso(Vector2(x,y))
			var tint := Color("#91b879") if (x+y)%2 == 0 else Color("#9abd80")
			poly(diamond(p, TW*0.5, TH*0.5), tint)

	# Jalan desa utama
	var road := PackedVector2Array()
	for p in [Vector2(-15,-1),Vector2(-10,-1),Vector2(-5,-1),Vector2(0,-1),Vector2(5,-1),Vector2(10,-1),Vector2(15,-1)]:
		road.append(iso(p))
	draw_polyline(road, Color("#c8b18c"), 31.0, true)
	draw_polyline(road, Color("#dfcba7"), 25.0, true)

	# Jalan penghubung
	for pair in [
		[Vector2(1,-1),Vector2(1,5)],
		[Vector2(-5,-1),Vector2(-5,2)],
		[Vector2(8,-1),Vector2(8,-4)],
		[Vector2(0,-1),Vector2(0,-8)]
	]:
		draw_line(iso(pair[0]), iso(pair[1]), Color("#c8b18c"), 22.0, true)
		draw_line(iso(pair[0]), iso(pair[1]), Color("#dfcba7"), 16.0, true)

	# Sawah bertingkat di sisi timur
	for i in range(5):
		var p := iso(Vector2(-5-i,-7-i))
		poly(diamond(p, 125, 48), Color("#789e55"))
		poly(diamond(p+Vector2(0,-5), 113, 40), Color("#a8c66d"))
		for row in range(4):
			var start := p + Vector2(-75, -20+row*11)
			draw_line(start, start+Vector2(150,0), Color("#6f9d54"), 2.0)

	# Kolam kecil
	var pond := iso(Vector2(11,7))
	poly(diamond(pond, 115, 54), Color("#7e9f78"))
	poly(diamond(pond+Vector2(0,-5), 103, 46), Color("#5f9eae"))
	draw_line(pond+Vector2(-60,0), pond+Vector2(60,0), Color("#9ac8c8"), 3.0)

	# Pepohonan di tepi desa
	for p in [
		Vector2(-12,-10),Vector2(-10,-12),Vector2(-8,-13),
		Vector2(12,-10),Vector2(14,-7),Vector2(13,3),
		Vector2(-13,5),Vector2(-11,8),Vector2(10,11),
		Vector2(7,12),Vector2(-8,12),Vector2(-14,-3)
	]:
		_draw_tree(iso(p))

	# Bangunan
	for b in buildings:
		_draw_building(b)

	_draw_player_constructions()
	_draw_farm_crops()

	# Detail pagar sawah
	for i in range(8):
		var p := iso(Vector2(-10+i,-10))
		draw_line(p, p+Vector2(0,-15), Color("#806b4c"), 3.0)

func _draw_tree(p: Vector2) -> void:
	draw_ellipse(p+Vector2(0,5), Vector2(22,10), Color("#78966a"))
	draw_rect(Rect2(p.x-4,p.y-30,8,31), Color("#79563b"))
	poly(PackedVector2Array([
		p+Vector2(0,-77),p+Vector2(31,-38),
		p+Vector2(22,-8),p+Vector2(-22,-8),
		p+Vector2(-31,-38)
	]), Color("#477b4b"))
	poly(PackedVector2Array([
		p+Vector2(0,-67),p+Vector2(21,-39),
		p+Vector2(0,-20),p+Vector2(-21,-39)
	]), Color("#659b59"))

func _draw_building(b: Dictionary) -> void:
	var p: Vector2 = iso(b.at)
	var w: float = b.w * 34.0
	var h: float = b.h * 20.0

	# Bayangan bangunan
	poly(diamond(p+Vector2(12,12), w+12, h+8), Color("#78936c"))

	# Dinding depan dan samping
	var top := p+Vector2(0,-62)
	var left := top+Vector2(-w,0)
	var right := top+Vector2(w,0)
	var front := top+Vector2(0,h)
	var bottom_left := left+Vector2(0,62)
	var bottom_front := front+Vector2(0,62)
	var bottom_right := right+Vector2(0,62)

	poly(PackedVector2Array([left,top,front,bottom_front,bottom_left]), b.wall.darkened(0.12))
	poly(PackedVector2Array([top,right,bottom_right,bottom_front,front]), b.wall.darkened(0.25))

	# Atap
	poly(PackedVector2Array([
		top+Vector2(0,-38),left+Vector2(0,-8),
		top+Vector2(0,15),right+Vector2(0,-8)
	]), b.roof)
	poly(PackedVector2Array([
		top+Vector2(0,-38),right+Vector2(0,-8),
		front+Vector2(0,-23),top+Vector2(0,15)
	]), b.roof.lightened(0.12))

	# Pintu dan jendela
	draw_rect(Rect2(p.x-9,p.y+5,18,36), Color("#654631"))
	draw_rect(Rect2(p.x-34,p.y-9,15,14), Color("#9bc4c8"))
	draw_rect(Rect2(p.x+20,p.y-9,15,14), Color("#9bc4c8"))

	# Papan nama
	draw_rect(Rect2(p.x-39,p.y-77,78,17), Color("#f0dfbd"))
	draw_string(ThemeDB.fallback_font, Vector2(p.x-34,p.y-65), b.name, HORIZONTAL_ALIGNMENT_LEFT, 70, 9, Color("#514333"))


func draw_ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(17):
		var angle := TAU * float(i) / 16.0
		points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	draw_colored_polygon(points, color)

var game_state: KLGameState

func setup(s: KLGameState) -> void:
	game_state = s
	queue_redraw()

func _draw_player_constructions() -> void:
	if not is_instance_valid(game_state):
		return

	var constructions: Array = game_state.world_flags.get("constructions", [])
	for building in constructions:
		var grid := Vector2(
			float(building.get("x", 0)),
			float(building.get("y", 0))
		)
		var p := iso(grid)
		var col := Color.html(str(building.get("color", "#b88958")))
		var kind := str(building.get("kind", "decoration"))

		if kind == "garden":
			poly(diamond(p, 42, 23), Color("#67934f"))
			for row in range(3):
				draw_line(p+Vector2(-25,-10+row*9),p+Vector2(25,-10+row*9),Color("#b2ca75"),3)
		elif kind == "decoration":
			if building.get("recipe") == "pagar":
				for i in range(5):
					draw_rect(Rect2(p.x-35+i*17,p.y-12,5,26),col.darkened(0.15))
				draw_line(p+Vector2(-37,-8),p+Vector2(38,-8),col,4)
				draw_line(p+Vector2(-37,2),p+Vector2(38,2),col,4)
			else:
				draw_rect(Rect2(p.x-24,p.y-9,48,7),col)
				draw_rect(Rect2(p.x-19,p.y-2,5,25),col.darkened(0.2))
				draw_rect(Rect2(p.x+14,p.y-2,5,25),col.darkened(0.2))
		else:
			draw_colored_polygon(diamond(p+Vector2(0,3),38,22),col.darkened(0.3))
			draw_colored_polygon(PackedVector2Array([
				p+Vector2(-28,-8),p+Vector2(0,-36),
				p+Vector2(28,-8),p+Vector2(0,7)
			]),col)
			draw_colored_polygon(PackedVector2Array([
				p+Vector2(-28,-8),p+Vector2(0,7),
				p+Vector2(0,36),p+Vector2(-28,21)
			]),col.darkened(0.2))
			draw_colored_polygon(PackedVector2Array([
				p+Vector2(28,-8),p+Vector2(0,7),
				p+Vector2(0,36),p+Vector2(28,21)
			]),col.darkened(0.35))

func _draw_farm_crops() -> void:
	if not is_instance_valid(game_state):
		return

	var plots: Dictionary = game_state.world_flags.get("farm_plots", {})
	for plot in KLFarmSystem.PLOTS:
		var crop: Dictionary = plots.get(plot.id, {})
		if crop.is_empty():
			continue

		var p := iso(plot.position)
		var elapsed := game_state.day * 1440 + game_state.hour * 60 + game_state.minute - int(crop.get("planted_at", 0))
		var growth := clampf(float(elapsed) / 360.0, 0.1, 1.0)
		var height := 8.0 + growth * 24.0

		for i in range(5):
			var x := p.x - 25 + i * 12
			draw_line(
				Vector2(x,p.y),
				Vector2(x-3,p.y-height),
				Color("#477b3c"),
				3.0
			)
			draw_line(
				Vector2(x-3,p.y-height),
				Vector2(x+5,p.y-height-5),
				Color("#a6c75d"),
				3.0
			)
