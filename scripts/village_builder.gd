extends RefCounted
class_name KLVillageBuilder

# Bentuk statis desa dan kota. Tiap bangunan digambar menghadap +Z lalu diputar mengikuti jalannya.
const WOOD := Color("#7a5236")
const CREAM := Color("#efe3c8")
const TILE := Color("#b5583c")
const GLASS := Color("#8fb3bc")
const STONE := Color("#b9b2a3")
const STEEL := Color("#8b9196")
const LEAF: Array[Color] = [Color("#c9d9a8"), Color("#e2ebc0"), Color("#b4cf98")]
const ROOFS: Array[Color] = [Color("#b5583c"), Color("#9c4a34"), Color("#8a5a44"), Color("#c06a48"), Color("#7a4a40")]
const WALLS: Array[Color] = [Color("#efe6d2"), Color("#dfe8d6"), Color("#f2d9a8"), Color("#cfe0e2"), Color("#ecc9b2"), Color("#f4f1e8"), Color("#d8d2b8"), Color("#bcd6c6")]
const TOWN: Array[Color] = [Color("#e9e2d2"), Color("#d9cdb6"), Color("#c9d3d6"), Color("#e6d2b8"), Color("#cfc8bd"), Color("#dcb9a0"), Color("#b9c8b6"), Color("#f0ece2")]
const PAINTS: Array[Color] = [Color("#c8302a"), Color("#e9e9e6"), Color("#20242a"), Color("#8e979d"), Color("#2b5f9e"), Color("#d8d2c4"), Color("#6b1f24"), Color("#3f6b52")]
# Nomor papan nama di papan.png untuk tiap tempat.
const SIGNS := {"Warung Makan": 0, "Pasar Desa": 1, "Balai Desa": 2, "Bengkel": 3, "Agen Ekspedisi": 4, "Penggilingan": 5, "Sekolah": 6, "Mal Sukaraja": 7, "Warungku": 8, "Masjid": 9}

# Diisi saat membangun: sumber cahaya malam {at, color} dan kabel listrik (pasangan titik).
static var lights: Array[Dictionary] = []
static var wires := PackedVector3Array()

static func v3(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x, y, p.y)

static func sign_cell(i: int) -> Rect2:
	return Rect2((i % 4) * 512 + 1, (i / 4) * 128 + 1, 510, 126)

static func shop_cell(i: int) -> Rect2:
	return Rect2((i % 8) * 256 + 1, 1025 + (i / 8) * 256, 254, 254)

static func board_cell(i: int) -> Rect2:
	return Rect2((i % 4) * 512 + 1, 1537 + (i / 4) * 256, 510, 254)

static func _light(k: KLMeshKit, at: Vector3, color := Color("#ffc98a")) -> void:
	lights.append({"at": k.frame * at, "color": color})

static func build_static(k: KLMeshKit) -> void:
	for step in steps(k):
		step.call()

## Pekerjaan membangun kota dipotong kecil-kecil supaya layar tetap bergerak. Panggil sesudah KLMap.prepare().
static func steps(k: KLMeshKit) -> Array[Callable]:
	lights.clear()
	wires.clear()
	var list: Array[Callable] = []
	for r in KLMap.ROADS.size():
		list.append(_street.bind(k, r))
	list.append_array([_crossings.bind(k), _bridges.bind(k), _viaduct.bind(k)])
	for place in KLMap.PLACES:
		list.append(_place.bind(k, place))
	list.append(func() -> void:
		for i in KLMap.HOMES.size():
			var home: Dictionary = KLMap.HOMES[i]
			k.place(home.at, home.yaw)
			village_house(k, home.size, i * 3 + 1))
	for from in range(0, KLMap.lots().size(), 10):
		list.append(_lots.bind(k, from, from + 10))
	list.append(func() -> void:
		k.place(KLMap.FIELD.at, KLMap.FIELD.yaw)
		_football(k)
		k.place(KLMap.COURT.at, KLMap.COURT.yaw)
		_volley(k))
	list.append_array([_paddies.bind(k), _poles.bind(k), _street_life.bind(k), _billboards.bind(k)])
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for from in range(0, KLMap.trees().size(), 10):
		list.append(_trees.bind(k, rng, from, from + 10))
	for from in range(0, 420, 105):
		list.append(_bushes.bind(k, rng, from, from + 105))
	list.append(_riverside.bind(k, rng))
	list.append(func() -> void: k.origin = Vector3.ZERO)
	return list

static func _place(k: KLMeshKit, place: String) -> void:
	var data: Dictionary = KLMap.PLACES[place]
	k.place(data.at, data.yaw)
	match place:
		"Warung Makan": _food_stall(k)
		"Pasar Desa": _market(k)
		"Balai Desa": _hall(k)
		"Bengkel": _workshop(k)
		"Agen Ekspedisi": _courier(k)
		"Penggilingan": _mill(k)
		"Kandang": _barn(k)
		"Masjid": _mosque(k)
		"Sekolah": _school(k)
		"Embung": _pond(k)
		"Mal Sukaraja": _mall(k)
		"Alun-alun": _square(k)

static func _lots(k: KLMeshKit, from: int, to: int) -> void:
	var lots := KLMap.lots()
	for i in range(from, mini(to, lots.size())):
		var lot: Dictionary = lots[i]
		k.place(lot.at, lot.yaw)
		match lot.kind:
			"ruko": ruko(k, lot.size, lot.seed)
			"office": office(k, lot.size, lot.seed)
			"tower": tower(k, lot.size, lot.seed)
			_: village_house(k, lot.size, lot.seed, lot.city)

# --- Jalan: trotoar, kanstin hitam-putih, marka, median -----------------------------

static func _street(k: KLMeshKit, r: int) -> void:
	k.origin = Vector3.ZERO
	var black := Color("#2a2b2c")
	var white := Color("#e8e6dd")
	var paths := KLMap.paths()
	var road: Dictionary = KLMap.ROADS[r]
	if road.kind != "asphalt":
		return
	var length := KLMap._length(paths[r])
	var half: float = road.w * 0.5
	var last: Array = KLMap._along(paths[r], 0.0)
	var s := 0.0
	var n := 0
	while s < length:
		s = minf(length, s + 1.0)
		n += 1
		var now: Array = KLMap._along(paths[r], s)
		var a: Vector2 = last[0]
		var b: Vector2 = now[0]
		var na: Vector2 = last[1].orthogonal()
		var nb: Vector2 = now[1].orthogonal()
		last = now
		var clear := KLMap._off_others((a + b) * 0.5, 0.6, r)
		var on_river := KLMap.river_distance(b) < KLMap.RIVER_HALF + 1.5
		var lift := 0.14 if on_river else 0.012
		if clear:
			# Marka: putus-putus putih, garis kuning ganda di jalan besar, garis tepi.
			if road.w > 12.0:
				for side in [-1.0, 1.0]:
					_stripe(k, a, b, na, nb, side * 1.75, 0.07, Color("#d9a92c"), lift)
					if n % 6 < 3:
						_stripe(k, a, b, na, nb, side * 4.9, 0.07, white, lift)
			elif road.w > 5.0:
				if n % 5 < 2:
					_stripe(k, a, b, na, nb, 0.0, 0.07, white, lift)
				for side in [-1.0, 1.0]:
					_stripe(k, a, b, na, nb, side * (half - 0.35), 0.05, white if road.side > 0.0 else Color("#cfc9b4"), lift)
		for side in [-1.0, 1.0]:
			if road.side <= 0.0:
				continue
			var mid: Vector2 = (a + b) * 0.5 + na * side * (half + 0.4)
			var far: Vector2 = (a + b) * 0.5 + na * side * (half + road.side)
			var tone := black if (n / 2) % 2 == 0 else white
			if not KLMap._clear_of_roads(mid, 0.0, r) or KLMap.river_distance(mid) < KLMap.RIVER_HALF + 0.6:
				continue
			var p := [a + na * side * half, b + nb * side * half, a + na * side * (half + 0.22), b + nb * side * (half + 0.22), a + na * side * (half + road.side), b + nb * side * (half + road.side)]
			if side > 0.0: # urutan titik menentukan sisi depan
				p = [p[1], p[0], p[3], p[2], p[5], p[4]]
			k.quad(v3(p[1], 0.15), v3(p[0], 0.15), v3(p[0], 0.0), v3(p[1], 0.0), tone, "concrete")
			k.quad(v3(p[3], 0.15), v3(p[2], 0.15), v3(p[0], 0.15), v3(p[1], 0.15), tone, "concrete")
			if KLMap._clear_of_roads(far, 0.0, r):
				var warm := Color("#c9a08c") if r % 2 == 0 else Color("#bdb6ab")
				k.quad(v3(p[5], 0.14), v3(p[4], 0.14), v3(p[2], 0.14), v3(p[3], 0.14), warm, "paving", Rect2(s, 0, 1.0, road.side))
				k.quad(v3(p[4], 0.14), v3(p[5], 0.14), v3(p[5], -0.02), v3(p[4], -0.02), STONE, "concrete")
		if road.w > 12.0 and clear and KLMap._off_others(b, 2.5, r) and KLMap.inland(b) > 13.0:
			for side in [-1.0, 1.0]:
				var e := [a + na * side * 1.2, b + nb * side * 1.2]
				if side > 0.0:
					e.reverse()
				k.quad(v3(e[0], 0.22), v3(e[1], 0.22), v3(e[1], 0.0), v3(e[0], 0.0), black if (n / 2) % 2 == 0 else white, "concrete")
			k.quad(v3(a + na * 1.2, 0.22), v3(b + nb * 1.2, 0.22), v3(b - nb * 1.2, 0.22), v3(a - na * 1.2, 0.22), Color("#8c8a72"), "concrete")

static func _stripe(k: KLMeshKit, a: Vector2, b: Vector2, na: Vector2, nb: Vector2, off: float, half: float, color: Color, y: float) -> void:
	k.quad(v3(a + na * (off + half), y), v3(b + nb * (off + half), y), v3(b + nb * (off - half), y), v3(a + na * (off - half), y), color, "concrete")

# Zebra cross di mulut persimpangan kota, lengkap dengan lampu lalu lintas.
static func _crossings(k: KLMeshKit) -> void:
	var paths := KLMap.paths()
	for r in KLMap.ROADS.size():
		var road: Dictionary = KLMap.ROADS[r]
		if road.side <= 0.0:
			continue
		var length := KLMap._length(paths[r])
		var before := false
		var s := 1.0
		while s < length:
			var here: Array = KLMap._along(paths[r], s)
			var clear := KLMap._off_others(here[0], 3.4, r) # sudah melewati badan jalan lain
			if clear != before and s > 1.5:
				var x: float = -road.w * 0.5 + 0.7
				while x < road.w * 0.5 - 0.4:
					if road.w < 12.0 or absf(x + 0.3) > 1.6:
						var way: Vector2 = here[1]
						var side := way.orthogonal()
						var c: Vector2 = here[0]
						k.quad(v3(c - way * 1.3 + side * (x + 0.55), 0.016), v3(c + way * 1.3 + side * (x + 0.55), 0.016), v3(c + way * 1.3 + side * x, 0.016), v3(c - way * 1.3 + side * x, 0.016), Color("#e6e4da"), "concrete")
					x += 1.05
				var foot: Vector2 = here[0] + here[1].orthogonal() * (road.w * 0.5 + 0.5)
				if KLMap.box_distance(foot) > 0.5 and KLMap._clear_of_roads(foot, 0.3, r):
					k.place(foot, rad_to_deg(atan2(here[1].x, here[1].y)) + (180.0 if clear else 0.0))
					k.pole(Vector3(0, 1.9, 0), 0.06, 3.8, Color("#3a3f42"))
					k.box(Vector3(0, 3.3, 0.12), Vector3(0.32, 0.92, 0.2), Color("#1b1d1f"))
					for i in 3:
						k.ball(Vector3(0, 3.6 - i * 0.29, 0.21), 0.1, [Color("#7a1712"), Color("#7a5a10"), Color("#2fe07a")][i], "glow" if i == 2 else "solid")
					k.origin = Vector3.ZERO
				s += 3.0
			before = clear
			s += 1.0

