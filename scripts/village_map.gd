extends RefCounted
class_name KLMap

# Data ruang satu wilayah (desa + sungai + kota). Bawaan: Desa Sukamaju dan Kota Sukaraja.
# Wilayah lain dimuat use(id) dari data/kota/<id>.json, hanya satu yang aktif pada satu waktu.
# Jalan dan sungai kota-kota itu mengikuti peta nyata (lihat tools/rancang_kota.py).
# Semua Vector2 di sini = (x, z) dunia dalam meter. Sudut 0 derajat = menghadap selatan (+z).
const LIMIT := Vector2(126.0, 74.0)
const AREA := Vector2(288, 192) # luas tanah yang digambar
const PLAYER_RADIUS := 0.32
const REACH := 3.0
const CELL := 16.0

# w = lebar jalan, side = lebar trotoar, kind = permukaan. Titik yang sama di dua jalan = persimpangan.
const _ROADS := [
	{"name": "Jalan Raya Sukamaju", "w": 7.0, "side": 0.0, "kind": "asphalt", "pts": [Vector2(-144, 40), Vector2(-122, 39), Vector2(-100, 34), Vector2(-70, 40), Vector2(-42, 36), Vector2(-18, 28), Vector2(6, 21), Vector2(28, 19)]},
	{"name": "Jalan Merdeka", "w": 16.0, "side": 3.4, "kind": "asphalt", "pts": [Vector2(28, 19), Vector2(46, 18), Vector2(62, 16), Vector2(90, 16), Vector2(108, 13), Vector2(144, 6)]},
	{"name": "Jalan Masjid", "w": 4.6, "side": 0.0, "kind": "asphalt", "pts": [Vector2(-70, 40), Vector2(-74, 22), Vector2(-66, 6), Vector2(-71, -12), Vector2(-62, -30), Vector2(-64, -52), Vector2(-56, -72), Vector2(-52, -96)]},
	{"name": "Gang Melati", "w": 3.0, "side": 0.0, "kind": "paving", "pts": [Vector2(-66, 6), Vector2(-50, 1), Vector2(-36, 7), Vector2(-24, 3), Vector2(-14, -10)]},
	{"name": "Gang Kenanga", "w": 3.0, "side": 0.0, "kind": "paving", "pts": [Vector2(-42, 36), Vector2(-39, 21), Vector2(-36, 7)]},
	{"name": "Jalan Sawah", "w": 3.2, "side": 0.0, "kind": "dirt", "pts": [Vector2(-71, -12), Vector2(-92, -15), Vector2(-108, -7), Vector2(-117, 12), Vector2(-100, 34)]},
	{"name": "Jalan Embung", "w": 3.2, "side": 0.0, "kind": "dirt", "pts": [Vector2(-62, -30), Vector2(-44, -34), Vector2(-28, -30), Vector2(-14, -10)]},
	{"name": "Jalan Kali", "w": 3.0, "side": 0.0, "kind": "dirt", "pts": [Vector2(-14, -10), Vector2(-10, 8), Vector2(-18, 28)]},
	{"name": "Jalan Gilingan", "w": 3.4, "side": 0.0, "kind": "dirt", "pts": [Vector2(-64, -52), Vector2(-86, -52), Vector2(-104, -38), Vector2(-92, -15)]},
	{"name": "Gang Mawar", "w": 3.0, "side": 0.0, "kind": "paving", "pts": [Vector2(-70, 40), Vector2(-76, 54), Vector2(-60, 64), Vector2(-38, 58), Vector2(-24, 62), Vector2(-10, 50), Vector2(-18, 28)]},
	{"name": "Jembatan Kali", "w": 3.4, "side": 0.0, "kind": "paving", "pts": [Vector2(-14, -10), Vector2(3, -17), Vector2(20, -24), Vector2(28, -25)]},
	{"name": "Jalan Pahlawan", "w": 8.0, "side": 2.6, "kind": "asphalt", "pts": [Vector2(46, 18), Vector2(45, -2), Vector2(49, -25), Vector2(45, -46), Vector2(52, -66), Vector2(50, -96)]},
	{"name": "Jalan Diponegoro", "w": 8.0, "side": 2.6, "kind": "asphalt", "pts": [Vector2(90, 16), Vector2(93, -6), Vector2(87, -29), Vector2(92, -52), Vector2(98, -96)]},
	{"name": "Jalan Cempaka", "w": 7.0, "side": 2.2, "kind": "asphalt", "pts": [Vector2(28, -25), Vector2(49, -25), Vector2(68, -30), Vector2(87, -29), Vector2(112, -38), Vector2(144, -34)]},
	{"name": "Jalan Kartini", "w": 7.0, "side": 2.2, "kind": "asphalt", "pts": [Vector2(52, -66), Vector2(72, -56), Vector2(92, -52), Vector2(116, -60), Vector2(144, -62)]},
	{"name": "Jalan Veteran", "w": 7.0, "side": 2.2, "kind": "asphalt", "pts": [Vector2(108, 13), Vector2(114, -12), Vector2(112, -38), Vector2(116, -60)]},
	{"name": "Jalan Mal", "w": 7.0, "side": 2.2, "kind": "asphalt", "pts": [Vector2(62, 16), Vector2(60, 40), Vector2(76, 56), Vector2(100, 55), Vector2(110, 38), Vector2(108, 13)]},
	{"name": "Gang Pasar", "w": 3.4, "side": 0.0, "kind": "paving", "pts": [Vector2(60, 40), Vector2(46, 51), Vector2(24, 50), Vector2(18, 36), Vector2(28, 19)]}
]
const _RIVER := [Vector2(12, -112), Vector2(6, -80), Vector2(-4, -54), Vector2(3, -34), Vector2(2, -17), Vector2(7, 2), Vector2(4, 21), Vector2(8, 40), Vector2(1, 60), Vector2(8, 82), Vector2(4, 112)]
const RIVER_HALF := 4.0
const WATER_Y := -0.75

