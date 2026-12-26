extends RefCounted
class_name KLMap

# Data ruang desa: jalan, sungai, bangunan, dan aturan "boleh dilewati".
# Pola jalan & sungai memakai koordinat FTTR CITY v21; semua Vector2 di sini = (x, z) dunia.
const SCALE := 0.34
const LIMIT := Vector2(63.0, 20.6)
const PLAYER_RADIUS := 0.32
const REACH := 2.7

const ROADS_X: Array[float] = [-104.0, -62.0, -23.0, 14.0, 48.0, 76.0, 108.0, 154.0, 208.0, 250.0]
# [z, x awal, x akhir, jalan aspal]
const ROADS_Z := [
	[-58.0, -104.0, 250.0, false], [-21.0, -104.0, 250.0, false],
	[-5.5, -104.0, 84.0, true], [2.0, 108.0, 250.0, false], [47.5, -104.0, 250.0, true]
]
const MAIN_ROADS_X := [48.0, 154.0]
const RIVER := [
	Vector2(420, -8), Vector2(256, -10), Vector2(228, -6), Vector2(200, -12), Vector2(172, -8),
	Vector2(150, -14), Vector2(132, -17), Vector2(112, -9), Vector2(92, 0), Vector2(72, 8),
	Vector2(52, 12), Vector2(32, 9), Vector2(12, 11), Vector2(-6, 16), Vector2(-24, 13),
	Vector2(-42, 17), Vector2(-60, 21), Vector2(-80, 19), Vector2(-104, 24), Vector2(-280, 20)
]
const RIVER_HALF := 0.95
const BRIDGE_HALF := 1.15

# at = pusat (koordinat kota), size = tapak bangunan padat (meter), sign = nama di papan
const PLACES := {
	"Rumah": {"at": Vector2(-42, 35.5), "size": Vector2(6.0, 4.4), "icon": "🏠"},
	"Warung Makan": {"at": Vector2(-4.5, -39), "size": Vector2(8.4, 5.6), "icon": "🍽"},
	"Pasar Desa": {"at": Vector2(92, -39), "size": Vector2(8.6, 5.4), "icon": "🛒"},
	"Balai Desa": {"at": Vector2(62, 33), "size": Vector2(7.2, 4.6), "icon": "🏛"},
	"Bengkel": {"at": Vector2(181, -39), "size": Vector2(7.0, 5.0), "icon": "🔧"},
	"Agen Ekspedisi": {"at": Vector2(229, -39), "size": Vector2(5.4, 4.4), "icon": "📦"},
	"Penggilingan": {"at": Vector2(62, -39), "size": Vector2(6.4, 5.0), "icon": "🍚"},
	"Kandang": {"at": Vector2(-4.5, 33), "size": Vector2(6.4, 2.4), "icon": "🐔"},
	"Masjid": {"at": Vector2(-83, -40), "size": Vector2(7.2, 6.4), "icon": "🕌"},
	"Sekolah": {"at": Vector2(131, 24), "size": Vector2(10.0, 4.4), "icon": "🏫"},
	"Embung": {"at": Vector2(131, -40), "size": Vector2(9.0, 5.6), "icon": "🎣"},
	"Warungku": {"at": Vector2(229, 26), "size": Vector2(6.0, 4.6), "icon": "🏪"}
}
# Rumah tetangga: hiasan padat tanpa interaksi.
const NEIGHBOURS := [Vector2(31, -40), Vector2(31, 32), Vector2(92, 30)]
const FIELD := Vector2(-42, -40)
const COURT := Vector2(181, 25)
const PLOT_SIZE := Vector2(2.0, 3.6)

static var _trees: Array[Vector2] = []

static func to_world(city: Vector2) -> Vector2:
	return Vector2((city.x - 73.0) * SCALE, (city.y + 5.3) * SCALE)

static func plot_center(index: int) -> Vector2:
	return to_world(Vector2(-97.0 + index * 7.2, 36.5))

static func location_names() -> Array:
	return PLACES.keys() + ["Sawah"]

# Titik berdiri di depan pintu.
static func entrance(place: String) -> Vector2:
	if place == "Sawah":
		return plot_center(2) + Vector2(0, PLOT_SIZE.y * 0.5 + 0.5)
	var data: Dictionary = PLACES[place]
	return to_world(data.at) + Vector2(0, data.size.y * 0.5 + 1.2)

static func road_half(x: float) -> float:
	return 0.95 if x in MAIN_ROADS_X else 0.65

static func river_z(x: float) -> float:
	for i in RIVER.size() - 1:
		var b := to_world(RIVER[i])
		var a := to_world(RIVER[i + 1])
		if x >= a.x and x <= b.x:
			return lerpf(a.y, b.y, (x - a.x) / (b.x - a.x))
	return 999.0

static func river_distance(p: Vector2) -> float:
	var best := INF
	for i in RIVER.size() - 1:
		var near := Geometry2D.get_closest_point_to_segment(p, to_world(RIVER[i]), to_world(RIVER[i + 1]))
		best = minf(best, p.distance_to(near))
	return best

static func on_bridge(p: Vector2, margin: float = 0.0) -> bool:
	for x in ROADS_X:
		if absf(p.x - to_world(Vector2(x, 0)).x) < BRIDGE_HALF - margin:
			return true
	return false