static func _bridges(k: KLMeshKit) -> void:
	var paths := KLMap.paths()
	for r in KLMap.ROADS.size():
		var road: Dictionary = KLMap.ROADS[r]
		var length := KLMap._length(paths[r])
		var half: float = road.w * 0.5
		var s := 0.0
		while s < length:
			var here: Array = KLMap._along(paths[r], s)
			if KLMap.river_distance(here[0]) < KLMap.RIVER_HALF + 1.6:
				k.place(here[0], rad_to_deg(atan2(here[1].x, here[1].y)))
				k.box(Vector3(0, -0.14, 0), Vector3(half * 2 + 0.6, 0.5, 1.12), Color("#6b6d70") if road.kind == "asphalt" else Color("#a08a70"), Vector3.ZERO, "concrete")
				for side in [-1.0, 1.0]:
					k.box(Vector3(side * (half + 0.2), 0.55, 0), Vector3(0.16, 0.9, 0.16), Color("#e6e2d6"), Vector3.ZERO, "concrete")
					for y in [0.55, 0.98]:
						k.box(Vector3(side * (half + 0.2), y, 0), Vector3(0.1, 0.1, 1.06), Color("#c8402f") if y > 0.9 else Color("#e6e2d6"), Vector3.ZERO, "concrete")
				if int(s) % 4 == 0:
					for side in [-0.7, 0.7]:
						k.pole(Vector3(side * half, -1.2, 0), 0.32, 2.0, STONE, Vector3.ZERO, "concrete")
			s += 1.0
	k.origin = Vector3.ZERO

# Rel layang: di atas median Jalan Merdeka di Sukaraja, mengikuti jalur aslinya di Jakarta.
static func _viaduct(k: KLMeshKit) -> void:
	var path := KLMap.rail()
	if path.is_empty():
		return
	var length := KLMap._length(path)
	var gray := Color("#a9a8a2")
	var median := 1 if KLMap.city_id == KLKota.AWAL else -1
	var s := 20.0 if median == 1 else 0.0
	var since := 8.0
	while s < length:
		var here: Array = KLMap._along(path, s)
		k.place(here[0], rad_to_deg(atan2(here[1].x, here[1].y)))
		k.box(Vector3(0, 8.9, 0), Vector3(8.6, 0.55, 4.12), gray, Vector3.ZERO, "concrete")
		k.box(Vector3(0, 8.3, 0), Vector3(4.2, 0.9, 4.12), gray.darkened(0.1), Vector3.ZERO, "concrete")
		for side in [-1.0, 1.0]:
			k.box(Vector3(side * 4.2, 9.7, 0), Vector3(0.2, 1.1, 4.12), gray.lightened(0.15), Vector3.ZERO, "concrete")
			for x in [1.3, 2.7]:
				k.box(Vector3(side * x, 9.25, 0), Vector3(0.1, 0.16, 4.12), Color("#6a5f58"))
		if since >= 16.0 and KLMap._off_others(here[0], 1.8, median) and KLMap.river_distance(here[0]) > KLMap.RIVER_HALF + 1.5:
			since = 0.0
			k.pole(Vector3(0, 4.0, 0), 0.85, 8.0, gray, Vector3.ZERO, "concrete")
			k.box(Vector3(0, 7.7, 0), Vector3(5.6, 0.7, 1.7), gray, Vector3.ZERO, "concrete")
			k.box(Vector3(0, 0.7, 0), Vector3(1.9, 0.9, 1.9), Color("#d9a92c"), Vector3.ZERO, "concrete")
		s += 4.0
		since += 4.0
	k.origin = Vector3.ZERO

# --- Bagian bangunan ---------------------------------------------------------------

static func window(k: KLMeshKit, at: Vector3, side := false) -> void:
	var frame := Vector3(0.08, 1.0, 1.15) if side else Vector3(1.15, 1.0, 0.08)
	var pane := Vector3(0.12, 0.78, 0.92) if side else Vector3(0.92, 0.78, 0.12)
	k.box(at, frame, Color("#f7f1e0"))
	k.box(at, pane, GLASS, Vector3.ZERO, "window")
	k.box(at, Vector3(0.15, 0.8, 0.06) if side else Vector3(0.06, 0.8, 0.15), Color("#f7f1e0"))

# Jendela berkusen dengan kaca dari atlas; wall = arah dinding dalam derajat.
static func pane(k: KLMeshKit, at: Vector3, size: Vector2, cell := 9, yaw := 0.0, frame_color := Color("#f2ede0"), lit := false) -> void:
	var keep := k.frame
	k.frame = keep * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)
	k.box(Vector3(0, 0, 0.02), Vector3(size.x + 0.16, size.y + 0.16, 0.08), frame_color)
	k.sign(Vector3(0, 0, 0.066), size, shop_cell(cell), Color.WHITE, "neon" if lit else "sign")
	k.box(Vector3(0, 0, 0.07), Vector3(0.05, size.y, 0.04), frame_color)
	k.box(Vector3(0, -size.y * 0.5 - 0.1, 0.09), Vector3(size.x + 0.3, 0.07, 0.18), frame_color.darkened(0.1), Vector3.ZERO, "concrete")
	k.frame = keep

static func _door(k: KLMeshKit, at: Vector3, color := Color("#8a5a38"), width := 0.95) -> void:
	k.box(at + Vector3(0, 1.08, 0.02), Vector3(width + 0.2, 2.2, 0.1), Color("#f2ede0"))
	k.box(at + Vector3(0, 1.03, 0.06), Vector3(width, 2.06, 0.08), color, Vector3.ZERO, "wood")
	k.ball(at + Vector3(width * 0.36, 1.0, 0.13), 0.045, Color("#d8b860"))

# Atap limasan: empat bidang miring, plafon putih di bawah tritisan.
static func hip(k: KLMeshKit, y: float, w: float, d: float, rise: float, color: Color, on := "roof") -> void:
	var x := w * 0.5
	var z := d * 0.5
	var r := maxf(0.2, x - z * 0.95)
	var top := y + rise
	k.quad(Vector3(-r, top, 0), Vector3(r, top, 0), Vector3(x, y, z), Vector3(-x, y, z), color, on)
	k.quad(Vector3(r, top, 0), Vector3(-r, top, 0), Vector3(-x, y, -z), Vector3(x, y, -z), color.darkened(0.04), on)
	k.quad(Vector3(r, top, 0), Vector3(r, top, 0), Vector3(x, y, -z), Vector3(x, y, z), color.darkened(0.02), on, Rect2(0, 0, d, z * 1.2))
	k.quad(Vector3(-r, top, 0), Vector3(-r, top, 0), Vector3(-x, y, z), Vector3(-x, y, -z), color.darkened(0.02), on, Rect2(0, 0, d, z * 1.2))
	k.box(Vector3(0, y - 0.06, 0), Vector3(w - 0.04, 0.12, d - 0.04), Color("#e8e2d2"))
	k.rod(Vector3(-r, top + 0.03, 0), Vector3(r, top + 0.03, 0), 0.1, color.darkened(0.2))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			k.rod(Vector3(sx * r, top + 0.02, 0), Vector3(sx * x, y + 0.03, sz * z), 0.08, color.darkened(0.2))

static func gable(k: KLMeshKit, y: float, w: float, d: float, rise: float, color: Color, wall: Color, on := "roof", wall_on := "wall") -> void:
	var z := d * 0.5
	var slope := atan2(rise, z)
	var run := z / cos(slope)
	for side in [-1.0, 1.0]:
		k.box(Vector3(0, y + rise * 0.5 + 0.02, side * z * 0.5), Vector3(w, 0.1, run + 0.06), color, Vector3(rad_to_deg(slope) * side, 0, 0), on)
		for x in [-w * 0.5, w * 0.5]:
			k.box(Vector3(x, y + rise * 0.5 - 0.02, side * z * 0.5), Vector3(0.08, 0.24, run + 0.08), Color("#efe8d8"), Vector3(rad_to_deg(slope) * side, 0, 0))
	k.rod(Vector3(-w * 0.5, y + rise + 0.05, 0), Vector3(w * 0.5, y + rise + 0.05, 0), 0.1, color.darkened(0.2))
	k.add("prism", Vector3(0, y + rise * 0.5 - 0.04, 0), Vector3(d - 0.9, rise * (d - 0.9) / d, w - 1.0), wall, Vector3(0, 90, 0), wall_on)

# Rumah umum (juga dipakai rumah pemain dan bangunan kecil).
static func house(k: KLMeshKit, size: Vector2, height: float, wall: Color, roof_color: Color, planks := false, hipped := false) -> void:
	var w := size.x
	var d := size.y
	var skin := "wood" if planks else "wall"
	var porch := minf(1.7, d * 0.26)
	var deep := d - porch
	k.box(Vector3(0, 0.12, 0), Vector3(w + 0.3, 0.24, d + 0.3), Color("#a9a294"), Vector3.ZERO, "concrete")
	k.box(Vector3(0, 0.245, d * 0.5 - porch * 0.5), Vector3(w, 0.03, porch), Color("#b5654a"), Vector3.ZERO, "paving")
	k.box(Vector3(0, 0.06, d * 0.5 + 0.4), Vector3(1.6, 0.12, 0.5), Color("#a9a294"), Vector3.ZERO, "concrete")
	k.box(Vector3(0, 0.24 + height * 0.5, -porch * 0.5), Vector3(w, height, deep), wall, Vector3.ZERO, skin)
	var front := d * 0.5 - porch
	if not planks:
		k.box(Vector3(0, 0.62, front + 0.02), Vector3(w + 0.02, 0.76, 0.06), wall.darkened(0.35), Vector3.ZERO, "concrete")
	_door(k, Vector3(0, 0.24, front))
	for x in [-w * 0.31, w * 0.31]:
		pane(k, Vector3(x, 1.65, front), Vector2(minf(1.5, w * 0.2), 1.15), 9, 0.0, WOOD if planks else Color("#f2ede0"), x > 0)
	for z in [-0.2, 0.2]:
		pane(k, Vector3(w * 0.5, 1.7, -porch * 0.5 + z * deep), Vector2(0.9, 1.0), 9, 90.0)
		pane(k, Vector3(-w * 0.5, 1.7, -porch * 0.5 + z * deep), Vector2(0.9, 1.0), 10, -90.0)
	pane(k, Vector3(0, 1.8, -d * 0.5), Vector2(0.9, 0.8), 11, 180.0)
	for x in [-w * 0.5 + 0.15, -w * 0.17, w * 0.17, w * 0.5 - 0.15]:
		k.box(Vector3(x, 0.24 + height * 0.5, d * 0.5 - 0.12), Vector3(0.17, height, 0.17), WOOD if planks else Color("#f4efe2"), Vector3.ZERO, "wood" if planks else "concrete")
	if hipped:
		hip(k, 0.24 + height, w + 1.3, d + 1.3, minf(2.4, d * 0.32), roof_color)
	else:
		gable(k, 0.24 + height, w + 1.1, d + 1.3, minf(2.2, d * 0.30), roof_color, wall.lightened(0.05), "roof", skin)
	k.ball(Vector3(0.9, 2.45, front + 0.12), 0.09, Color("#fff0c4"), "glow")
	_light(k, Vector3(0.9, 2.4, d * 0.5 + 0.6))