# at = pusat, yaw = arah hadap, size = tapak padat (lebar, dalam), icon dipakai peta
const _PLACES := {
	"Rumah": {"at": Vector2(-28.5, 20), "yaw": -90.0, "size": Vector2(8.0, 7.0), "icon": "🏠"},
	"Warung Makan": {"at": Vector2(-31, 44.5), "yaw": 176.0, "size": Vector2(9.0, 6.6), "icon": "🍽"},
	"Pasar Desa": {"at": Vector2(38, 38.5), "yaw": 180.0, "size": Vector2(17.0, 9.0), "icon": "🛒"},
	"Balai Desa": {"at": Vector2(-57.5, -7), "yaw": -98.0, "size": Vector2(11.0, 7.0), "icon": "🏛"},
	"Bengkel": {"at": Vector2(35.5, -36.5), "yaw": 0.0, "size": Vector2(10.0, 8.0), "icon": "🔧"},
	"Agen Ekspedisi": {"at": Vector2(33.5, -5), "yaw": 88.0, "size": Vector2(9.0, 8.0), "icon": "📦"},
	"Penggilingan": {"at": Vector2(-84, -41), "yaw": 180.0, "size": Vector2(9.6, 7.0), "icon": "🍚"},
	"Kandang": {"at": Vector2(-97, -22.5), "yaw": 12.0, "size": Vector2(9.0, 4.0), "icon": "🐔"},
	"Masjid": {"at": Vector2(-83, 13), "yaw": 82.0, "size": Vector2(12.0, 11.0), "icon": "🕌"},
	"Sekolah": {"at": Vector2(-51.5, -45), "yaw": -92.0, "size": Vector2(17.0, 7.0), "icon": "🏫"},
	"Embung": {"at": Vector2(-31, -46), "yaw": 4.0, "size": Vector2(17.0, 12.0), "icon": "🎣"},
	"Warungku": {"at": Vector2(-55.5, 28.5), "yaw": 6.0, "size": Vector2(7.4, 6.0), "icon": "🏪"},
	"Mal Sukaraja": {"at": Vector2(83, 37), "yaw": 180.0, "size": Vector2(30.0, 17.0), "icon": "🛍"},
	"Alun-alun": {"at": Vector2(69, -7), "yaw": 0.0, "size": Vector2(3.4, 3.4), "icon": "🌳"}
}
# Rumah tetangga yang berpenghuni.
const _HOMES := [
	{"at": Vector2(-47, 12), "yaw": 172.0, "size": Vector2(8.4, 7.0)},
	{"at": Vector2(-25.5, -6), "yaw": 20.0, "size": Vector2(8.0, 6.6)},
	{"at": Vector2(-43, -7.5), "yaw": -8.0, "size": Vector2(8.6, 6.8)}
]
const _FIELD := {"at": Vector2(-39.5, -20.5), "yaw": 5.0, "size": Vector2(22.0, 12.0)}
const _COURT := {"at": Vector2(-13.5, -38), "yaw": -18.0, "size": Vector2(12.0, 7.0)}
const _PARK := {"at": Vector2(69, -7.5), "yaw": 0.0, "size": Vector2(36.0, 27.0)}
# Petak sawah hias (dikelilingi pematang).
const _PADDIES := [
	{"at": Vector2(-102, 21), "yaw": 0.0, "size": Vector2(12.0, 7.5)}, {"at": Vector2(-89, 26), "yaw": -8.0, "size": Vector2(12.0, 8.0)},
	{"at": Vector2(-120, -18), "yaw": 24.0, "size": Vector2(16.0, 13.0)}, {"at": Vector2(-123, -35), "yaw": 12.0, "size": Vector2(20.0, 14.0)},
	{"at": Vector2(-128, 22), "yaw": -10.0, "size": Vector2(12.0, 16.0)}, {"at": Vector2(-129, 2), "yaw": 4.0, "size": Vector2(14.0, 14.0)},
	{"at": Vector2(-90, 53), "yaw": 6.0, "size": Vector2(17.0, 15.0)}, {"at": Vector2(-109, 50), "yaw": -4.0, "size": Vector2(16.0, 13.0)},
	{"at": Vector2(-112, 67), "yaw": 3.0, "size": Vector2(22.0, 13.0)}, {"at": Vector2(-88, 71), "yaw": 8.0, "size": Vector2(18.0, 13.0)},
	{"at": Vector2(-107, -58), "yaw": -8.0, "size": Vector2(18.0, 15.0)}, {"at": Vector2(-86, -66), "yaw": 4.0, "size": Vector2(18.0, 14.0)}
]
const PLOT_SIZE := Vector2(3.4, 5.2)