static func solids() -> Array[Rect2]:
	var result: Array[Rect2] = []
	for place in PLACES:
		var size: Vector2 = PLACES[place].size
		result.append(Rect2(to_world(PLACES[place].at) - size * 0.5, size))
	for home in NEIGHBOURS:
		result.append(Rect2(to_world(home) - Vector2(2.7, 2.0), Vector2(5.4, 4.0)))
	return result

static func trees() -> Array[Vector2]:
	if _trees.is_empty():
		for city in [Vector2(-99, -53), Vector2(-67, -53), Vector2(-28, -53), Vector2(-18, -27), Vector2(9, -27), Vector2(43, -53),
				Vector2(19, -27), Vector2(71, -53), Vector2(113, -27), Vector2(149, -53), Vector2(149, -26), Vector2(113, -53),
				Vector2(203, -53), Vector2(159, -27), Vector2(213, -27), Vector2(245, -53), Vector2(-98, -13), Vector2(-56, 4),
				Vector2(-30, -14), Vector2(8, 3), Vector2(30, -14), Vector2(42, 3), Vector2(66, -1), Vector2(100, -14),
				Vector2(120, 8), Vector2(148, 40), Vector2(160, 40), Vector2(202, 9), Vector2(214, 40), Vector2(244, 9),
				Vector2(-57, 42), Vector2(-28, 28), Vector2(-18, 41), Vector2(19, 41), Vector2(103, 41), Vector2(81, 17)]:
			_trees.append(to_world(city))
	return _trees

static func is_walkable(p: Vector2) -> bool:
	if absf(p.x) > LIMIT.x or absf(p.y) > LIMIT.y:
		return false
	for rect in solids():
		if rect.grow(PLAYER_RADIUS).has_point(p):
			return false
	for tree in trees():
		if p.distance_squared_to(tree) < 0.25:
			return false
	return on_bridge(p, 0.2) or river_distance(p) > RIVER_HALF + PLAYER_RADIUS

# Gerak dengan geser di dinding: kalau buntu, coba satu sumbu saja.
static func slide(from: Vector2, motion: Vector2) -> Vector2:
	for step in [motion, Vector2(motion.x, 0), Vector2(0, motion.y)]:
		if step != Vector2.ZERO and is_walkable(from + step):
			return from + step
	return from

static func is_buildable(p: Vector2, half: float) -> bool:
	if absf(p.x) > LIMIT.x - half or absf(p.y) > LIMIT.y - half:
		return false
	for rect in solids():
		if rect.grow(half + 0.5).has_point(p):
			return false
	for place in location_names():
		if p.distance_to(entrance(place)) < half + 1.8:
			return false
	for i in KLFarmSystem.PLOTS.size():
		if Rect2(plot_center(i) - PLOT_SIZE * 0.5, PLOT_SIZE).grow(half + 0.4).has_point(p):
			return false
	for tree in trees():
		if p.distance_to(tree) < half + 0.7:
			return false
	for x in ROADS_X:
		if absf(p.x - to_world(Vector2(x, 0)).x) < half + road_half(x) + 0.2:
			return false
	for road in ROADS_Z:
		var z := to_world(Vector2(0, road[0])).y
		if p.x > to_world(Vector2(road[1], 0)).x - half and p.x < to_world(Vector2(road[2], 0)).x + half \
				and absf(p.y - z) < half + 1.1:
			return false
	return river_distance(p) > half + RIVER_HALF + 0.4

static func nearest_location(p: Vector2) -> String:
	for i in KLFarmSystem.PLOTS.size():
		if Rect2(plot_center(i) - PLOT_SIZE * 0.5, PLOT_SIZE).grow(0.7).has_point(p):
			return "Sawah"
	var best := ""
	var distance := REACH
	for place in PLACES:
		var d := p.distance_to(entrance(place))
		if d < distance:
			distance = d
			best = place
	return best

static func nearest_plot(p: Vector2) -> int:
	var best := 0
	for i in KLFarmSystem.PLOTS.size():
		if absf(plot_center(i).x - p.x) < absf(plot_center(best).x - p.x):
			best = i
	return best

# Persimpangan jalan untuk warga yang berjalan-jalan.
static func road_nodes() -> Array[Vector2i]:
	var nodes: Array[Vector2i] = []
	for i in ROADS_X.size():
		for j in ROADS_Z.size():
			if ROADS_X[i] >= ROADS_Z[j][1] and ROADS_X[i] <= ROADS_Z[j][2]:
				nodes.append(Vector2i(i, j))
	return nodes

static func node_position(node: Vector2i) -> Vector2:
	return to_world(Vector2(ROADS_X[node.x], ROADS_Z[node.y][0]))

static func next_nodes(node: Vector2i) -> Array[Vector2i]:
	var nodes := road_nodes()
	var result: Array[Vector2i] = []
	for step in [Vector2i(1, 0), Vector2i(-1, 0)]:
		if nodes.has(node + step):
			result.append(node + step)
	for direction in [1, -1]:
		var j: int = node.y + direction
		while j >= 0 and j < ROADS_Z.size():
			if nodes.has(Vector2i(node.x, j)):
				result.append(Vector2i(node.x, j))
				break
			j += direction
	return result