static func village_house(k: KLMeshKit, size: Vector2, seed: int, city := false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var planks := not city and seed % 5 == 0
	var wall: Color = Color("#b98f62") if planks else WALLS[seed % WALLS.size()]
	house(k, size, rng.randf_range(2.7, 3.1), wall, ROOFS[(seed / 7) % ROOFS.size()], planks, seed % 3 != 0)
	var x := size.x * 0.5
	var z := size.y * 0.5
	if city:
		return
	# Isi halaman: pagar, pot, jemuran, motor, drum air, kandang ayam.
	if seed % 2 == 0:
		_fence(k, Vector3(-x - 0.6, 0, z + 1.9), Vector3(-0.9, 0, z + 1.9), seed)
		_fence(k, Vector3(0.9, 0, z + 1.9), Vector3(x + 0.6, 0, z + 1.9), seed)
	for i in 3:
		_pot(k, Vector3(-x + 0.5 + i * 0.55, 0.24, z - 0.25), i + seed)
	if seed % 3 == 0:
		_clothesline(k, Vector3(x + 1.4, 0, -z * 0.4), seed)
	if seed % 4 == 1:
		k.model("motorcycle", Vector3(x - 0.9, 0.26, z - 0.9), 60, PAINTS[seed % PAINTS.size()])
	if seed % 3 == 1:
		k.pole(Vector3(-x - 0.6, 0.5, -z * 0.5), 0.4, 1.0, Color("#2f6f9e"))
		k.pole(Vector3(-x - 0.6, 0.98, -z * 0.5), 0.36, 0.05, Color("#22333c"), Vector3.ZERO, "shiny")
	if seed % 4 == 2:
		_bench(k, Vector3(x * 0.55, 0.24, z - 0.7))
	banana(k, Vector3(-x - 1.4, 0, -z - 0.6), 1.0)

static func _fence(k: KLMeshKit, from: Vector3, to: Vector3, seed := 0) -> void:
	var d := to - from
	if seed % 4 == 0: # pagar tembok rendah
		k.box((from + to) * 0.5 + Vector3(0, 0.4, 0), Vector3(d.length(), 0.8, 0.14), WALLS[seed % WALLS.size()], Vector3.ZERO, "wall")
		k.box((from + to) * 0.5 + Vector3(0, 0.83, 0), Vector3(d.length() + 0.1, 0.08, 0.24), Color("#a9a294"), Vector3.ZERO, "concrete")
		return
	var bamboo := Color("#c2a468") if seed % 4 == 2 else Color("#e6e0d0")
	for i in maxi(2, int(d.length() / 0.3)) + 1:
		k.box(from + d * i / maxf(1, int(d.length() / 0.3)) + Vector3(0, 0.42 + (i % 2) * 0.03, 0), Vector3(0.09, 0.84, 0.04), bamboo, Vector3.ZERO, "wood")
	for y in [0.25, 0.65]:
		k.box((from + to) * 0.5 + Vector3(0, y, -0.03), Vector3(d.length(), 0.06, 0.04), bamboo.darkened(0.15), Vector3.ZERO, "wood")

static func fence(k: KLMeshKit, from: Vector3, to: Vector3) -> void:
	_fence(k, from, to, 1)

static func _pot(k: KLMeshKit, at: Vector3, seed: int) -> void:
	k.add("cylinder", at + Vector3(0, 0.14, 0), Vector3(0.16, 0.28, 0.16), [Color("#b5674a"), Color("#e9e6df"), Color("#3a3f42")][seed % 3], Vector3.ZERO, "concrete")
	bush(k, at + Vector3(0, 0.22, 0), 0.42, seed % 2 == 0, seed)

static func _clothesline(k: KLMeshKit, at: Vector3, seed: int) -> void:
	for z in [-1.3, 1.3]:
		k.pole(at + Vector3(0, 0.9, z), 0.03, 1.8, Color("#b9a070"))
	k.rod(at + Vector3(0, 1.75, -1.3), at + Vector3(0, 1.75, 1.3), 0.008, Color("#dddddd"))
	for i in 5:
		k.box(at + Vector3(0, 1.42, -1.0 + i * 0.5), Vector3(0.02, 0.62, 0.38), PAINTS[(seed + i * 3) % PAINTS.size()].lightened(0.2), Vector3.ZERO, "fabric")

static func _awning(k: KLMeshKit, y: float, z: float, width: float, a: Color, b: Color, depth := 1.5) -> void:
	var strips := maxi(2, int(width / 0.5))
	for i in strips:
		var c := a if i % 2 == 0 else b
		var x := -width * 0.5 + (i + 0.5) * width / strips
		k.box(Vector3(x, y, z), Vector3(width / strips, 0.03, depth), c, Vector3(16, 0, 0), "fabric")
		k.box(Vector3(x, y - depth * 0.14 - 0.1, z + depth * 0.48), Vector3(width / strips, 0.2, 0.02), c, Vector3.ZERO, "fabric")

# --- Bangunan kota ----------------------------------------------------------------

static func ruko(k: KLMeshKit, size: Vector2, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var units := maxi(1, roundi(size.x / 4.4))
	var unit := size.x / units
	var z := size.y * 0.5
	for u in units:
		var floors := rng.randi_range(2, 4)
		var h := 3.7 + (floors - 1) * 3.1
		var x := (u + 0.5) * unit - size.x * 0.5
		var wall: Color = TOWN[rng.randi() % TOWN.size()]
		k.box(Vector3(x, h * 0.5, -0.3), Vector3(unit - 0.02, h, size.y - 0.6), wall, Vector3.ZERO, "wall")
		for side in [-1.0, 1.0]:
			k.box(Vector3(x + side * (unit * 0.5 - 0.13), h * 0.5 + 0.2, z - 0.35), Vector3(0.26, h + 0.4, 0.7), wall.lightened(0.08), Vector3.ZERO, "wall")
		k.box(Vector3(x, h + 0.35, z - 0.45), Vector3(unit, 0.7, 0.3), wall.darkened(0.12), Vector3.ZERO, "wall")
		k.box(Vector3(x, 0.08, z - 0.2), Vector3(unit, 0.16, 0.9), Color("#a7a298"), Vector3.ZERO, "paving")
		# Lantai dasar: toko buka atau pintu gulung.
		var open := rng.randf() < 0.78
		var cell: int = [0, 1, 2, 3, 4, 5, 12, 13][rng.randi() % 8] if open else rng.randi_range(6, 7)
		k.sign(Vector3(x, 1.52, z - 0.58), Vector2(unit - 0.55, 2.75), shop_cell(cell), Color.WHITE, "neon" if open else "sign")
		var number := rng.randi_range(10, 31)
		k.box(Vector3(x, 3.32, z - 0.08), Vector3(unit - 0.1, 0.98, 0.22), Color("#d8d8d4"))
		k.sign(Vector3(x, 3.32, z + 0.036), Vector2(unit - 0.16, 0.92), sign_cell(number), Color.WHITE, "neon")
		if open and rng.randf() < 0.55:
			_awning(k, 2.66, z + 0.52, unit - 0.2, PAINTS[rng.randi() % 5], CREAM, 1.3)
		if open:
			_light(k, Vector3(x, 2.4, z + 1.1), Color("#ffe2b0"))
		# Lantai atas: jendela, balkon, AC, papan tegak.
		for f in range(1, floors):
			var y := 3.7 + (f - 1) * 3.1 + 1.6
			var style := (seed + u) % 3
			if style == 0:
				pane(k, Vector3(x, y, z - 0.6), Vector2(unit - 1.1, 1.6), 8 + rng.randi() % 3, 0.0, Color("#dcd8ce"), rng.randf() < 0.4)
			else:
				for q in [-0.24, 0.24]:
					pane(k, Vector3(x + q * unit, y, z - 0.6), Vector2(1.15, 1.45), 8 + rng.randi() % 3, 0.0, Color("#f2ede0"), rng.randf() < 0.4)
			if style == 1:
				k.box(Vector3(x, y - 1.25, z - 0.1), Vector3(unit - 0.5, 0.12, 1.0), Color("#c9c3b6"), Vector3.ZERO, "concrete")
				for b in 9:
					k.box(Vector3(x - unit * 0.5 + 0.4 + b * (unit - 0.8) / 8.0, y - 0.75, z + 0.36), Vector3(0.03, 0.9, 0.03), Color("#3a3f42"))
				k.box(Vector3(x, y - 0.3, z + 0.36), Vector3(unit - 0.5, 0.05, 0.05), Color("#3a3f42"))
			if rng.randf() < 0.6:
				var ac := Vector3(x + unit * 0.27, y - 1.12, z - 0.42)
				k.box(ac, Vector3(0.8, 0.55, 0.32), Color("#e4e2da"))
				k.pole(ac + Vector3(-0.1, 0, 0.17), 0.2, 0.02, Color("#55595c"), Vector3(90, 0, 0))
		if floors > 2 and rng.randf() < 0.4:
			var paint: Color = PAINTS[rng.randi() % PAINTS.size()]
			k.box(Vector3(x - unit * 0.42, 6.0, z + 0.35), Vector3(0.14, 2.6, 0.8), paint)
			k.sign(Vector3(x - unit * 0.42 + 0.08, 6.0, z + 0.35), Vector2(0.7, 0.4), sign_cell(number), Color.WHITE, "neon")
		if rng.randf() < 0.5:
			k.pole(Vector3(x, h + 0.9, -1.0), 0.55, 1.2, Color("#e08a2c"))
			for q in [-0.4, 0.4]:
				k.box(Vector3(x + q, h + 0.2, -1.0), Vector3(0.08, 0.5, 0.9), STEEL)
		# Punggung bangunan juga terlihat dari gang.
		for f in floors:
			pane(k, Vector3(x, 1.9 + f * 3.1, -z), Vector2(1.0, 0.9), 10, 180.0)
	for side in [-1.0, 1.0]:
		if rng.randf() < 0.3:
			var board := k.frame
			k.frame = board * Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3(side * (size.x * 0.5 + 0.03), 3.6, 0))
			k.sign(Vector3.ZERO, Vector2(6.4, 3.2), board_cell(4 + rng.randi() % 4))
			k.frame = board

static func office(k: KLMeshKit, size: Vector2, seed: int) -> void:
	var floors := 5 + seed % 5
	var h := 4.2 + floors * 3.3
	var glass := [Color("#5f7f92"), Color("#4b6472"), Color("#7b8f92")][seed % 3] as Color
	k.box(Vector3(0, h * 0.5, 0), Vector3(size.x - 0.5, h, size.y - 0.5), glass, Vector3.ZERO, "window")
	for f in floors + 1:
		k.box(Vector3(0, 4.1 + f * 3.3, 0), Vector3(size.x, 1.05, size.y), TOWN[seed % TOWN.size()], Vector3.ZERO, "concrete")
	for i in 6:
		for side in [-1.0, 1.0]:
			k.box(Vector3(-size.x * 0.5 + 0.2 + i * (size.x - 0.4) / 5.0, h * 0.5, side * size.y * 0.5), Vector3(0.32, h, 0.3), TOWN[seed % TOWN.size()].lightened(0.1), Vector3.ZERO, "concrete")
			k.box(Vector3(side * size.x * 0.5, h * 0.5, -size.y * 0.5 + 0.2 + i * (size.y - 0.4) / 5.0), Vector3(0.3, h, 0.32), TOWN[seed % TOWN.size()].lightened(0.1), Vector3.ZERO, "concrete")
	for x in [-0.25, 0.25]:
		k.sign(Vector3(x * size.x, 1.7, size.y * 0.5 - 0.2), Vector2(size.x * 0.44, 3.2), shop_cell(15 if x < 0 else 14), Color.WHITE, "neon")
	k.box(Vector3(0, 3.5, size.y * 0.5 + 0.6), Vector3(5.0, 0.2, 1.7), Color("#d8d8d4"))
	k.sign(Vector3(0, h - 1.4, size.y * 0.5 + 0.18), Vector2(7.0, 1.75), sign_cell([31, 25, 21, 13][seed % 4]), Color.WHITE, "neon")
	k.box(Vector3(size.x * 0.2, h + 1.2, 0), Vector3(3.2, 2.0, 3.0), STEEL, Vector3.ZERO, "zinc")
	_light(k, Vector3(0, 3.0, size.y * 0.5 + 1.4), Color("#ffe2b0"))

static func tower(k: KLMeshKit, size: Vector2, seed: int) -> void:
	var floors := 8 + seed % 9
	var h := floors * 3.2
	var wall: Color = TOWN[seed % TOWN.size()]
	k.box(Vector3(0, h * 0.5, 0), Vector3(size.x, h, size.y), wall, Vector3.ZERO, "wall")
	for f in range(1, floors):
		for side in 4:
			var keep := k.frame
			k.frame = keep * Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3.ZERO)
			k.box(Vector3(0, f * 3.2 + 0.4, size.x * 0.5 + 0.02), Vector3(size.x * 0.82, 1.6, 0.06), Color("#55707e"), Vector3.ZERO, "window")
			k.frame = keep
	k.box(Vector3(0, h + 1.0, 0), Vector3(4, 2.0, 4), wall.darkened(0.15), Vector3.ZERO, "wall")
	k.sign(Vector3(0, 1.6, size.y * 0.5 + 0.03), Vector2(5, 3), shop_cell(15))