# Wilayah yang sedang aktif.
static var city_id := "sukaraja"
static var CITY_X := 21.0 # batas desa dan kota
static var CITY_SIDE := 1.0 # 1 = kota di timur, -1 = kota di barat
static var ROADS: Array = _ROADS
static var RIVER: Array = _RIVER
static var PLACES: Dictionary = _PLACES
static var HOMES: Array = _HOMES
static var FIELD: Dictionary = _FIELD
static var COURT: Dictionary = _COURT
static var PARK: Dictionary = _PARK
static var PADDIES: Array = _PADDIES
static var FIELD_ROW := Vector2(-108.5, 6.5) # petak pertama sawah pemain
static var GATE := 118.0 # letak gapura desa di sepanjang jalan raya
static var NAMES := {} # nama asli tempat di kota nyata, misalnya "Masjid": "Masjid Agung Serang"
static var BUSY := [] # jalan kota yang dilalui kendaraan, selain jalan raya dan jalan utama
static var _baked := {} # kapling, tiang, dan pohon yang sudah dihitung alat panggang

static var ignore_baked := false # alat panggang dan tes menghitung ulang dari nol
static var _ready := false
static var _detours := {}
static var _paths: Array[PackedVector2Array] = []
static var _river := PackedVector2Array()
static var _rail := PackedVector2Array() # rel layang; kosong bila kotanya tidak punya
static var _segments := {}
static var _boxes: Array[Dictionary] = []
static var _box_cells := {}
static var _lots: Array[Dictionary] = []
static var _trees: Array[Vector2] = []
static var _poles: Array[Dictionary] = []
static var _graph: AStar2D

# --- Ganti wilayah ---------------------------------------------------------------

static func use(id: String) -> void:
	if not KLKota.DATA.has(id):
		id = KLKota.AWAL
	if id == city_id and _ready and not ignore_baked:
		return
	city_id = id
	_ready = false
	_paths.clear()
	_river = PackedVector2Array()
	_rail = PackedVector2Array()
	_segments.clear()
	_boxes.clear()
	_box_cells.clear()
	_lots.clear()
	_trees.clear()
	_poles.clear()
	_graph = null
	CITY_X = 21.0
	CITY_SIDE = 1.0
	ROADS = _ROADS
	RIVER = _RIVER
	PLACES = _PLACES
	HOMES = _HOMES
	FIELD = _FIELD
	COURT = _COURT
	PARK = _PARK
	PADDIES = _PADDIES
	FIELD_ROW = Vector2(-108.5, 6.5)
	GATE = 118.0
	NAMES = {}
	BUSY = []
	_baked = {}
	if id != KLKota.AWAL:
		_load_layout(id)

static func _load_layout(id: String) -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/kota/%s.json" % id))
	CITY_X = d.batas
	CITY_SIDE = d.sisi
	ROADS = []
	for road in d.jalan:
		ROADS.append({"name": road.nama, "w": road.w, "side": road.side, "kind": road.kind, "pts": road.pts.map(_v2)})
	RIVER = d.sungai.map(_v2)
	PLACES = {}
	for place in _PLACES: # urutan dan ikon tetap sama di semua wilayah
		PLACES[place] = _box(d.tempat[place])
		PLACES[place]["icon"] = _PLACES[place].icon
	HOMES = d.rumah.map(_box)
	FIELD = _box(d.lapangan)
	COURT = _box(d.voli)
	PARK = _box(d.taman)
	PADDIES = d.sawah.map(_box)
	FIELD_ROW = _v2(d.petak)
	GATE = d.gapura
	NAMES = d.nama
	BUSY = d.ramai.map(func(i: float) -> int: return int(i))
	if not d.rel.is_empty():
		_rail = _smooth(d.rel.map(_v2))

static func _v2(p: Array) -> Vector2:
	return Vector2(p[0], p[1])

static func _box(d: Dictionary) -> Dictionary:
	return {"at": _v2(d.at), "yaw": float(d.yaw), "size": _v2(d.size)}

# Seberapa jauh titik masuk ke kota, dalam meter dari batas. Negatif = desa.
static func inland(p: Vector2) -> float:
	return (p.x - CITY_X) * CITY_SIDE

static func in_city(p: Vector2) -> bool:
	return inland(p) > 0.0

# --- Persiapan: sekali saja, hasilnya selalu sama (benih acak tetap) -------------

static func prepare() -> void:
	if _ready:
		return
	_ready = true
	for i in ROADS.size():
		var path := _smooth(ROADS[i].pts)
		_paths.append(path)
		for n in path.size() - 1:
			_store(path[n], path[n + 1], i)
	_river = _smooth(RIVER)
	if city_id == KLKota.AWAL: # di atas median Jalan Merdeka
		_rail = _paths[1]
	for place in PLACES:
		if place != "Embung":
			_add_box(PLACES[place], place)
	for home in HOMES:
		_add_box(home, "home")
	_build_graph()
	if _load_baked():
		_lots.assign(_baked.kapling)
		for lot in _lots:
			_add_box(lot, lot.kind)
		_poles.assign(_baked.tiang)
		_trees.assign(_baked.pohon)
		return
	_build_poles()
	_build_lots()
	_build_trees()