static func _mall(k: KLMeshKit) -> void:
	var w := 30.0
	var z := 8.5
	var h := 15.0
	var skin := Color("#ece7dc")
	k.box(Vector3(0, h * 0.5, -0.6), Vector3(w, h, 15.8), skin, Vector3.ZERO, "wall")
	# Fasad: kaca tinggi di bawah, pita batik, layar iklan besar, dan huruf merah di atas.
	for i in 7:
		var x := -12.0 + i * 4.0
		k.box(Vector3(x - 2.0, 4.2, z - 0.4), Vector3(0.5, 8.4, 0.9), Color("#f6f3ea"), Vector3.ZERO, "concrete")
		k.sign(Vector3(x, 2.1, z - 0.62), Vector2(3.5, 4.0), shop_cell([14, 3, 14, 15, 14, 12, 5][i]), Color.WHITE, "neon")
		k.box(Vector3(x, 6.4, z - 0.68), Vector3(3.5, 3.3, 0.1), GLASS.darkened(0.25), Vector3.ZERO, "window")
	k.box(Vector3(14.0, 4.2, z - 0.4), Vector3(0.5, 8.4, 0.9), Color("#f6f3ea"), Vector3.ZERO, "concrete")
	k.box(Vector3(0, 4.5, z + 0.9), Vector3(12.0, 0.35, 3.4), Color("#c8242a"))
	for x in [-5.6, 5.6]:
		k.pole(Vector3(x, 2.2, z + 2.2), 0.18, 4.4, Color("#e8e6e0"), Vector3.ZERO, "concrete")
	for i in 8:
		k.sign(Vector3(-13.1 + i * 3.75, 8.9, z + 0.02), Vector2(3.75, 1.1), Rect2(1025, 1793, 510, 150))
	k.box(Vector3(0, 11.9, z - 0.2), Vector3(16.4, 4.4, 0.7), Color("#f4f1ea"))
	k.sign(Vector3(0, 11.9, z + 0.17), Vector2(16.0, 4.0), sign_cell(7), Color.WHITE, "neon")
	for x in [-11.6, 11.6]:
		k.box(Vector3(x, 11.9, z - 0.15), Vector3(5.9, 3.2, 0.5), Color("#2a2d30"))
		k.sign(Vector3(x, 11.9, z + 0.12), Vector2(5.6, 2.8), board_cell(1 if x < 0 else 3), Color.WHITE, "neon")
	# Menara bundar di sudut.
	k.pole(Vector3(-14.2, 9.5, z - 1.4), 2.9, 19.0, Color("#d9d2c4"), Vector3.ZERO, "wall")
	for y in [6.0, 10.0, 14.0, 17.2]:
		k.pole(Vector3(-14.2, y, z - 1.4), 2.98, 1.7, GLASS.darkened(0.25), Vector3.ZERO, "window")
	k.pole(Vector3(-14.2, 19.2, z - 1.4), 3.3, 0.5, Color("#c8242a"))
	for side in [-1.0, 1.0]:
		var keep := k.frame
		k.frame = keep * Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3(side * 15.05, 0, 0))
		k.sign(Vector3(0, 9.0, 0), Vector2(11, 5.5), board_cell(5 if side < 0 else 7))
		for i in 3:
			k.sign(Vector3(-5 + i * 5, 1.7, 0), Vector2(3.6, 3.0), shop_cell(6 + i % 2))
		k.frame = keep
	for i in 6:
		_pot(k, Vector3(-13 + i * 1.3, 0, z + 1.2), i)
		_pot(k, Vector3(7 + i * 1.3, 0, z + 1.2), i)
		k.box(Vector3(-10 + i * 4, h + 0.8, -3), Vector3(2.2, 1.6, 1.8), STEEL, Vector3.ZERO, "zinc")
	for x in [-9.0, 0.0, 9.0]:
		_light(k, Vector3(x, 3.6, z + 2.6), Color("#ffe8c8"))

static func _market(k: KLMeshKit) -> void:
	k.box(Vector3(0, 0.07, 0), Vector3(17.6, 0.14, 9.6), STONE, Vector3.ZERO, "paving")
	k.box(Vector3(0, 1.9, -4.2), Vector3(17, 3.6, 0.3), Color("#e4d3a5"), Vector3.ZERO, "wall")
	for x in [-8.2, -4.1, 0.0, 4.1, 8.2]:
		for z in [-3.9, 0.0, 4.2]:
			k.pole(Vector3(x, 1.9, z), 0.1, 3.7, Color("#3f7a5c"))
	gable(k, 3.7, 18.0, 10.4, 1.9, Color("#8fa39a"), Color("#d8d2c0"), "zinc")
	k.box(Vector3(0, 3.55, 5.0), Vector3(8.6, 1.5, 0.16), Color("#1f6b3a"))
	k.sign(Vector3(0, 3.55, 5.09), Vector2(8.4, 2.1) * Vector2(1, 0.68), sign_cell(1), Color.WHITE, "neon")
	var produce := [Color("#d23b2a"), Color("#eab23f"), Color("#5f9c3f"), Color("#e9782a"), Color("#6b3f86"), Color("#c9d36a")]
	for stall in 8:
		var x := -6.2 + (stall % 4) * 4.1
		var z := 2.6 if stall < 4 else -1.9
		k.box(Vector3(x, 0.52, z), Vector3(3.0, 0.8, 1.3), Color("#8a6242"), Vector3.ZERO, "wood")
		k.box(Vector3(x, 0.98, z + 0.1), Vector3(3.0, 0.06, 1.4), Color("#7a5a3c"), Vector3(12, 0, 0), "wood")
		for crate in 4:
			var c: Color = produce[(stall + crate * 2) % 6]
			var cx := x - 1.12 + crate * 0.75
			k.box(Vector3(cx, 1.05, z + 0.1), Vector3(0.68, 0.2, 1.1), Color("#b08a58"), Vector3(12, 0, 0), "wood")
			for n in 9:
				k.ball(Vector3(cx - 0.2 + (n % 3) * 0.2, 1.2 - (n / 3) * 0.07, z - 0.2 + (n / 3) * 0.28), 0.11, c.lightened((n % 4) * 0.05))
		_awning(k, 2.7, z + 0.7, 3.4, PAINTS[(stall * 2) % 5], CREAM, 1.6)
		k.ball(Vector3(x, 2.35, z), 0.09, Color("#fff0c4"), "glow")
	_light(k, Vector3(-4, 2.8, 5.4))
	_light(k, Vector3(4, 2.8, 5.4))

# --- Bangunan desa ------------------------------------------------------------------

static func _food_stall(k: KLMeshKit) -> void:
	house(k, Vector2(9.0, 6.6), 2.9, Color("#e8b478"), TILE)
	_board(k, 0, Vector3(0, 3.35, 3.75), Vector2(6.4, 1.3))
	_awning(k, 2.62, 3.6, 8.6, Color("#c8321f"), CREAM, 1.6)
	k.sign(Vector3(-2.75, 1.45, 1.75), Vector2(2.3, 2.1), shop_cell(4), Color.WHITE, "neon")
	for x in [-2.9, 2.9]:
		_table_set(k, Vector3(x, 0.24, 2.6))
	_stools(k, Vector3(4.6, 0, 4.4))

static func _board(k: KLMeshKit, number: int, at: Vector3, size: Vector2, on := "neon") -> void:
	k.box(at, Vector3(size.x + 0.14, size.y + 0.14, 0.1), Color("#d8d8d4"))
	k.sign(at + Vector3(0, 0, 0.056), size, sign_cell(number), Color.WHITE, on)

static func _table_set(k: KLMeshKit, at: Vector3) -> void:
	k.box(at + Vector3(0, 0.72, 0), Vector3(1.5, 0.05, 0.7), Color("#c98a4b"), Vector3.ZERO, "wood")
	for x in [-0.65, 0.65]:
		k.box(at + Vector3(x, 0.36, 0), Vector3(0.07, 0.7, 0.55), WOOD)
	for x in [-0.4, 0.4]:
		for z in [-0.6, 0.6]:
			_stool(k, at + Vector3(x, 0, z), Color("#d23b2a") if z > 0 else Color("#2d6fc4"))
	k.pole(at + Vector3(0.2, 0.83, 0), 0.04, 0.18, Color("#b5301f"))
	k.pole(at + Vector3(0.32, 0.81, 0.05), 0.045, 0.14, Color("#e9e6df"))

static func _stool(k: KLMeshKit, at: Vector3, color: Color) -> void:
	k.add("cylinder", at + Vector3(0, 0.42, 0), Vector3(0.17, 0.05, 0.17), color)
	for i in 4:
		var a := i * PI * 0.5 + 0.78
		k.rod(at + Vector3(cos(a) * 0.12, 0.41, sin(a) * 0.12), at + Vector3(cos(a) * 0.19, 0, sin(a) * 0.19), 0.025, color.darkened(0.1), "", "box")

static func _stools(k: KLMeshKit, at: Vector3) -> void:
	for i in 3:
		_stool(k, at + Vector3(i * 0.55, 0, (i % 2) * 0.4), [Color("#d23b2a"), Color("#2d6fc4"), Color("#2f9a55")][i])

static func _hall(k: KLMeshKit) -> void:
	house(k, Vector2(11.0, 7.0), 3.4, Color("#f4efe0"), Color("#9c4a34"), false, true)
	# Pendapa kecil di depan pintu.
	for x in [-2.2, 2.2]:
		k.box(Vector3(x, 1.9, 4.1), Vector3(0.36, 3.6, 0.36), Color("#f7f3e6"), Vector3.ZERO, "concrete")
	k.add("prism", Vector3(0, 4.35, 3.6), Vector3(5.6, 1.5, 1.6), Color("#f4efe0"), Vector3.ZERO, "wall")
	_board(k, 2, Vector3(0, 3.55, 4.32), Vector2(4.9, 0.95))
	_flag(k, Vector3(5.6, 0, 5.4))

static func _flag(k: KLMeshKit, at: Vector3) -> void:
	k.box(at + Vector3(0, 0.2, 0), Vector3(1.0, 0.4, 1.0), Color("#e8e4d8"), Vector3.ZERO, "concrete")
	k.pole(at + Vector3(0, 3.4, 0), 0.05, 6.4, Color("#e8e8e8"), Vector3.ZERO, "shiny")
	k.box(at + Vector3(0.75, 6.25, 0), Vector3(1.4, 0.46, 0.03), Color("#d3161c"), Vector3.ZERO, "fabric")
	k.box(at + Vector3(0.75, 5.79, 0), Vector3(1.4, 0.46, 0.03), Color("#ffffff"), Vector3.ZERO, "fabric")

static func _workshop(k: KLMeshKit) -> void:
	k.box(Vector3(0, 0.07, 0), Vector3(10.4, 0.14, 8.4), Color("#8b8c88"), Vector3.ZERO, "concrete")
	k.box(Vector3(0, 2.2, -1.6), Vector3(10.0, 4.2, 4.8), Color("#b9c8cf"), Vector3.ZERO, "wall")
	k.box(Vector3(0, 4.4, 0.2), Vector3(10.6, 0.16, 8.6), Color("#7f8f96"), Vector3(4, 0, 0), "zinc")
	for x in [-4.8, 4.8]:
		k.pole(Vector3(x, 2.1, 3.9), 0.09, 4.0, Color("#39474f"))
	k.sign(Vector3(-2.4, 1.6, 0.82), Vector2(4.6, 3.0), shop_cell(2), Color.WHITE, "neon")
	k.sign(Vector3(2.7, 1.6, 0.82), Vector2(4.0, 3.0), shop_cell(6))
	_board(k, 3, Vector3(0, 3.75, 4.35), Vector2(8.0, 1.5))
	for stack in 3:
		for i in 4:
			k.add("cylinder", Vector3(4.2 - stack * 0.72, 0.24 + i * 0.2, 1.4), Vector3(0.33, 0.19, 0.33), Color("#1d1e20"))
	k.box(Vector3(-3.9, 0.6, 1.5), Vector3(1.4, 0.9, 0.6), Color("#c0563b"), Vector3.ZERO, "paint")
	k.model("motorcycle", Vector3(-1.4, 0.14, 2.6), 70, Color("#2b5f9e"))
	k.model("motorcycle", Vector3(1.2, 0.14, 2.4), 110, Color("#c8302a"))
	_light(k, Vector3(0, 3.0, 3.4), Color("#ffe2b0"))

static func _courier(k: KLMeshKit) -> void:
	k.box(Vector3(0, 2.6, -0.4), Vector3(9.0, 5.2, 7.2), Color("#f4efe2"), Vector3.ZERO, "wall")
	k.box(Vector3(0, 5.3, -0.4), Vector3(9.4, 0.4, 7.6), Color("#e8590c"))
	k.sign(Vector3(-2.2, 1.55, 3.23), Vector2(4.2, 2.8), shop_cell(5), Color.WHITE, "neon")
	k.sign(Vector3(2.4, 1.55, 3.23), Vector2(3.6, 2.8), shop_cell(15))
	_board(k, 4, Vector3(0, 3.9, 3.4), Vector2(7.6, 1.6))
	k.box(Vector3(0, 0.08, 3.6), Vector3(9.0, 0.16, 1.0), Color("#a7a298"), Vector3.ZERO, "paving")
	for i in 7:
		k.box(Vector3(-4.0 + (i % 4) * 0.62, 0.42 + (i / 4) * 0.5, 3.75), Vector3(0.55, 0.48, 0.5), Color("#c4935a") if i % 2 == 0 else Color("#ab7a45"))
	k.model("pickup", Vector3(6.4, 0, -0.6), 0, Color("#e9e9e6"))
	_light(k, Vector3(0, 2.8, 4.4), Color("#ffe2b0"))

static func _mill(k: KLMeshKit) -> void:
	house(k, Vector2(9.6, 7.0), 3.4, Color("#c4a274"), Color("#8a6a58"), true)
	_board(k, 5, Vector3(0, 3.3, 3.95), Vector2(4.6, 1.0))
	k.pole(Vector3(-3.4, 5.4, -1.6), 0.28, 4.0, Color("#8d9394"), Vector3.ZERO, "zinc")
	for i in 9:
		k.add("sphere", Vector3(2.4 + (i % 4) * 0.62, 0.5 + (i / 4) * 0.4, 2.6 + (i % 2) * 0.2), Vector3(0.38, 0.26, 0.3), Color("#ddd0aa"), Vector3(0, i * 25, 0), "fabric")

static func _barn(k: KLMeshKit) -> void:
	k.box(Vector3(0, 0.04, 1.2), Vector3(9.6, 0.08, 6.4), Color("#b09458"), Vector3.ZERO, "fabric")
	k.box(Vector3(0, 1.0, -1.8), Vector3(8.8, 1.9, 0.14), Color("#a8743f"), Vector3.ZERO, "wood")
	for x in [-4.3, 0.0, 4.3]:
		for z in [-1.8, 1.6]:
			k.box(Vector3(x, 1.25, z), Vector3(0.17, 2.5, 0.17), WOOD, Vector3.ZERO, "bark")
	gable(k, 2.4, 9.8, 5.4, 1.4, Color("#b59a5c"), Color("#a8743f"), "fabric", "wood")
	for y in [0.45, 0.9]:
		k.box(Vector3(-2.6, y, 1.6), Vector3(3.4, 0.1, 0.07), Color("#a8743f"), Vector3.ZERO, "wood")
	k.box(Vector3(-1.4, 0.35, -0.6), Vector3(2.4, 0.4, 0.5), WOOD, Vector3.ZERO, "wood")
	k.box(Vector3(-1.4, 0.54, -0.6), Vector3(2.2, 0.1, 0.36), Color("#d8bf70"), Vector3.ZERO, "fabric")

static func _mosque(k: KLMeshKit) -> void:
	var green := Color("#1f7a5a")
	var white := Color("#f6f2e6")
	k.box(Vector3(0, 0.18, 0.3), Vector3(12.6, 0.36, 11.8), Color("#dcd6c6"), Vector3.ZERO, "paving")
	k.box(Vector3(0, 2.7, -1.2), Vector3(10.6, 4.8, 8.0), white, Vector3.ZERO, "wall")
	k.box(Vector3(0, 5.2, -0.2), Vector3(11.6, 0.35, 11.0), green, Vector3.ZERO, "concrete")
	k.box(Vector3(0, 5.55, -0.2), Vector3(11.0, 0.4, 10.4), white, Vector3.ZERO, "wall")
	k.pole(Vector3(0, 6.2, -1.2), 2.7, 1.2, white, Vector3.ZERO, "wall")
	k.add("sphere", Vector3(0, 6.9, -1.2), Vector3(2.75, 2.7, 2.75), Color("#2f9a74"), Vector3.ZERO, "paint")
	k.pole(Vector3(0, 10.1, -1.2), 0.05, 1.3, Color("#e0b950"), Vector3.ZERO, "shiny")
	k.ball(Vector3(0, 9.7, -1.2), 0.2, Color("#e0b950"), "shiny")
	for x in [-4.4, -2.2, 0.0, 2.2, 4.4]: # serambi berlengkung
		k.pole(Vector3(x, 2.4, 4.8), 0.18, 4.4, white, Vector3.ZERO, "concrete")
		if x < 4.0:
			k.pole(Vector3(x + 1.1, 4.45, 4.8), 0.95, 0.26, green, Vector3(90, 0, 0))
			k.box(Vector3(x + 1.1, 4.85, 4.8), Vector3(2.2, 0.7, 0.28), white, Vector3.ZERO, "wall")
	for x in [-3.2, 0.0, 3.2]:
		k.box(Vector3(x, 1.7, 2.84), Vector3(1.7, 2.7, 0.12), green, Vector3.ZERO, "wood")
		k.pole(Vector3(x, 3.05, 2.84), 0.85, 0.12, green, Vector3(90, 0, 0))
	for side in [-1.0, 1.0]:
		for z in [-3.6, -1.2, 1.2]:
			pane(k, Vector3(side * 5.3, 2.6, z), Vector2(0.9, 2.2), 11, side * 90.0, green)
	_board(k, 9, Vector3(0, 5.35, 5.4), Vector2(4.6, 0.75))
	k.pole(Vector3(-5.6, 6.0, 4.6), 0.75, 12.0, white, Vector3.ZERO, "wall")
	for y in [4.0, 8.0, 11.4]:
		k.pole(Vector3(-5.6, y, 4.6), 1.0, 0.25, green, Vector3.ZERO, "concrete")
	k.add("cone", Vector3(-5.6, 13.0, 4.6), Vector3(0.95, 2.0, 0.95), Color("#2f9a74"), Vector3.ZERO, "paint")
	_light(k, Vector3(0, 3.6, 5.8))

static func _school(k: KLMeshKit) -> void:
	k.box(Vector3(0, 0.12, 0), Vector3(17.4, 0.24, 7.4), Color("#a9a294"), Vector3.ZERO, "concrete")
	k.box(Vector3(0, 1.9, -0.9), Vector3(17, 3.4, 5.2), Color("#f4ecd4"), Vector3.ZERO, "wall")
	k.box(Vector3(0, 0.7, 1.72), Vector3(17.04, 0.95, 0.06), Color("#b5382c"), Vector3.ZERO, "concrete")
	for i in 4:
		var x := -6.3 + i * 4.2
		_door(k, Vector3(x - 1.2, 0.24, 1.7), Color("#3f6f9a"))
		pane(k, Vector3(x + 0.7, 1.9, 1.7), Vector2(1.9, 1.2), 8, 0.0, Color("#b5382c"))
	for i in 7:
		k.box(Vector3(-8.2 + i * 2.73, 1.9, 3.3), Vector3(0.17, 3.4, 0.17), Color("#b5382c"), Vector3.ZERO, "concrete")
	gable(k, 3.55, 18.2, 8.8, 2.1, Color("#a8523c"), Color("#f4ecd4"))
	_board(k, 6, Vector3(3.0, 3.2, 3.85), Vector2(5.6, 1.1))
	_flag(k, Vector3(-3.0, 0, 6.6))

static func _pond(k: KLMeshKit) -> void:
	var wood := Color("#a87c4d")
	k.box(Vector3(0, 0.12, 4.6), Vector3(1.7, 0.1, 4.0), wood, Vector3.ZERO, "wood")
	for x in [-0.75, 0.75]:
		for z in [2.8, 4.6, 6.4]:
			k.pole(Vector3(x, -0.1, z), 0.09, 1.5, WOOD, Vector3.ZERO, "bark")
	for i in 26:
		var angle := i * 0.245 + 0.3
		if absf(sin(angle) - 1.0) < 0.12:
			continue
		var at := Vector3(cos(angle) * 8.7, 0.0, sin(angle) * 6.2)
		_reeds(k, at, i)
	for i in 9:
		k.add("cylinder", Vector3(-5.0 + (i * 1.9 - floorf(i * 0.19) * 10.0), KLMap.WATER_Y + 0.02, -2.4 + (i % 4) * 1.1), Vector3(0.34, 0.02, 0.34), Color("#5f8f45"))
	_bench(k, Vector3(-4.2, 0, 7.6))

static func _reeds(k: KLMeshKit, at: Vector3, seed: int) -> void:
	for n in 3:
		var a := seed * 1.7 + n * 2.1
		k.card(at + Vector3(cos(a) * 0.2, 0.42, sin(a) * 0.2), Vector3(cos(a), 0, sin(a)) * 0.6, Vector3(0, 0.5, 0), 3, Color("#d8e6a0"), Vector3(0, 1, 0.3), 1.0)