## Hasil tools/panggang_kota.gd: kapling, tiang, pohon, gambar tanah, dan papan nama kota.
static func _load_baked() -> bool:
	var path := "res://data/kota/%s.kota" % city_id
	if ignore_baked or not FileAccess.file_exists(path):
		return false
	_baked = FileAccess.open(path, FileAccess.READ).get_var()
	return true

## Gambar tanah kota: "a" jarak jalan dan air, "b" jarak benda, sawah, dan lantai kota.
static func ground(part: String) -> Texture2D:
	if city_id == KLKota.AWAL or not _baked.has(part):
		return load("res://assets/ground/tanah_%s.png" % part)
	return _picture(part)

## Papan nama kota; null untuk Sukaraja yang memakai papan bawaan.
static func signs() -> Texture2D:
	return _picture("papan") if _baked.has("papan") else null

static func _picture(key: String) -> Texture2D:
	if _baked[key] is PackedByteArray:
		var image := Image.new()
		image.load_webp_from_buffer(_baked[key])
		if key == "papan":
			image.generate_mipmaps()
		_baked[key] = ImageTexture.create_from_image(image)
	return _baked[key]

static func _smooth(points: Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in points.size() - 1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var before: Vector2 = points[i - 1] if i > 0 else a * 2.0 - b
		var after: Vector2 = points[i + 2] if i + 2 < points.size() else b * 2.0 - a
		var steps := maxi(2, int(a.distance_to(b) / 3.0))
		for n in steps:
			result.append(a.cubic_interpolate(b, before, after, float(n) / steps))
	result.append(points[-1])
	return result

static func _store(a: Vector2, b: Vector2, road: int) -> void:
	var from := (a.min(b) / CELL).floor()
	var to := (a.max(b) / CELL).floor()
	for x in range(int(from.x), int(to.x) + 1):
		for y in range(int(from.y), int(to.y) + 1):
			var key := Vector2i(x, y)
			if not _segments.has(key):
				_segments[key] = []
			_segments[key].append([a, b, road])

static func _add_box(data: Dictionary, kind: String) -> void:
	var box := {"at": data.at, "yaw": data.yaw, "size": data.size, "kind": kind, "r": data.size.length() * 0.5}
	_boxes.append(box)
	var reach := Vector2.ONE * (float(box.r) + 6.0)
	var from: Vector2 = ((data.at - reach) / CELL).floor()
	var to: Vector2 = ((data.at + reach) / CELL).floor()
	for x in range(int(from.x), int(to.x) + 1):
		for y in range(int(from.y), int(to.y) + 1):
			var key := Vector2i(x, y)
			if not _box_cells.has(key):
				_box_cells[key] = []
			_box_cells[key].append(box)

static func _build_graph() -> void:
	_graph = AStar2D.new()
	var known := {}
	for path in _paths:
		var last := -1
		for p in path:
			if absf(p.x) > LIMIT.x or absf(p.y) > LIMIT.y:
				last = -1
				continue
			var key := Vector2i((p * 10.0).round())
			if not known.has(key):
				known[key] = known.size()
				_graph.add_point(known[key], p)
			if last >= 0:
				_graph.connect_points(last, known[key])
			last = known[key]
	# Ujung jalan yang hanya tersambung di luar peta tidak dipakai berjalan kaki.
	var parts := {}
	var best := 0
	for id in _graph.get_point_ids():
		if parts.has(id):
			continue
		var queue: Array = [id]
		parts[id] = id
		for at in queue:
			for next in _graph.get_point_connections(at):
				if not parts.has(next):
					parts[next] = id
					queue.append(next)
		if parts.values().count(id) > parts.values().count(best):
			best = id
	for id in parts:
		if parts[id] != best:
			_graph.remove_point(id)

static func _build_poles() -> void:
	# Tiang listrik di satu sisi jalan; lampu jalan menempel di tiang yang sama.
	for i in ROADS.size():
		var road: Dictionary = ROADS[i]
		if road.w < 3.2 or road.name == "Jembatan Kali":
			continue
		var side: float = 1.0 if i % 2 == 0 else -1.0
		var travelled := 8.0
		var run := []
		var path := _paths[i]
		for n in path.size() - 1:
			var way := path[n + 1] - path[n]
			travelled += way.length()
			if travelled < 21.0:
				continue
			var p: Vector2 = path[n] + way.orthogonal().normalized() * side * (road.w * 0.5 + 0.7)
			if _clear_of_roads(p, 0.35, i) and river_distance(p) > RIVER_HALF + 1.0 and box_distance(p) > 0.8 and _far_from_doors(p, 2.4):
				run.append({"at": p, "yaw": rad_to_deg(atan2(way.x, way.y)), "side": side, "next": Vector2.INF, "city": road.side > 0.0})
				travelled = 0.0
		for n in run.size():
			if n + 1 < run.size() and run[n].at.distance_to(run[n + 1].at) < 34.0:
				run[n].next = run[n + 1].at
			_poles.append(run[n])

# Rumah dan ruko lain mengikuti lekuk jalan: rapat di kota, renggang dan agak miring di desa.
static func _build_lots() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 62
	for i in ROADS.size():
		var road: Dictionary = ROADS[i]
		if road.name == "Jembatan Kali":
			continue
		var path := _paths[i]
		for side in [1.0, -1.0]:
			var s := 5.0
			var length := _length(path)
			while s < length - 4.0:
				var here := _along(path, s)
				var city := in_city(here[0])
				var size: Vector2
				var kind := "house"
				if city and road.side > 0.0:
					var units := rng.randi_range(2, 4)
					size = Vector2(units * 4.4, 9.0)
					kind = "ruko"
					if rng.randf() < 0.16:
						size = Vector2(15, 12)
						kind = "office"
				elif city:
					size = Vector2(rng.randf_range(6.0, 8.0), 6.4)
				else:
					size = Vector2(rng.randf_range(7.0, 9.4), rng.randf_range(6.2, 7.6))
				var mid := _along(path, minf(length, s + size.x * 0.5))
				var tangent: Vector2 = mid[1]
				var out: Vector2 = tangent.orthogonal() * side
				var setback: float = road.w * 0.5 + road.side + (0.35 if kind != "house" else (0.9 if city else rng.randf_range(2.6, 6.0)))
				var lot := {"at": mid[0] + out * (setback + size.y * 0.5), "size": size, "kind": kind,
					"yaw": rad_to_deg(atan2(-out.x, -out.y)) + (rng.randf_range(-7, 7) if kind == "house" else 0.0), "seed": rng.randi() % 10000, "city": city}
				if kind != "house" and not _lot_free(lot, i): # tikungan: coba bangunan sempit, agak mundur
					lot.kind = "ruko"
					lot.size = Vector2(8.8, 8.0)
					mid = _along(path, minf(length, s + 4.4))
					out = mid[1].orthogonal() * side
					lot.at = mid[0] + out * (setback + 0.7 + 4.0)
					lot.yaw = rad_to_deg(atan2(-out.x, -out.y))
					size = lot.size
				if _lot_free(lot, i):
					_lots.append(lot)
					_add_box(lot, kind)
					s += size.x + (rng.randf_range(0.0, 0.3) if kind != "house" else (rng.randf_range(1.0, 2.5) if city else rng.randf_range(3.5, 11.0)))
				else:
					s += 2.0

	# Kampung kota di belakang ruko: rumah kecil berimpitan menghadap ke mana-mana.
	for i in 700:
		var lot := {"at": _city_spot(rng), "size": Vector2(rng.randf_range(6, 9), rng.randf_range(6, 8)),
			"kind": "house" if i % 4 else "tower", "yaw": rng.randf_range(-30, 30) + (i % 4) * 90.0, "seed": rng.randi() % 10000, "city": true}
		if lot.kind == "tower":
			lot.size = Vector2(11, 11)
		if _lot_free(lot, -1) and road_distance(lot.at) > 5.5:
			_lots.append(lot)
			_add_box(lot, lot.kind)

static func _city_spot(rng: RandomNumberGenerator) -> Vector2:
	if CITY_SIDE > 0.0:
		return Vector2(rng.randf_range(CITY_X + 5, 138), rng.randf_range(-90, 90))
	return Vector2(rng.randf_range(-138, CITY_X - 5), rng.randf_range(-90, 90))

static func _lot_free(lot: Dictionary, road: int) -> bool:
	if absf(lot.at.x) > AREA.x * 0.5 - 8 or absf(lot.at.y) > AREA.y * 0.5 - 8:
		return false
	var forward := facing(lot.yaw)
	var right := Vector2(forward.y, -forward.x)
	var steps := Vector2i(maxi(2, int(lot.size.x / 2.0)), maxi(2, int(lot.size.y / 2.0)))
	for x in steps.x + 1:
		for y in steps.y + 1:
			var p: Vector2 = lot.at + right * lot.size.x * (float(x) / steps.x - 0.5) + forward * lot.size.y * (float(y) / steps.y - 0.5)
			if road_distance(p) < (0.05 if lot.city else 1.2) or river_distance(p) < RIVER_HALF + 2.0 or box_distance(p) < (0.02 if lot.kind != "house" else (0.9 if lot.city else 1.6)):
				return false
			if in_yard(p, 1.2) or under_rail(p, 5.2) or not _far_from_doors(p, 3.4):
				return false
			for pole in _poles:
				if pole.at.distance_squared_to(p) < 0.8:
					return false
	# Sudut bangunan lain juga tidak boleh masuk ke bangunan ini.
	for box in _boxes:
		if box.at.distance_to(lot.at) < float(box.r) + lot.size.length() * 0.5:
			for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				if rect_distance(lot, from_local(box, box.size * 0.49 * corner)) < -0.14:
					return false
	return true

static func _build_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	# Pohon peneduh di trotoar, lalu pohon halaman dan kebun.
	for i in ROADS.size():
		var road: Dictionary = ROADS[i]
		if road.side < 2.0:
			continue
		var path := _paths[i]
		for side in [1.0, -1.0]:
			var s := 9.0
			while s < _length(path):
				var here := _along(path, s)
				_try_tree(here[0] + here[1].orthogonal() * side * (road.w * 0.5 + 0.75), 1.6)
				s += rng.randf_range(11.0, 17.0)
	for i in 34:
		var angle := i * TAU / 34.0
		var edge := Vector2(cos(angle), sin(angle))
		_try_tree(PARK.at + edge / maxf(absf(edge.x), absf(edge.y)) * PARK.size * 0.5 * (0.93 if i % 2 == 0 else 0.7), 2.0)
	for i in 900:
		var p := Vector2(rng.randf_range(-138, 138), rng.randf_range(-90, 90))
		if in_city(p) and i % 5 != 0:
			continue
		if not in_yard(p, 1.0) and (absf(p.x) > LIMIT.x or absf(p.y) > LIMIT.y or i % 2 == 0):
			_try_tree(p, 3.0)

static func _try_tree(p: Vector2, room: float) -> void:
	if absf(p.x) > AREA.x * 0.5 - 3 or absf(p.y) > AREA.y * 0.5 - 3:
		return
	if under_rail(p, 6.2) or road_distance(p) < 0.4 or river_distance(p) < RIVER_HALF + 1.6 or box_distance(p) < room * 0.55 or not _far_from_doors(p, 2.9):
		return
	for q in _trees:
		if p.distance_squared_to(q) < room * room * 2.6:
			return
	for pole in _poles:
		if p.distance_squared_to(pole.at) < 4.0:
			return
	_trees.append(p)

static func _length(path: PackedVector2Array) -> float:
	var total := 0.0
	for i in path.size() - 1:
		total += path[i].distance_to(path[i + 1])
	return total

# [titik, arah] pada jarak s dari pangkal jalan.
static func _along(path: PackedVector2Array, s: float) -> Array:
	for i in path.size() - 1:
		var d := path[i].distance_to(path[i + 1])
		if s <= d or i == path.size() - 2:
			return [path[i].lerp(path[i + 1], clampf(s / d, 0.0, 1.0)), (path[i + 1] - path[i]).normalized()]
		s -= d
	return [path[0], Vector2.RIGHT]

static func _clear_of_roads(p: Vector2, gap: float, own: int) -> bool:
	for entry in _segments.get(Vector2i((p / CELL).floor()), []):
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, entry[0], entry[1])) < ROADS[entry[2]].w * 0.5 + (gap if entry[2] != own else 0.3):
			return false
	return true