static func _square(k: KLMeshKit) -> void:
	# Tugu di tengah alun-alun.
	k.pole(Vector3(0, 0.2, 0), 2.4, 0.4, STONE, Vector3.ZERO, "concrete")
	k.pole(Vector3(0, 0.55, 0), 1.7, 0.4, Color("#d8d2c4"), Vector3.ZERO, "concrete")
	k.add("cone", Vector3(0, 5.2, 0), Vector3(1.0, 9.5, 1.0), Color("#ece8de"), Vector3.ZERO, "concrete")
	k.add("sphere", Vector3(0, 9.2, 0), Vector3(0.55, 0.8, 0.55), Color("#e0a92c"), Vector3.ZERO, "shiny")
	k.sign(Vector3(0, 1.3, 1.02), Vector2(1.5, 0.75), board_cell(5))
	var fit: float = KLMap.PARK.size.y / 27.0
	for i in 8:
		var a := i * PI * 0.25 + 0.39
		k.place(KLMap.PARK.at + Vector2(cos(a), sin(a)) * 9.2 * fit, rad_to_deg(atan2(-cos(a), -sin(a))))
		_bench(k, Vector3.ZERO)
		if i % 2 == 0:
			_park_lamp(k, Vector3(1.6, 0, 0))
	k.place(KLMap.PARK.at + KLMap.facing(KLMap.PARK.yaw) * (KLMap.PARK.size.y * 0.5 + 0.7), KLMap.PARK.yaw)
	for x in [-6.0, 6.0]:
		k.box(Vector3(x, 0.5, 0), Vector3(7.5, 0.7, 0.5), STONE, Vector3.ZERO, "concrete")
		k.sign(Vector3(x, 0.5, 0.26), Vector2(5.0, 0.62), Rect2(560, 1840, 420, 180), Color.WHITE, "neon")

static func _park_lamp(k: KLMeshKit, at: Vector3) -> void:
	k.pole(at + Vector3(0, 1.6, 0), 0.05, 3.2, Color("#26332d"))
	k.ball(at + Vector3(0, 3.3, 0), 0.21, Color("#fff0c4"), "glow")
	_light(k, at + Vector3(0, 3.1, 0))

static func _volley(k: KLMeshKit) -> void:
	for z in [-3.2, 3.2]:
		k.box(Vector3(0, 0.015, z), Vector3(11.0, 0.03, 0.08), CREAM)
	for x in [-5.5, 5.5]:
		k.box(Vector3(x, 0.015, 0), Vector3(0.08, 0.03, 6.4), CREAM)
	for z in [-3.6, 3.6]:
		k.pole(Vector3(0, 1.25, z), 0.06, 2.5, WOOD)
	for i in 6:
		k.box(Vector3(0, 1.6 + i * 0.15, 0), Vector3(0.015, 0.015, 7.2), Color("#e8e6dc"))
	for i in 19:
		k.box(Vector3(0, 1.98, -3.6 + i * 0.4), Vector3(0.015, 0.76, 0.015), Color("#e8e6dc"))

# --- Sawah ---------------------------------------------------------------------------

static func _paddies(k: KLMeshKit) -> void:
	var soil := Color("#7d6a48")
	var fields := KLMap.PADDIES.duplicate()
	for i in KLFarmSystem.PLOTS.size():
		fields.append({"at": KLMap.plot_center(i), "yaw": 0.0, "size": KLMap.PLOT_SIZE})
	for field in fields:
		k.place(field.at, field.yaw)
		var s: Vector2 = field.size
		for side in [-1.0, 1.0]:
			k.box(Vector3(0, 0.06, side * s.y * 0.5), Vector3(s.x + 0.5, 0.2, 0.36), soil, Vector3.ZERO, "concrete")
			k.box(Vector3(side * s.x * 0.5, 0.06, 0), Vector3(0.36, 0.2, s.y + 0.5), soil, Vector3.ZERO, "concrete")
	# Orang-orangan sawah.
	k.place(KLMap.plot_center(0) + Vector2(-3.4, 1.0), 20)
	k.pole(Vector3(0, 0.9, 0), 0.04, 1.8, WOOD)
	k.box(Vector3(0, 1.3, 0), Vector3(1.4, 0.07, 0.07), WOOD)
	k.box(Vector3(0, 1.12, 0), Vector3(0.5, 0.6, 0.2), Color("#b5473f"), Vector3.ZERO, "fabric")
	k.ball(Vector3(0, 1.62, 0), 0.17, Color("#d8bf8a"))
	k.add("cone", Vector3(0, 1.85, 0), Vector3(0.42, 0.24, 0.42), Color("#c9a860"), Vector3.ZERO, "fabric")

# --- Tiang listrik, lampu, dan kabel ---------------------------------------------------

static func _poles(k: KLMeshKit) -> void:
	for pole in KLMap.poles():
		k.place(pole.at, pole.yaw)
		var h := 7.6
		k.add("cylinder", Vector3(0, h * 0.5, 0), Vector3(0.13, h, 0.13), Color("#a7a49a") if pole.city else Color("#8f8a7c"), Vector3.ZERO, "concrete")
		k.box(Vector3(0, h - 0.4, 0), Vector3(1.7, 0.1, 0.1), Color("#5a5f60"))
		k.box(Vector3(0, h - 1.2, 0), Vector3(1.1, 0.08, 0.08), Color("#5a5f60"))
		var inner: float = -pole.side # lampu menjulur ke arah jalan
		k.rod(Vector3(0, 5.6, 0), Vector3(inner * 1.5, 6.1, 0), 0.04, Color("#5a5f60"))
		k.box(Vector3(inner * 1.7, 6.08, 0), Vector3(0.6, 0.1, 0.24), Color("#3a3f42"))
		k.box(Vector3(inner * 1.7, 6.02, 0), Vector3(0.5, 0.04, 0.18), Color("#ffe2ae"), Vector3.ZERO, "glow")
		_light(k, Vector3(inner * 1.7, 5.6, 0), Color("#ffb768"))
		if pole.city:
			k.pole(Vector3(0.28, 5.0, 0), 0.24, 0.8, Color("#7b8488"))
			k.ball(Vector3(0.1, 6.5, 0.14), 0.12, Color("#1f2224"))
		if not pole.next.is_finite():
			continue
		var here := k.frame
		var there := Transform3D(here.basis, v3(pole.next))
		for wire in [[-0.8, h - 0.32, 0.55], [0.0, h - 0.3, 0.6], [0.8, h - 0.32, 0.5], [-0.5, h - 1.14, 0.8], [0.5, h - 1.14, 0.95], [0.1, h - 1.5, 1.2], [0.0, h - 1.7, 1.5]]:
			if not pole.city and wire[2] > 0.9:
				continue
			_wire(here * Vector3(wire[0], wire[1], 0), there * Vector3(wire[0], wire[1], 0), wire[2])

static func _wire(a: Vector3, b: Vector3, sag: float) -> void:
	var last := a
	for i in range(1, 10):
		var t := i / 9.0
		var p := a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		wires.append(last)
		wires.append(p)
		last = p

# --- Kehidupan di pinggir jalan ----------------------------------------------------

static func _bench(k: KLMeshKit, at: Vector3) -> void:
	for i in 3:
		k.box(at + Vector3(0, 0.45, -0.15 + i * 0.15), Vector3(1.6, 0.05, 0.12), Color("#a5764a"), Vector3.ZERO, "wood")
		k.box(at + Vector3(0, 0.62 + i * 0.13, -0.27 - i * 0.02), Vector3(1.6, 0.1, 0.04), Color("#a5764a"), Vector3.ZERO, "wood")
	for x in [-0.65, 0.65]:
		k.box(at + Vector3(x, 0.22, -0.05), Vector3(0.07, 0.44, 0.45), Color("#30363a"))

# Tenda kaki lima dengan spanduk; number = papan di atlas.
static func tent(k: KLMeshKit, number: int, seed: int) -> void:
	var c: Color = [Color("#1766c2"), Color("#d8a51c"), Color("#b8161a"), Color("#e2641f")][seed % 4]
	for x in [-1.7, 1.7]:
		for z in [-1.1, 1.1]:
			k.pole(Vector3(x, 1.2, z), 0.035, 2.4, STEEL)
	k.quad(Vector3(-1.85, 2.75, 0), Vector3(1.85, 2.75, 0), Vector3(1.85, 2.25, 1.35), Vector3(-1.85, 2.25, 1.35), c, "fabric")
	k.quad(Vector3(1.85, 2.75, 0), Vector3(-1.85, 2.75, 0), Vector3(-1.85, 2.25, -1.35), Vector3(1.85, 2.25, -1.35), c.darkened(0.1), "fabric")
	k.quad(Vector3(1.85, 2.74, 0), Vector3(-1.85, 2.74, 0), Vector3(-1.85, 2.24, 1.35), Vector3(1.85, 2.24, 1.35), c.darkened(0.45), "fabric")
	k.quad(Vector3(-1.85, 2.74, 0), Vector3(1.85, 2.74, 0), Vector3(1.85, 2.24, -1.35), Vector3(-1.85, 2.24, -1.35), c.darkened(0.45), "fabric")
	k.sign(Vector3(0, 1.98, 1.36), Vector2(3.7, 0.62), sign_cell(number), Color.WHITE, "neon")
	k.sign(Vector3(0, 0.62, 1.12), Vector2(3.4, 0.95), sign_cell(number), Color(0.9, 0.9, 0.9))
	k.box(Vector3(0, 0.95, 0.75), Vector3(3.2, 0.06, 0.6), Color("#c98a4b"), Vector3.ZERO, "wood")
	for i in 5:
		k.pole(Vector3(-1.2 + i * 0.6, 1.05, 0.75), 0.13, 0.14, [STEEL, Color("#d23b2a"), CREAM][i % 3], Vector3.ZERO, "shiny" if i % 3 == 0 else "")
	for i in 4:
		_stool(k, Vector3(-1.2 + i * 0.8, 0, 1.75), [Color("#d23b2a"), Color("#2d6fc4"), Color("#2f9a55")][(i + seed) % 3])
	k.ball(Vector3(0, 2.2, 0.4), 0.08, Color("#fff6d8"), "glow")
	_light(k, Vector3(0, 2.1, 1.5), Color("#ffedc8"))

static func cart(k: KLMeshKit, number: int, seed: int) -> void:
	var c: Color = [Color("#2f7fb8"), Color("#2f9a55"), Color("#d8a51c")][seed % 3]
	k.box(Vector3(0, 0.75, 0), Vector3(1.6, 0.7, 0.75), c, Vector3.ZERO, "wood")
	k.sign(Vector3(0, 0.75, 0.385), Vector2(1.5, 0.5), sign_cell(number))
	for x in [-0.76, 0.76]:
		for z in [-0.33, 0.33]:
			k.box(Vector3(x, 1.5, z), Vector3(0.05, 0.9, 0.05), Color("#e9e6df"))
	k.box(Vector3(0, 1.35, 0), Vector3(1.4, 0.46, 0.6), GLASS, Vector3.ZERO, "shiny")
	k.box(Vector3(0, 1.98, 0), Vector3(1.85, 0.07, 1.0), c.darkened(0.15), Vector3(5, 0, 0), "zinc")
	for x in [-0.55, 0.55]:
		k.pole(Vector3(x, 0.32, 0.42), 0.32, 0.06, Color("#222426"), Vector3(90, 0, 0))
	_stools(k, Vector3(1.3, 0, 0.5))
	k.ball(Vector3(0.4, 1.85, 0.3), 0.06, Color("#fff6d8"), "glow")

static func _bin(k: KLMeshKit, at: Vector3, seed: int) -> void:
	k.pole(at + Vector3(0, 0.45, 0), 0.24, 0.8, [Color("#2f7a45"), Color("#d8a51c"), Color("#2d5f9e")][seed % 3])
	k.pole(at + Vector3(0, 0.87, 0), 0.26, 0.06, Color("#26292b"))

# Titik kaki lima di trotoar: [Vector2 posisi, arah hadap]; dipakai juga pejalan kaki agar tidak menembusnya.
static func _street_life(k: KLMeshKit) -> void:
	var paths := KLMap.paths()
	var n := 0
	for r in KLMap.ROADS.size():
		var road: Dictionary = KLMap.ROADS[r]
		if road.kind != "asphalt":
			continue
		var length := KLMap._length(paths[r])
		var s := 12.0
		while s < length - 8.0:
			var side := 1.0 if n % 2 == 0 else -1.0
			var here: Array = KLMap._along(paths[r], s)
			var out: Vector2 = here[1].orthogonal() * side
			var city := KLMap.in_city(here[0])
			var kerb: Vector2 = here[0] + out * (road.w * 0.5 - 1.15)
			s += 9.5
			n += 1
			if absf(here[0].x) > KLMap.LIMIT.x + 10 or not KLMap._off_others(here[0], 8.0, r) or KLMap.river_distance(here[0]) < 9.0:
				continue
			var away := rad_to_deg(atan2(here[1].x, here[1].y))
			if not city:
				if n % 5 == 0 and KLMap.box_distance(here[0] + out * (road.w * 0.5 + 1.6)) > 1.6 and KLMap._far_from_doors(here[0] + out * (road.w * 0.5 + 1.6), 4.0):
					k.place(here[0] + out * (road.w * 0.5 + 1.2), rad_to_deg(atan2(-out.x, -out.y)))
					cart(k, [17, 22, 27, 30][n % 4], n)
				continue
			match n % 6:
				0, 3: # mobil parkir
					k.place(kerb, away if side > 0 else away + 180.0)
					k.model(["car", "angkot", "car", "pickup"][n % 4], Vector3.ZERO, 0, PAINTS[(n * 5) % PAINTS.size()])
				1, 4: # deret motor
					for m in 4:
						k.place(kerb + here[1] * (m * 0.85) + out * 0.2, rad_to_deg(atan2(out.x, out.y)) + 8.0)
						k.model("motorcycle", Vector3.ZERO, 0, PAINTS[(n + m * 3) % PAINTS.size()])
				2: # tenda kaki lima di tepi jalan, menghadap trotoar
					k.place(kerb + out * 0.1, rad_to_deg(atan2(out.x, out.y)))
					tent(k, [28, 29, 30, 17][(n / 6) % 4], n)
				5:
					var spot: Vector2 = here[0] + out * (road.w * 0.5 + 0.9)
					k.place(spot, rad_to_deg(atan2(-out.x, -out.y)), 0.14)
					_bin(k, Vector3(-0.8, 0, 0), n)
					for p in 3:
						k.box(Vector3(p * 0.95, 0.26, 0), Vector3(0.8, 0.5, 0.5), Color("#c9c3b6"), Vector3.ZERO, "concrete")
						bush(k, Vector3(p * 0.95, 0.45, 0), 0.65, p % 2 == 0, n + p)

# Baliho di tepi jalan raya dan gapura batas desa.
static func _billboards(k: KLMeshKit) -> void:
	for spot in KLMap.billboards():
		k.place(spot[0], spot[1])
		for x in [-2.6, 2.6]:
			k.pole(Vector3(x, 2.6, 0), 0.12, 5.2, STEEL, Vector3.ZERO, "zinc")
		k.box(Vector3(0, 6.2, 0), Vector3(7.2, 3.7, 0.24), Color("#3a3f42"))
		k.sign(Vector3(0, 6.2, 0.13), Vector2(6.9, 3.45), board_cell(spot[2]), Color.WHITE, "neon")
		k.frame = k.frame * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
		k.sign(Vector3(0, 6.2, 0.13), Vector2(6.9, 3.45), board_cell(spot[3]), Color.WHITE, "neon")
	var gate: Array = KLMap._along(KLMap.paths()[0], KLMap.GATE)
	k.place(gate[0], rad_to_deg(atan2(gate[1].x, gate[1].y)))
	for x in [-4.6, 4.6]:
		k.box(Vector3(x, 2.6, 0), Vector3(1.0, 5.2, 1.0), Color("#c2603e"), Vector3.ZERO, "wall")
		k.box(Vector3(x, 5.4, 0), Vector3(1.4, 0.4, 1.4), Color("#8f4630"), Vector3.ZERO, "concrete")
		k.add("cone", Vector3(x, 6.3, 0), Vector3(0.6, 1.4, 0.6), Color("#8f4630"), Vector3.ZERO, "concrete")
	k.box(Vector3(0, 5.6, 0), Vector3(9.0, 1.3, 0.4), Color("#8f4630"), Vector3.ZERO, "wood")
	for turn in [0.0, PI]:
		var keep := k.frame
		k.frame = keep * Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO)
		k.box(Vector3(0, 5.6, 0.2), Vector3(7.4, 1.0, 0.06), Color("#f3ead4"))
		k.frame = keep

# --- Tumbuhan ------------------------------------------------------------------------

# Pohon rindang: batang bercabang dan puluhan kartu daun yang normalnya mengarah keluar tajuk.
static func tree(k: KLMeshKit, at: Vector3, size := 1.0, kind := 0, seed := 0) -> void:
	if kind == 1:
		palm(k, at, size, seed)
		return
	if kind == 2:
		banana(k, at, size)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed + int(at.x * 7.0 + at.z * 13.0)
	var bark := Color("#6f6152").lerp(Color("#57493d"), rng.randf())
	var crown := at + Vector3(0, 4.3 * size, 0)
	k.rod(at + Vector3(0, -0.1, 0), at + Vector3(0.08, 2.3 * size, 0.05), 0.21 * size, bark, "bark")
	k.add("cone", at + Vector3(0, 0.25, 0), Vector3(0.42, 0.7, 0.42) * size, bark, Vector3.ZERO, "bark")
	for i in 5:
		var a := i * 1.257 + rng.randf()
		k.rod(at + Vector3(0.08, 2.1 * size, 0.05), crown + Vector3(cos(a) * 1.3, rng.randf_range(-0.6, 0.7), sin(a) * 1.3) * size, 0.09 * size, bark, "bark")
	var tint: Color = LEAF[rng.randi() % 3].lerp(Color("#f0e9b0"), rng.randf() * 0.25)
	var amount := 46
	for i in amount:
		# Titik tersebar rata di elipsoid tajuk.
		var y := 1.0 - 2.0 * (i + 0.5) / amount
		var a := i * 2.39996 + rng.randf() * 0.5
		var ring := sqrt(1.0 - y * y)
		var out := Vector3(cos(a) * ring, y, sin(a) * ring)
		var depth := rng.randf_range(0.62, 1.0)
		var spot := crown + Vector3(out.x * 2.15, out.y * 1.45 + 0.25, out.z * 2.15) * depth * size
		var face := (out + Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.2, 0.8), rng.randf_range(-0.7, 0.7))).normalized()
		var right := face.cross(Vector3.UP if absf(face.y) < 0.95 else Vector3.RIGHT).normalized()
		var up := right.cross(face)
		var roll := rng.randf() * TAU
		var extent := rng.randf_range(0.85, 1.25) * size
		var light := clampf(0.62 + (y * 0.5 + 0.5) * 0.45 - (1.0 - depth) * 0.5, 0.3, 1.1)
		k.card(spot, (right * cos(roll) + up * sin(roll)) * extent, (up * cos(roll) - right * sin(roll)) * extent, 0, tint * light, (out + Vector3(0, 0.45, 0)).normalized(), spot.y * 0.25)

static func palm(k: KLMeshKit, at: Vector3, size := 1.0, seed := 0) -> void:
	var lean := Vector3(sin(seed * 1.3), 0, cos(seed * 1.3)) * 0.9
	var last := at - Vector3(0, 0.1, 0)
	for i in range(1, 8):
		var t := i / 7.0
		var next := at + (Vector3(0, 7.2 * t, 0) + lean * t * t) * size
		k.rod(last, next, (0.19 - t * 0.07) * size, Color("#8d8070"), "bark")
		last = next
	for i in 13:
		var a := i * 2.4 + seed
		var out := Vector3(cos(a), 0, sin(a))
		var lift := 0.55 - (i % 4) * 0.42
		var side := out.cross(Vector3.UP) * 0.72 * size
		var mid: Vector3 = last + (out * 1.25 + Vector3(0, lift * 0.9, 0)) * size
		var tip := last + (out * 2.6 + Vector3(0, lift * 0.9 - 0.95, 0)) * size
		_frond(k, last, mid, side, 0.0, 0.5, Color("#dfe9b0") * (0.72 + (i % 3) * 0.12))
		_frond(k, mid, tip, side, 0.5, 1.0, Color("#dfe9b0") * (0.76 + (i % 3) * 0.12))
	for i in 5:
		k.ball(last + Vector3(cos(i * 1.26) * 0.2, -0.15, sin(i * 1.26) * 0.2) * size, 0.15 * size, Color("#8f8a3a"))

# Potongan pelepah dari pangkal (u0) ke ujung (u1).
static func _frond(k: KLMeshKit, a: Vector3, b: Vector3, side: Vector3, u0: float, u1: float, color: Color, kind := 1) -> void:
	var batch := k._batch(k.frame * a, "leaf")
	var base: int = batch.v.size()
	var corner := Vector2(0.5, 0.0) if kind == 1 else Vector2(0.0, 0.5)
	var droop := Vector3(0, -side.length() * 0.35, 0)
	for step in [[a, u0], [b, u1]]:
		for s in [-1.0, 0.0, 1.0]:
			batch.v.append(k.frame * (step[0] + side * s + droop * absf(s)))
			batch.n.append(Vector3(0, 1, 0))
			batch.c.append(color)
			batch.u.append(corner + Vector2(0.004 + step[1] * 0.492, 0.25 + s * 0.245))
			batch.w.append(Vector2(1.0 + step[1] * 2.0, 0))
	for i in [0, 1, 4, 0, 4, 3, 1, 2, 5, 1, 5, 4]:
		batch.i.append(base + i)

static func banana(k: KLMeshKit, at: Vector3, size := 1.0) -> void:
	k.rod(at, at + Vector3(0.05, 1.7, 0) * size, 0.13 * size, Color("#9aa862"), "bark")
	for i in 8:
		var a := i * 2.4 + at.x
		var out := Vector3(cos(a), 0, sin(a))
		var base := at + Vector3(0.05, 1.6, 0) * size
		var mid: Vector3 = base + (out * 0.8 + Vector3(0, 0.95 - (i % 3) * 0.25, 0)) * size
		var tip := base + (out * 1.75 + Vector3(0, 0.55 - (i % 3) * 0.4, 0)) * size
		var side := out.cross(Vector3.UP) * 0.62 * size
		_frond(k, base, mid, side, 0.0, 0.5, Color("#e4efb4") * (0.8 + (i % 3) * 0.1), 2)
		_frond(k, mid, tip, side, 0.5, 1.0, Color("#e4efb4") * (0.8 + (i % 3) * 0.1), 2)

static func bush(k: KLMeshKit, at: Vector3, size: float, flowers: bool, seed := 0) -> void:
	for i in 4:
		var a := i * PI / 4.0 + seed
		k.card(at + Vector3(0, 0.62 * size, 0), Vector3(cos(a), 0, sin(a)) * 0.85 * size, Vector3(0, 0.68 * size, 0), 3, LEAF[(i + seed) % 3], Vector3(cos(a) * 0.4, 1, sin(a) * 0.4), 0.4)
	if flowers:
		var tint: Color = [Color("#e0404f"), Color("#f2b52c"), Color("#e87ab0"), Color("#f4f0e6")][absi(seed) % 4]
		for i in 7:
			k.ball(at + Vector3(cos(i * 0.9 + seed) * 0.5, 0.7 + (i % 3) * 0.22, sin(i * 0.9 + seed) * 0.5) * size, 0.075 * minf(1.0, size + 0.3), tint)