# Titik di badan jalan sendiri yang tidak terkena jalan lain.
static func _off_others(p: Vector2, gap: float, own: int) -> bool:
	for entry in _segments.get(Vector2i((p / CELL).floor()), []):
		if entry[2] != own and p.distance_to(Geometry2D.get_closest_point_to_segment(p, entry[0], entry[1])) < ROADS[entry[2]].w * 0.5 + gap:
			return false
	return true

static func _far_from_doors(p: Vector2, gap: float) -> bool:
	for place in PLACES:
		if p.distance_squared_to(entrance(place)) < gap * gap:
			return false
	for home in HOMES:
		if p.distance_squared_to(door(home)) < gap * gap:
			return false
	return p.distance_squared_to(entrance("Sawah")) > gap * gap

# --- Bentuk dan jarak ----------------------------------------------------------

static func facing(yaw: float) -> Vector2:
	return Vector2(sin(deg_to_rad(yaw)), cos(deg_to_rad(yaw)))

static func local(data: Dictionary, p: Vector2) -> Vector2:
	var forward := facing(data.yaw)
	var d: Vector2 = p - data.at
	return Vector2(d.dot(Vector2(forward.y, -forward.x)), d.dot(forward))

static func from_local(data: Dictionary, p: Vector2) -> Vector2:
	var forward := facing(data.yaw)
	return data.at + Vector2(forward.y, -forward.x) * p.x + forward * p.y