static func _trees(k: KLMeshKit, rng: RandomNumberGenerator, from: int, to: int) -> void:
	k.origin = Vector3.ZERO
	var trees := KLMap.trees()
	for i in range(from, mini(to, trees.size())):
		var city := KLMap.in_city(trees[i])
		var kind: int = 0 if city else [0, 1, 0, 0, 1, 2][i % 6]
		tree(k, v3(trees[i]), rng.randf_range(0.85, 1.25), kind, i)

static func _bushes(k: KLMeshKit, rng: RandomNumberGenerator, from: int, to: int) -> void:
	k.origin = Vector3.ZERO
	var far := -130.0 * KLMap.CITY_SIDE # semak tumbuh di sisi desa
	var near := KLMap.CITY_X + 3.0 * KLMap.CITY_SIDE
	for i in range(from, to):
		var p := Vector2(rng.randf_range(far, near), rng.randf_range(-80, 80))
		if KLMap.road_distance(p) < 0.5 or KLMap.water_distance(p) < 0.7 or KLMap.box_distance(p) < 0.4 or KLMap.in_yard(p, 0.3) or not KLMap._far_from_doors(p, 2.4):
			continue
		if i % 5 == 0:
			k.add("blob", v3(p, 0.1), Vector3(0.42, 0.3, 0.36) * rng.randf_range(0.6, 1.5), Color("#8d897c"), Vector3(0, i * 37, 0), "concrete")
		else:
			bush(k, v3(p), rng.randf_range(0.7, 1.3), i % 3 == 0, i)

# Ilalang di tepi sungai.
static func _riverside(k: KLMeshKit, rng: RandomNumberGenerator) -> void:
	k.origin = Vector3.ZERO
	var river := KLMap.river_path()
	for i in river.size() - 1:
		for side in [-1.0, 1.0]:
			for n in 2:
				var p: Vector2 = river[i].lerp(river[i + 1], rng.randf()) + (river[i + 1] - river[i]).orthogonal().normalized() * side * (KLMap.RIVER_HALF + rng.randf_range(0.1, 1.1))
				if KLMap.road_distance(p) > 0.8 and absf(p.y) < 95.0:
					_reeds(k, v3(p, -0.1), i * 3 + n)

# --- Bagian yang berubah mengikuti progres pemain -------------------------

static func player_home(k: KLMeshKit, home_id: String, level: int) -> void:
	match home_id:
		"small_house": house(k, Vector2(7.4, 6.6), 2.8, Color("#f2e2bd"), Color("#a94c38"))
		"modern_house":
			house(k, Vector2(8.0, 7.0), 3.1, Color("#eef0ee"), Color("#4d5a66"), false, true)
			pane(k, Vector3(2.5, 1.5, 1.85), Vector2(1.8, 1.9), 8)
		"luxury_house":
			k.box(Vector3(0, 4.9, -1.2), Vector3(7.6, 3.2, 4.4), Color("#fbf6ea"), Vector3.ZERO, "wall")
			house(k, Vector2(8.0, 7.0), 3.2, Color("#fbf6ea"), Color("#8b3f3a"), false, true)
			hip(k, 6.4, 8.6, 5.6, 1.7, Color("#8b3f3a"))
			for x in [-2.3, 0.0, 2.3]:
				pane(k, Vector3(x, 5.5, 1.0), Vector2(1.3, 1.3), 9, 0.0, Color("#f2ede0"), true)
			for x in [-1.4, 1.4]:
				k.pole(Vector3(x, 1.9, 3.7), 0.2, 3.5, Color("#f4efe2"), Vector3.ZERO, "concrete")
		_: house(k, Vector2(7.0, 6.2), 2.6, Color("#b98f62"), Color("#a05f42"), true)
	for i in level:
		_pot(k, Vector3(-3.4 + i * 0.6, 0, 3.9), i)
		_pot(k, Vector3(3.4 - i * 0.6, 0, 3.9), i + 1)
	if level >= 3:
		_fence(k, Vector3(-4.4, 0, 4.4), Vector3(-1.2, 0, 4.4), 4)
		_fence(k, Vector3(1.2, 0, 4.4), Vector3(4.4, 0, 4.4), 4)
	if level >= 4:
		_bench(k, Vector3(2.4, 0.24, 2.7))

static func player_warung(k: KLMeshKit, level: int) -> void:
	if level <= 0:
		k.box(Vector3(0, 0.03, 0), Vector3(7.4, 0.06, 6.0), Color("#a08a60"), Vector3.ZERO, "concrete")
		for x in [-3.6, 3.6]:
			for z in [-2.9, 2.9]:
				k.box(Vector3(x, 0.4, z), Vector3(0.12, 0.8, 0.12), WOOD, Vector3.ZERO, "bark")
		k.box(Vector3(0, 0.7, 2.4), Vector3(0.12, 1.4, 0.12), WOOD, Vector3.ZERO, "wood")
		_board(k, 8, Vector3(0, 1.6, 2.5), Vector2(2.6, 0.7))
		return
	var width := 5.4 + level * 0.36
	house(k, Vector2(width, 5.6), 2.6 + level * 0.1, Color("#f0c27a"), Color("#3f7f8c") if level >= 3 else Color("#9a5a3a"), level < 2)
	_awning(k, 2.5, 3.2, width, Color("#1d7a6c"), CREAM)
	_board(k, 8, Vector3(0, 3.1, 3.45), Vector2(width * 0.62, 0.9))
	k.sign(Vector3(-width * 0.27, 1.5, 1.52), Vector2(width * 0.3, 2.0), shop_cell(1 if level < 3 else 0), Color.WHITE, "neon")
	k.box(Vector3(width * 0.28, 0.7, 2.2), Vector3(1.7, 0.9, 0.5), WOOD, Vector3.ZERO, "wood")
	for i in mini(5, level + 1):
		k.box(Vector3(width * 0.28 - 0.6 + i * 0.3, 1.27, 2.2), Vector3(0.2, 0.28, 0.2), [Color("#d9503f"), Color("#efc04b"), Color("#4f9fb5"), Color("#6fae55"), CREAM][i])
	_stools(k, Vector3(width * 0.5 + 0.3, 0, 2.6))

static func crop(k: KLMeshKit, growth: float, watered: bool) -> void:
	if watered:
		k.box(Vector3(0, 0.02, 0), Vector3(KLMap.PLOT_SIZE.x - 0.4, 0.04, KLMap.PLOT_SIZE.y - 0.4), Color("#54606a"), Vector3.ZERO, "shiny")
	var ripe := growth >= 1.0
	var height := lerpf(0.14, 0.62, growth)
	var color := Color("#f4d878") if ripe else Color("#cfe89a").lerp(Color("#e0dc90"), growth * 0.6)
	for x in 6:
		for z in 10:
			var at := Vector3(-1.35 + x * 0.54, height * 0.85, -2.2 + z * 0.49)
			var a := x * 1.7 + z * 2.3
			for q in 2:
				k.card(at, Vector3(cos(a + q * 1.57), 0, sin(a + q * 1.57)) * height * 0.75, Vector3(0, height, 0), 3, color, Vector3(0, 1, 0.2), 0.8)
			if ripe:
				k.ball(at + Vector3(0.06, height * 0.55, 0), 0.06, Color("#e0b84a"))

static func construction(k: KLMeshKit, recipe: String) -> void:
	match recipe:
		"pagar":
			for i in 6:
				k.box(Vector3(-1.1 + i * 0.44, 0.4, 0), Vector3(0.14, 0.8, 0.1), Color("#b98a56"))
			for y in [0.25, 0.6]:
				k.box(Vector3(0, y, -0.04), Vector3(2.4, 0.1, 0.06), Color("#9c7044"))
		"gazebo":
			k.box(Vector3(0, 0.2, 0), Vector3(2.8, 0.3, 2.8), Color("#b98a56"))
			for x in [-1.2, 1.2]:
				for z in [-1.2, 1.2]:
					k.pole(Vector3(x, 1.2, z), 0.08, 2.0, WOOD)
			k.add("cone", Vector3(0, 2.75, 0), Vector3(2.2, 1.2, 2.2), Color("#a9593c"))
		"kebun":
			k.box(Vector3(0, 0.06, 0), Vector3(3.2, 0.12, 2.8), Color("#7d6244"))
			for x in 5:
				for z in 4:
					bush(k, Vector3(-1.2 + x * 0.6, 0.1, -1.0 + z * 0.66), 0.42, z == 0, x + z)
		"kandang":
			k.box(Vector3(0, 0.04, 0), Vector3(3.6, 0.08, 3.2), Color("#b99f68"))
			k.box(Vector3(0, 0.8, -1.3), Vector3(3.4, 1.4, 0.14), Color("#a8743f"))
			for x in [-1.6, 1.6]:
				for z in [-1.3, 0.5]:
					k.box(Vector3(x, 0.9, z), Vector3(0.14, 1.8, 0.14), WOOD)
			k.roof(Vector3(0, 2.1, -0.4), Vector3(3.9, 0.7, 2.6), Color("#c9a558"))
		"pondok": house(k, Vector2(3.2, 2.6), 2.0, Color("#c39461"), Color("#6f7f4a"), true)
		"toko":
			house(k, Vector2(3.6, 2.8), 2.2, Color("#dfb06d"), Color("#b0563c"))
			_awning(k, 2.1, 1.95, 3.4, Color("#e0a32f"), CREAM)

static func animal(k: KLMeshKit, kind: String, at: Vector3) -> void:
	if kind == "cow":
		var hide := Color("#8a5a3b")
		k.add("sphere", at + Vector3(0, 0.75, 0), Vector3(0.7, 0.38, 0.36), hide)
		k.add("sphere", at + Vector3(0.75, 0.98, 0), Vector3(0.26, 0.2, 0.18), hide.lightened(0.1))
		for x in [-0.42, 0.42]:
			for z in [-0.18, 0.18]:
				k.pole(at + Vector3(x, 0.28, z), 0.07, 0.56, hide.darkened(0.2))
	else:
		var feather := Color("#f3e7cf")
		k.add("sphere", at + Vector3(0, 0.24, 0), Vector3(0.24, 0.19, 0.17), feather)
		k.ball(at + Vector3(0.2, 0.46, 0), 0.11, feather)
		k.ball(at + Vector3(0.2, 0.58, 0), 0.05, Color("#d4402f"))
		k.box(at + Vector3(0.33, 0.45, 0), Vector3(0.1, 0.05, 0.05), Color("#e8a23a"))

static func _football(k: KLMeshKit) -> void:
	var white := Color("#e9eade")
	for z in [-5.6, 5.6]:
		k.box(Vector3(0, 0.012, z), Vector3(21.0, 0.03, 0.1), white)
	for x in [-10.5, 0.0, 10.5]:
		k.box(Vector3(x, 0.012, 0), Vector3(0.1, 0.03, 11.2), white)
	for i in 24:
		var a := i * TAU / 24.0
		k.box(Vector3(cos(a) * 1.8, 0.012, sin(a) * 1.8), Vector3(0.1, 0.03, 0.48), white, Vector3(0, -rad_to_deg(a), 0))
	for side in [-10.5, 10.5]:
		for z in [-1.6, 1.6]:
			k.pole(Vector3(side, 1.0, z), 0.06, 2.0, white)
		k.box(Vector3(side, 2.0, 0), Vector3(0.12, 0.12, 3.3), white)
	k.ball(Vector3(1.6, 0.16, 1.2), 0.15, white)