static func rect_distance(data: Dictionary, p: Vector2) -> float:
	var d: Vector2 = local(data, p).abs() - data.size * 0.5
	return Vector2(maxf(d.x, 0), maxf(d.y, 0)).length() + minf(maxf(d.x, d.y), 0.0)

static func paths() -> Array[PackedVector2Array]:
	prepare()
	return _paths

static func river_path() -> PackedVector2Array:
	prepare()
	return _river

static func rail() -> PackedVector2Array:
	prepare()
	return _rail

# Di Sukaraja relnya ada di median jalan, jadi tidak perlu diperiksa.
static func under_rail(p: Vector2, gap: float) -> bool:
	if city_id != KLKota.AWAL:
		for i in _rail.size() - 1:
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, _rail[i], _rail[i + 1])) < gap:
				return true
	return false

static func lots() -> Array[Dictionary]:
	prepare()
	return _lots

static func poles() -> Array[Dictionary]:
	prepare()
	return _poles

static func trees() -> Array[Vector2]:
	prepare()
	return _trees

static func solids() -> Array[Dictionary]:
	prepare()
	return _boxes

static func box_distance(p: Vector2) -> float:
	var best := 6.0
	for box in _box_cells.get(Vector2i((p / CELL).floor()), []):
		best = minf(best, rect_distance(box, p))
	return best

# Jarak ke tepi badan jalan + trotoar (negatif = di atasnya).
static func road_distance(p: Vector2, with_side := true, kind := "") -> float:
	prepare()
	var best := 12.0
	var cell := Vector2i((p / CELL).floor())
	for x in range(-1, 2):
		for y in range(-1, 2):
			for entry in _segments.get(cell + Vector2i(x, y), []):
				var road: Dictionary = ROADS[entry[2]]
				if kind.is_empty() or road.kind == kind:
					best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, entry[0], entry[1])) - road.w * 0.5 - (road.side if with_side else 0.0))
	return best

static func river_distance(p: Vector2) -> float:
	prepare()
	var best := INF
	for i in _river.size() - 1:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, _river[i], _river[i + 1])))
	return best

static func pond_distance(p: Vector2) -> float:
	var pond: Dictionary = PLACES["Embung"]
	var half: Vector2 = pond.size * 0.5
	return ((local(pond, p) / half).length() - 1.0) * half.y

static func water_distance(p: Vector2) -> float:
	return minf(river_distance(p) - RIVER_HALF, pond_distance(p))

static func on_bridge(p: Vector2, margin := 0.0) -> bool:
	return road_distance(p, false) < 0.25 - margin

# Halaman terbuka yang tidak boleh ditumbuhi rumah atau pohon.
static func in_yard(p: Vector2, gap := 0.0) -> bool:
	for yard in [FIELD, COURT, PARK] + PADDIES:
		if rect_distance(yard, p) < gap:
			return true
	if pond_distance(p) < gap + 0.8:
		return true
	return Rect2(plot_center(0) - PLOT_SIZE, plot_center(KLFarmSystem.PLOTS.size() - 1) - plot_center(0) + PLOT_SIZE * 2.0).grow(gap).has_point(p)

# Tinggi pijakan: trotoar dan taman sedikit lebih tinggi daripada jalan.
static func height(p: Vector2) -> float:
	if in_city(p) and road_distance(p, false, "asphalt") > 0.0:
		return 0.14
	return 0.0

static func district(p: Vector2) -> String:
	return KLKota.city_title(city_id) if in_city(p) else (KLKota.river_title(city_id) if river_distance(p) < 9.0 else KLKota.village_title(city_id))

static func street(p: Vector2) -> String:
	prepare()
	var best := 14.0
	var name := ""
	for i in ROADS.size():
		for n in _paths[i].size() - 1:
			var d: float = p.distance_to(Geometry2D.get_closest_point_to_segment(p, _paths[i][n], _paths[i][n + 1])) - ROADS[i].w * 0.5
			if d < best:
				best = d
				name = ROADS[i].name
	return name

# --- Tempat ----------------------------------------------------------------------

## Baliho: letak, arah, papan depan, papan belakang.
static func billboards() -> Array:
	if city_id == KLKota.AWAL:
		return [[Vector2(20, 11.5), -72.0, 0, 3], [Vector2(-92, 30), 70.0, 2, 1], [Vector2(51, 31), 200.0, 1, 0], [Vector2(118, 24), 215.0, 3, 2]]
	var faces := [[0, 3], [2, 1], [1, 0], [3, 2]]
	var found := []
	for r in ROADS.size():
		if ROADS[r].w < 7.0:
			continue
		var path := paths()[r]
		var s := 18.0
		while s < _length(path) - 18.0 and found.size() < faces.size():
			var here := _along(path, s)
			s += 5.0
			for side in [1.0, -1.0]:
				var p: Vector2 = here[0] + here[1].orthogonal() * side * (ROADS[r].w * 0.5 + ROADS[r].side + 3.6)
				if absf(p.x) > LIMIT.x - 4.0 or absf(p.y) > LIMIT.y - 4.0 or box_distance(p) < 3.6 or road_distance(p) < 3.0 or water_distance(p) < 3.6 or not _far_from_doors(p, 5.0):
					continue
				if in_yard(p, 2.0) or under_rail(p, 8.0) or found.any(func(f: Array) -> bool: return f[0].distance_to(p) < 38.0):
					continue
				found.append([p, rad_to_deg(atan2(here[1].x, here[1].y)) - side * 18.0, faces[found.size()][0], faces[found.size()][1]])
				break
	return found

static func plot_center(index: int) -> Vector2:
	return FIELD_ROW + Vector2(index * (PLOT_SIZE.x + 0.7), 0)

static func location_names() -> Array:
	return PLACES.keys() + ["Sawah"]

static func door(data: Dictionary) -> Vector2:
	return data.at + facing(data.yaw) * (data.size.y * 0.5 + 1.2)

# Titik berdiri di depan pintu.
static func entrance(place: String) -> Vector2:
	if place == "Sawah":
		return plot_center(2) + Vector2(0, PLOT_SIZE.y * 0.5 + 0.6)
	return door(PLACES[place])

static func nearest_location(p: Vector2) -> String:
	for i in KLFarmSystem.PLOTS.size():
		if Rect2(plot_center(i) - PLOT_SIZE * 0.5, PLOT_SIZE).grow(0.8).has_point(p):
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

# --- Aturan gerak ------------------------------------------------------------------

static func is_walkable(p: Vector2) -> bool:
	prepare()
	if absf(p.x) > LIMIT.x or absf(p.y) > LIMIT.y:
		return false
	if box_distance(p) < PLAYER_RADIUS:
		return false
	for tree in _trees:
		if p.distance_squared_to(tree) < 0.3:
			return false
	for pole in _poles:
		if p.distance_squared_to(pole.at) < 0.16:
			return false
	return water_distance(p) > PLAYER_RADIUS or on_bridge(p, 0.2)

# Gerak dengan geser di dinding: dinding boleh miring, jadi coba belokan yang makin tajam.
static func slide(from: Vector2, motion: Vector2) -> Vector2:
	if motion == Vector2.ZERO:
		return from
	if is_walkable(from + motion):
		return from + motion
	for degrees in [20.0, 40.0, 60.0, 80.0]:
		for side in [1.0, -1.0]:
			var turn: float = deg_to_rad(degrees * side)
			var step := motion.rotated(turn) * cos(turn)
			if is_walkable(from + step):
				return from + step
	return from

static func is_buildable(p: Vector2, half: float) -> bool:
	prepare()
	if absf(p.x) > LIMIT.x - half or absf(p.y) > LIMIT.y - half:
		return false
	if inland(p) > -half: # lahan kota sudah penuh dan bersertifikat
		return false
	if box_distance(p) < half + 0.6 or road_distance(p) < half + 0.4 or water_distance(p) < half + 0.8 or in_yard(p, half + 0.5):
		return false
	for tree in _trees:
		if p.distance_to(tree) < half + 0.7:
			return false
	for pole in _poles:
		if p.distance_to(pole.at) < half + 0.5:
			return false
	return _far_from_doors(p, half + 1.8)

# --- Rute warga -------------------------------------------------------------------

static func graph() -> AStar2D:
	prepare()
	return _graph

static func line_clear(a: Vector2, b: Vector2) -> bool:
	var steps := maxi(1, int(a.distance_to(b) / 0.25))
	for i in steps + 1:
		if not is_walkable(a.lerp(b, float(i) / steps)):
			return false
	return true

# Titik jalan terdekat yang bisa dicapai lurus tanpa menabrak.
static func join(p: Vector2) -> int:
	var order := []
	for id in graph().get_point_ids():
		var d := p.distance_to(_graph.get_point_position(id))
		if d < 30.0:
			order.append([d, id])
	order.sort_custom(func(a, b): return a[0] < b[0])
	for entry in order:
		if line_clear(p, _graph.get_point_position(entry[1])):
			return entry[1]
	# Pintu yang menghadap embung atau sungai: cari titik jalan yang bisa dicapai dengan memutar.
	for entry in order.slice(0, 6):
		if not _around(p, _graph.get_point_position(entry[1])).is_empty():
			return entry[1]
	return order[0][1] if not order.is_empty() else _graph.get_closest_point(p)

static func walk(from: Vector2, to: Vector2) -> Array:
	if from.distance_to(to) < 12.0 and line_clear(from, to):
		return [to]
	var line := graph().get_point_path(join(from), join(to))
	var result := []
	for i in line.size():
		var way := line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]
		# Di jalan besar orang berjalan di trotoar kiri, bukan di tengah jalan.
		var wide := road_half(line[i])
		var p := line[i]
		if wide > 1.8 and way != Vector2.ZERO and i > 0 and i < line.size() - 1:
			var kerb: Vector2 = line[i] - way.orthogonal().normalized() * (wide + (1.2 if in_city(line[i]) else -0.7))
			if is_walkable(kerb) and (result.is_empty() or line_clear(result[-1], kerb)):
				p = kerb
		if result.is_empty() or line_clear(result[-1], p):
			result.append(p)
		elif p != line[i]:
			result.append(line[i])
		else:
			result.append(line[i - 1])
			result.append(line[i])
	result.append(to)
	# Kaki yang terhalang (misalnya tepi embung) diganti jalan memutar.
	var whole := []
	var at := from
	for p in result:
		if not line_clear(at, p):
			whole.append_array(_around(at, p))
		whole.append(p)
		at = p
	return whole

# Jalan memutar setapak demi setapak di kisi 0,7 m; kosong bila memang tidak ada.
static func _around(a: Vector2, b: Vector2) -> Array:
	var key := "%s %s %s" % [city_id, a.round(), b.round()]
	if _detours.has(key):
		return _detours[key]
	var cell := 0.7
	var area := Rect2(a, Vector2.ZERO).expand(b).grow(9.0)
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0, 0, int(area.size.x / cell) + 1, int(area.size.y / cell) + 1)
	grid.cell_size = Vector2.ONE * cell
	grid.offset = area.position
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in grid.region.size.x:
		for y in grid.region.size.y:
			grid.set_point_solid(Vector2i(x, y), not is_walkable(area.position + Vector2(x, y) * cell))
	var ends := []
	for p in [a, b]:
		var best := Vector2i(-1, -1)
		var near := INF
		var home := Vector2i(((p - area.position) / cell).round())
		for x in range(-3, 4):
			for y in range(-3, 4):
				var id := home + Vector2i(x, y)
				if grid.is_in_boundsv(id) and not grid.is_point_solid(id):
					var q := area.position + Vector2(id) * cell
					if q.distance_to(p) < near and line_clear(p, q):
						near = q.distance_to(p)
						best = id
		ends.append(best)
	var found := []
	if ends[0].x >= 0 and ends[1].x >= 0:
		var last := a
		var path := grid.get_point_path(ends[0], ends[1])
		for i in path.size(): # luruskan: simpan hanya belokan yang perlu
			if i == path.size() - 1 or not line_clear(last, path[i + 1]):
				found.append(path[i])
				last = path[i]
	_detours[key] = found
	return found

static func road_half(p: Vector2) -> float:
	var best := 99.0
	var half := 1.5
	for entry in _segments.get(Vector2i((p / CELL).floor()), []):
		var d: float = p.distance_to(Geometry2D.get_closest_point_to_segment(p, entry[0], entry[1]))
		if d < best:
			best = d
			half = ROADS[entry[2]].w * 0.5
	return half
