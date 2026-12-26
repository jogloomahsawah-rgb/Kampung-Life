extends RefCounted
class_name KLVillageBuilder

# Bentuk statis desa. Semua bangunan menghadap +Z (ke arah kamera).
const WOOD := Color("#7a5236")
const CREAM := Color("#efe3c8")
const TILE := Color("#b5543a")
const GLASS := Color("#8fc3cc")
const STONE := Color("#c9bda3")
const LAMPS := [Vector2(-58, -26), Vector2(-19, -1.5), Vector2(18, -26), Vector2(43, 42), Vector2(80, -26), Vector2(-19, 42), Vector2(104, 42),
	Vector2(159, -26), Vector2(159, 42), Vector2(213, -26), Vector2(213, 6), Vector2(-100, -1.5), Vector2(-58, 42), Vector2(112, 6)]
const LEAF: Array[Color] = [Color("#4f8a45"), Color("#5f9c4c"), Color("#3f7a42")]

static func v3(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x, y, p.y)

static func build_static(k: KLMeshKit) -> void:
	_roads(k)
	_river(k)
	for place in KLMap.PLACES:
		k.origin = v3(KLMap.to_world(KLMap.PLACES[place].at))
		match place:
			"Rumah": pass # dibangun dinamis sesuai rumah pemain
			"Warungku": pass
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
	var walls := [Color("#dfe3c4"), Color("#e8c9a6"), Color("#c9dbe0")]
	for i in KLMap.NEIGHBOURS.size():
		k.origin = v3(KLMap.to_world(KLMap.NEIGHBOURS[i]))
		house(k, Vector2(5.2, 3.8), 2.4, walls[i], [TILE, Color("#8a6248"), Color("#5f7f92")][i])
		fence(k, Vector3(-3.2, 0, 3.6), Vector3(-0.8, 0, 3.6))
		fence(k, Vector3(0.8, 0, 3.6), Vector3(3.2, 0, 3.6))
		_garden(k, Vector3(-1.6, 0, 2.7))
	k.origin = v3(KLMap.to_world(KLMap.FIELD))
	_football(k)
	k.origin = v3(KLMap.to_world(KLMap.COURT))
	_volley(k)
	for i in KLFarmSystem.PLOTS.size():
		k.origin = v3(KLMap.plot_center(i))
		k.box(Vector3(0, 0.03, 0), Vector3(KLMap.PLOT_SIZE.x + 0.3, 0.14, KLMap.PLOT_SIZE.y + 0.3), Color("#8f7a4e"))
		k.box(Vector3(0, 0.07, 0), Vector3(KLMap.PLOT_SIZE.x, 0.1, KLMap.PLOT_SIZE.y), Color("#6b5236"))
	k.origin = Vector3.ZERO
	_vegetation(k)
	_street_furniture(k)

static func _roads(k: KLMeshKit) -> void:
	# Permukaan jalan ada di shader tanah; di sini hanya marka.
	for road in KLMap.ROADS_Z:
		if not road[3]:
			continue
		var a := KLMap.to_world(Vector2(road[1], road[0]))
		var b := KLMap.to_world(Vector2(road[2], road[0]))
		var x := a.x + 1.0
		while x < b.x:
			k.box(Vector3(x, 0.0, a.y), Vector3(0.7, 0.03, 0.08), Color("#fffbe8"))
			x += 2.2

static func _river(k: KLMeshKit) -> void:
	for x in KLMap.ROADS_X:
		var wx := KLMap.to_world(Vector2(x, 0)).x
		var z := KLMap.river_z(wx)
		var half := KLMap.BRIDGE_HALF
		k.box(Vector3(wx, 0.06, z), Vector3(half * 2, 0.12, 3.6), Color("#b08a5b"), Vector3.ZERO, "wood")
		for n in 6:
			k.box(Vector3(wx, 0.125, z - 1.5 + n * 0.6), Vector3(half * 2, 0.02, 0.06), WOOD)
		for side in [-half, half]:
			k.box(Vector3(wx + side, 0.62, z), Vector3(0.09, 0.09, 3.6), WOOD)
			for dz in [-1.7, 0.0, 1.7]:
				k.box(Vector3(wx + side, 0.35, z + dz), Vector3(0.12, 0.6, 0.12), WOOD)

static func house(k: KLMeshKit, size: Vector2, height: float, wall: Color, roof_color: Color, planks := false) -> void:
	var w := size.x
	var d := size.y
	var trim := Color("#fbf4e2")
	var top := 0.2 + height
	k.box(Vector3(0, 0.1, 0.25), Vector3(w + 0.5, 0.2, d + 1.0), STONE)
	k.box(Vector3(0, 0.08, d * 0.5 + 0.9), Vector3(1.5, 0.12, 0.45), STONE.darkened(0.1))
	k.box(Vector3(0, 0.2 + height * 0.5, 0), Vector3(w, height, d), wall, Vector3.ZERO, "wood" if planks else "wall")
	k.box(Vector3(0, 0.42, 0), Vector3(w + 0.08, 0.45, d + 0.08), Color("#a98f73"), Vector3.ZERO, "wall")
	for x in [-w * 0.5, w * 0.5]:
		for z in [-d * 0.5, d * 0.5]:
			k.box(Vector3(x, 0.2 + height * 0.5, z), Vector3(0.18, height, 0.18), trim if not planks else WOOD)
	# Dinding segitiga di bawah atap, lalu dua bidang atap yang menjorok.
	k.add("prism", Vector3(0, top + 0.62, 0), Vector3(d + 0.1, 1.24, w), wall.lightened(0.08), Vector3(0, 90, 0), "wood" if planks else "wall")
	var run := d * 0.5 + 0.62
	var slope := atan2(1.36, d * 0.5 + 0.05)
	var length := run / cos(slope) + 0.12
	for side in [-1.0, 1.0]:
		var middle := Vector3(0, top + 1.36 - sin(slope) * length * 0.5 + 0.06, side * cos(slope) * length * 0.5)
		k.box(middle, Vector3(w + 0.95, 0.13, length), roof_color, Vector3(rad_to_deg(slope) * side, 0, 0), "roof")
		for x in [-w * 0.5 - 0.48, w * 0.5 + 0.48]:
			k.box(Vector3(x, middle.y - 0.05, middle.z), Vector3(0.09, 0.2, length), trim, Vector3(rad_to_deg(slope) * side, 0, 0))
		k.box(Vector3(0, top + 1.36 - sin(slope) * length + 0.03, side * cos(slope) * length), Vector3(w + 0.95, 0.12, 0.1), trim.darkened(0.12))
	k.add("cylinder", Vector3(0, top + 1.42, 0), Vector3(0.13, w + 1.0, 0.13), roof_color.darkened(0.18), Vector3(0, 0, 90))
	k.box(Vector3(w * 0.5 + 0.02, top + 0.5, 0), Vector3(0.1, 0.45, 0.45), WOOD.darkened(0.2))
	# Pintu, kanopi kecil, dan lampu teras.
	k.box(Vector3(0, 1.2, d * 0.5 + 0.03), Vector3(1.2, 2.1, 0.1), trim)
	k.box(Vector3(0, 1.15, d * 0.5 + 0.07), Vector3(0.95, 1.95, 0.1), WOOD, Vector3.ZERO, "wood")
	k.ball(Vector3(0.32, 1.1, d * 0.5 + 0.14), 0.05, Color("#e0c060"))
	k.box(Vector3(0, 2.36, d * 0.5 + 0.35), Vector3(1.6, 0.08, 0.75), roof_color, Vector3(16, 0, 0), "roof")
	k.ball(Vector3(0.78, 2.0, d * 0.5 + 0.12), 0.09, Color("#fff0c4"), "glow")
	for x in [-w * 0.3, w * 0.3]:
		window(k, Vector3(x, 1.5, d * 0.5 + 0.02))
		if w > 4.5:
			_flower_box(k, Vector3(x, 0.95, d * 0.5 + 0.18))
	window(k, Vector3(w * 0.5 + 0.02, 1.5, 0), true)

static func _flower_box(k: KLMeshKit, at: Vector3) -> void:
	k.box(at, Vector3(1.1, 0.16, 0.22), WOOD)
	for i in 5:
		k.add("blob", at + Vector3(-0.42 + i * 0.21, 0.13, 0), Vector3.ONE * 0.12, LEAF[i % 3], Vector3.ZERO, "leaf")
		k.ball(at + Vector3(-0.42 + i * 0.21, 0.24, 0.05), 0.055, [Color("#ef6a5a"), Color("#ffd25e"), Color("#f4a4c4")][i % 3])

static func fence(k: KLMeshKit, from: Vector3, to: Vector3) -> void:
	var d := to - from
	var yaw := rad_to_deg(atan2(-d.z, d.x))
	var count := maxi(2, int(d.length() / 0.36))
	for i in count + 1:
		k.box(from + d * i / count + Vector3(0, 0.34, 0), Vector3(0.13, 0.68, 0.06), Color("#f3ead6"), Vector3(0, yaw, 0))
	for y in [0.22, 0.5]:
		k.box((from + to) * 0.5 + Vector3(0, y, 0), Vector3(d.length(), 0.07, 0.04), Color("#e2d6bd"), Vector3(0, yaw, 0))

static func window(k: KLMeshKit, at: Vector3, side := false) -> void:
	var frame := Vector3(0.08, 1.0, 1.15) if side else Vector3(1.15, 1.0, 0.08)
	var pane := Vector3(0.12, 0.78, 0.92) if side else Vector3(0.92, 0.78, 0.12)
	k.box(at, frame, Color("#f7f1e0"))
	k.box(at, pane, GLASS, Vector3.ZERO, "window")
	k.box(at, Vector3(0.15, 0.8, 0.06) if side else Vector3(0.06, 0.8, 0.15), Color("#f7f1e0"))

static func _awning(k: KLMeshKit, y: float, z: float, width: float, a: Color, b: Color) -> void:
	var strips := int(width / 0.6)
	for i in strips:
		k.box(Vector3(-width * 0.5 + (i + 0.5) * width / strips, y, z), Vector3(width / strips, 0.08, 1.5), a if i % 2 == 0 else b, Vector3(18, 0, 0))

static func _food_stall(k: KLMeshKit) -> void:
	house(k, Vector2(8.4, 4.4), 2.7, Color("#e2a86a"), TILE)
	_awning(k, 2.55, 2.85, 7.6, Color("#d84f3f"), CREAM)
	k.box(Vector3(2.6, 0.75, 2.55), Vector3(2.4, 0.9, 0.5), WOOD)
	for i in 4:
		k.ball(Vector3(1.8 + i * 0.5, 1.3, 2.55), 0.16, [Color("#e8b545"), Color("#c9503a"), Color("#6da050"), CREAM][i])
	_bench(k, Vector3(-2.7, 0, 2.7))

static func _market(k: KLMeshKit) -> void:
	k.box(Vector3(0, 0.08, 0), Vector3(9.0, 0.16, 6.0), STONE)
	k.box(Vector3(0, 1.5, -2.4), Vector3(8.4, 2.7, 0.2), Color("#e4d3a5"), Vector3.ZERO, "wall")
	for x in [-4.0, -1.35, 1.35, 4.0]:
		for z in [-2.2, 2.3]:
			k.pole(Vector3(x, 1.5, z), 0.1, 2.9, WOOD)
	k.roof(Vector3(0, 3.55, 0), Vector3(9.4, 1.4, 6.0), Color("#5b8f6a"))
	var produce := [Color("#d94f3a"), Color("#eab23f"), Color("#6aa84f"), Color("#e98a3a"), Color("#8e5aa0")]
	for stall in 3:
		var x := -2.7 + stall * 2.7
		k.box(Vector3(x, 0.55, 1.9), Vector3(2.2, 0.8, 1.0), Color("#a5764a"), Vector3.ZERO, "wood")
		for n in 10:
			k.ball(Vector3(x - 0.8 + (n % 5) * 0.4, 1.05, 1.7 + (n / 5) * 0.4), 0.17, produce[(stall + n / 5 * 2) % 5])

static func _hall(k: KLMeshKit) -> void:
	house(k, Vector2(7.2, 4.2), 2.9, CREAM, Color("#8a5a3c"))
	for x in [-3.0, -1.2, 1.2, 3.0]:
		k.pole(Vector3(x, 1.6, 2.75), 0.12, 2.9, Color("#f7f3e6"))
	k.box(Vector3(0, 3.1, 2.55), Vector3(7.4, 0.18, 1.3), Color("#8a5a3c"))
	k.pole(Vector3(4.3, 2.4, 2.4), 0.05, 4.8, Color("#e8e8e8"))
	k.box(Vector3(4.85, 4.45, 2.4), Vector3(1.05, 0.33, 0.04), Color("#d8343a"))
	k.box(Vector3(4.85, 4.12, 2.4), Vector3(1.05, 0.33, 0.04), Color("#ffffff"))

static func _workshop(k: KLMeshKit) -> void:
	k.box(Vector3(0, 0.07, 0.3), Vector3(7.4, 0.14, 5.4), Color("#a9aca8"))
	k.box(Vector3(0, 1.7, -0.6), Vector3(7.0, 3.2, 3.6), Color("#7fa0ae"), Vector3.ZERO, "wall")
	k.box(Vector3(0, 3.42, 0.1), Vector3(7.6, 0.24, 5.4), Color("#48606c"))
	k.box(Vector3(-1.4, 1.35, 1.22), Vector3(3.0, 2.5, 0.1), Color("#34444b"))
	window(k, Vector3(2.0, 1.7, 1.22))
	for i in 3:
		k.pole(Vector3(2.9, 0.25 + i * 0.24, 2.1), 0.42, 0.22, Color("#26282a"))
	k.box(Vector3(0.6, 0.6, 2.1), Vector3(1.4, 0.9, 0.6), Color("#c0563b"))
	for x in [-3.4, 3.4]:
		k.pole(Vector3(x, 1.75, 2.5), 0.09, 3.3, Color("#48606c"))

static func _courier(k: KLMeshKit) -> void:
	house(k, Vector2(5.4, 3.6), 2.6, Color("#f2e2bd"), Color("#d9822b"))
	for i in 5:
		k.box(Vector3(-2.2 + (i % 3) * 0.62, 0.45 + (i / 3) * 0.5, 2.15), Vector3(0.55, 0.48, 0.5), Color("#c4935a") if i % 2 == 0 else Color("#ab7a45"))

static func _mill(k: KLMeshKit) -> void:
	house(k, Vector2(6.4, 4.0), 3.0, Color("#c7a878"), Color("#80604a"), true)
	k.pole(Vector3(-2.2, 4.2, -0.8), 0.3, 3.0, Color("#8d9394"))
	for i in 5:
		k.add("sphere", Vector3(1.7 + (i % 3) * 0.6, 0.42 + (i / 3) * 0.42, 2.4), Vector3(0.36, 0.28, 0.3), Color("#e9dcb8"))

static func _barn(k: KLMeshKit) -> void:
	k.box(Vector3(0, 0.05, 0.6), Vector3(7.0, 0.1, 4.6), Color("#b99f68"))
	k.box(Vector3(0, 0.9, -1.0), Vector3(6.2, 1.6, 0.16), Color("#a8743f"), Vector3.ZERO, "wood")
	for x in [-3.0, 0.0, 3.0]:
		for z in [-1.0, 1.0]:
			k.box(Vector3(x, 1.0, z), Vector3(0.16, 2.0, 0.16), WOOD)
	k.roof(Vector3(0, 2.4, 0), Vector3(6.8, 0.9, 3.0), Color("#c9a558"))
	k.box(Vector3(-1.4, 0.35, 0.2), Vector3(2.0, 0.4, 0.5), WOOD)
	k.box(Vector3(-1.4, 0.52, 0.2), Vector3(1.8, 0.1, 0.36), Color("#e0c878"))

static func _mosque(k: KLMeshKit) -> void:
	var green := Color("#2f8262")
	k.box(Vector3(0, 0.15, 0.2), Vector3(7.8, 0.3, 7.2), Color("#e9e2d0"))
	k.box(Vector3(0, 1.9, -0.3), Vector3(6.6, 3.3, 5.4), Color("#f6f1e4"), Vector3.ZERO, "wall")
	k.box(Vector3(0, 3.65, -0.3), Vector3(7.2, 0.25, 6.0), green)
	k.pole(Vector3(0, 4.0, -0.3), 1.9, 0.6, Color("#f6f1e4"))
	k.ball(Vector3(0, 4.4, -0.3), 1.75, Color("#e0b950"))
	k.pole(Vector3(0, 6.4, -0.3), 0.05, 0.9, Color("#e0b950"))
	for x in [-2.0, 0.0, 2.0]:
		k.box(Vector3(x, 1.3, 2.42), Vector3(1.1, 2.0, 0.1), green)
		k.add("cylinder", Vector3(x, 2.3, 2.42), Vector3(0.55, 0.1, 0.55), green, Vector3(90, 0, 0))
	k.pole(Vector3(3.3, 3.4, 2.2), 0.35, 6.6, Color("#f6f1e4"))
	k.pole(Vector3(3.3, 5.6, 2.2), 0.55, 0.2, green)
	k.add("cone", Vector3(3.3, 7.2, 2.2), Vector3(0.5, 1.1, 0.5), green)

static func _school(k: KLMeshKit) -> void:
	house(k, Vector2(10.0, 4.0), 2.8, Color("#f5efdc"), Color("#a8523c"))
	k.box(Vector3(0, 0.75, 2.04), Vector3(10.02, 0.6, 0.06), Color("#c94f3a"))
	for x in [-1.6, 1.6]:
		window(k, Vector3(x, 1.65, 2.02))
	k.pole(Vector3(-5.4, 2.2, 2.6), 0.05, 4.4, Color("#e8e8e8"))
	k.box(Vector3(-4.95, 4.05, 2.6), Vector3(0.85, 0.27, 0.04), Color("#d8343a"))
	k.box(Vector3(-4.95, 3.78, 2.6), Vector3(0.85, 0.27, 0.04), Color("#ffffff"))

static func _pond(k: KLMeshKit) -> void:
	k.box(Vector3(0, 0.2, 2.6), Vector3(1.4, 0.12, 2.4), Color("#a87c4d"), Vector3.ZERO, "wood")
	for x in [-0.6, 0.6]:
		for z in [1.6, 3.6]:
			k.pole(Vector3(x, 0.25, z), 0.08, 0.6, WOOD)
	for i in 6:
		var angle := i * 1.05 + 3.3
		var at := Vector3(cos(angle) * 4.3, 0.4, sin(angle) * 2.6)
		k.pole(at, 0.03, 0.9, Color("#6a9a4a"))
		k.pole(at + Vector3(0.12, 0.35, 0), 0.06, 0.3, Color("#7a5236"))
	for at in [Vector3(-2.2, 0.12, 0.4), Vector3(1.9, 0.12, -1.0), Vector3(2.7, 0.12, 0.5)]:
		k.add("cylinder", at, Vector3(0.35, 0.03, 0.35), Color("#6fae55"))

static func _football(k: KLMeshKit) -> void:
	var white := Color("#f4f4ec")
	k.box(Vector3(0, 0.0, 0), Vector3(11.0, 0.05, 7.6), Color("#6ba64b"))
	for i in 5:
		k.box(Vector3(-4.4 + i * 2.2, 0.012, 0), Vector3(1.1, 0.05, 7.6), Color("#77b254"))
	for z in [-3.6, 3.6]:
		k.box(Vector3(0, 0.03, z), Vector3(10.6, 0.05, 0.09), white)
	for x in [-5.3, 0.0, 5.3]:
		k.box(Vector3(x, 0.03, 0), Vector3(0.09, 0.05, 7.2), white)
	for side in [-5.3, 5.3]:
		for z in [-1.2, 1.2]:
			k.pole(Vector3(side, 0.8, z), 0.06, 1.6, white)
		k.box(Vector3(side, 1.6, 0), Vector3(0.12, 0.12, 2.5), white)
	k.ball(Vector3(0.8, 0.2, 0.6), 0.17, white)

static func _volley(k: KLMeshKit) -> void:
	k.box(Vector3(0, 0.0, 0), Vector3(9.0, 0.06, 5.0), Color("#c9a873"))
	for z in [-2.3, 2.3]:
		k.box(Vector3(0, 0.02, z), Vector3(8.4, 0.05, 0.08), CREAM)
	for x in [-4.2, 4.2]:
		k.box(Vector3(x, 0.02, 0), Vector3(0.08, 0.05, 4.6), CREAM)
	for z in [-2.6, 2.6]:
		k.pole(Vector3(0, 1.1, z), 0.06, 2.2, WOOD)
	k.box(Vector3(0, 1.75, 0), Vector3(0.03, 0.6, 5.2), Color("#f2efe2"))

static func _garden(k: KLMeshKit, at: Vector3) -> void:
	k.box(at + Vector3(0, 0.05, 0), Vector3(2.0, 0.1, 0.8), Color("#7d6244"))
	for i in 5:
		k.ball(at + Vector3(-0.8 + i * 0.4, 0.26, 0), 0.19, LEAF[i % 3], "leaf")
		k.ball(at + Vector3(-0.8 + i * 0.4, 0.46, 0.05), 0.08, [Color("#e8694f"), Color("#f0c14a"), Color("#e58fb0")][i % 3])

static func _bench(k: KLMeshKit, at: Vector3) -> void:
	k.box(at + Vector3(0, 0.45, 0), Vector3(1.6, 0.1, 0.45), Color("#a5764a"))
	for x in [-0.65, 0.65]:
		k.box(at + Vector3(x, 0.22, 0), Vector3(0.1, 0.42, 0.4), Color("#4b5450"))

static func tree(k: KLMeshKit, at: Vector3, size := 1.0, kind := 0) -> void:
	var bark := Color("#7d5a3c")
	if kind == 1: # kelapa: batang melengkung, pelepah bertingkat
		var top := at
		for i in 6:
			top = at + Vector3(sin(i * 0.22) * 0.35, 0.35 + i * 0.62, 0) * size
			k.pole(top, (0.19 - i * 0.012) * size, 0.7 * size, bark.lightened(0.08 * (i % 2)), Vector3(0, 0, -6), "wood")
		for i in 9:
			var angle := i * 40.0 + 12.0
			var direction := Vector3(sin(deg_to_rad(angle)), 0, cos(deg_to_rad(angle)))
			var tint: Color = LEAF[i % 3]
			k.box(top + (direction * 0.5 + Vector3(0, 0.5, 0)) * size, Vector3(0.4, 0.05, 1.05) * size, tint, Vector3(-12, angle, 0), "leaf")
			k.box(top + (direction * 1.36 + Vector3(0, 0.4, 0)) * size, Vector3(0.34, 0.05, 0.9) * size, tint.lightened(0.05), Vector3(26, angle, 0), "leaf")
			k.box(top + (direction * 1.95 + Vector3(0, 0.02, 0)) * size, Vector3(0.18, 0.05, 0.6) * size, tint.lightened(0.1), Vector3(50, angle, 0), "leaf")
		for i in 3:
			k.ball(top + Vector3(sin(i * 2.1) * 0.2, 0.22, cos(i * 2.1) * 0.2) * size, 0.15 * size, Color("#8aa044"))
		return
	k.add("cone", at + Vector3(0, 0.3, 0) * size, Vector3(0.36, 0.7, 0.36) * size, bark, Vector3.ZERO, "wood")
	k.pole(at + Vector3(0, 0.95 * size, 0), 0.15 * size, 1.9 * size, bark, Vector3.ZERO, "wood")
	if kind == 2: # pisang
		for i in 8:
			var angle := i * 45.0
			var direction := Vector3(sin(deg_to_rad(angle)), 0, cos(deg_to_rad(angle)))
			k.add("blob", at + (direction * 0.72 + Vector3(0, 2.15 + (i % 2) * 0.3, 0)) * size, Vector3(0.24, 0.05, 0.95) * size, Color("#7dbb4a"), Vector3(14, angle, 0), "leaf")
		k.add("capsule", at + Vector3(0.28, 1.6, 0.28) * size, Vector3(0.3, 0.24, 0.3) * size, Color("#f0cc4a"))
		return
	var base: Color = [LEAF[0], Color("#6a9f3f"), Color("#4a8f58")][int(absf(at.x * 3.0 + at.z)) % 3]
	for clump in [[0.0, 2.55, 0.0, 1.05], [-0.72, 2.2, 0.28, 0.72], [0.7, 2.3, 0.15, 0.74], [0.1, 2.15, 0.72, 0.66], [-0.1, 2.3, -0.7, 0.7], [0.12, 3.25, 0.05, 0.7], [-0.45, 2.95, 0.3, 0.52]]:
		k.add("blob", at + Vector3(clump[0], clump[1], clump[2]) * size, Vector3(1.0, 0.86, 1.0) * clump[3] * size, base.lightened(clump[1] * 0.05 - 0.1), Vector3(0, clump[0] * 90, 0), "leaf")
	if int(absf(at.x)) % 4 == 0: # mangga
		for i in 6:
			k.ball(at + Vector3(cos(i * 1.1) * 0.95, 1.95 + (i % 3) * 0.35, sin(i * 1.1) * 0.95) * size, 0.1 * size, Color("#f2a83c"))

static func bush(k: KLMeshKit, at: Vector3, size: float, flowers: bool) -> void:
	for i in 3:
		k.add("blob", at + Vector3(cos(i * 2.1) * 0.24, 0.2, sin(i * 2.1) * 0.24) * size, Vector3(0.36, 0.32, 0.36) * size, LEAF[i], Vector3.ZERO, "leaf")
	if flowers:
		var tint: Color = [Color("#ff7d6b"), Color("#ffd65c"), Color("#f7a8cf"), Color("#ffffff")][int(absf(at.x)) % 4]
		for i in 6:
			k.ball(at + Vector3(cos(i * 1.05) * 0.4, 0.34 + (i % 2) * 0.12, sin(i * 1.05) * 0.4) * size, 0.065, tint)

static func _vegetation(k: KLMeshKit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var trees := KLMap.trees()
	for i in trees.size():
		tree(k, v3(trees[i]), rng.randf_range(0.85, 1.15), [0, 0, 2, 1][i % 4])
	# Hutan pinggir desa supaya batas peta terasa alami.
	for i in 120:
		var x := rng.randf_range(-84, 84)
		var z := rng.randf_range(23.5, 34) * (1.0 if i % 2 == 0 else -1.0)
		if i % 6 == 0:
			x = rng.randf_range(66.5, 84) * (1.0 if i % 12 == 0 else -1.0)
			z = rng.randf_range(-22, 22)
		if KLMap.river_distance(Vector2(x, z)) > 2.5:
			tree(k, Vector3(x, 0, z), rng.randf_range(0.9, 1.5), 1 if i % 5 == 0 else 0)
	for i in 200:
		var p := Vector2(rng.randf_range(-62, 62), rng.randf_range(-20, 20))
		if not KLMap.is_buildable(p, 0.35):
			continue
		if i % 4 == 0:
			k.add("blob", v3(p, 0.1), Vector3(0.34, 0.24, 0.28) * rng.randf_range(0.6, 1.2), Color("#a7a59a"), Vector3(0, i * 37, 0))
		else:
			bush(k, v3(p), rng.randf_range(0.7, 1.2), i % 2 == 0)
	# Teratai & ilalang di tepi sungai.
	for i in 90:
		var x := rng.randf_range(-66, 66)
		var side := 1.0 if i % 2 == 0 else -1.0
		var z := KLMap.river_z(x) + side * rng.randf_range(1.15, 1.5)
		if KLMap.on_bridge(Vector2(x, 0), -0.8):
			continue
		for n in 3:
			var h := rng.randf_range(0.5, 0.95)
			var at := Vector3(x + n * 0.13, h * 0.5, z + (n % 2) * 0.12)
			k.add("cone", at, Vector3(0.05, h, 0.05), Color("#86ab4c"), Vector3(0, 0, n * 7 - 7), "leaf")
			if n == 1:
				k.add("capsule", at + Vector3(0, h * 0.5, 0), Vector3(0.09, 0.13, 0.09), Color("#8a5d38"))

static func _street_furniture(k: KLMeshKit) -> void:
	for city in LAMPS:
		var at := v3(KLMap.to_world(city))
		k.pole(at + Vector3(0, 1.7, 0), 0.06, 3.4, Color("#46504c"))
		k.box(at + Vector3(0.3, 3.4, 0), Vector3(0.7, 0.07, 0.07), Color("#46504c"))
		k.ball(at + Vector3(0.62, 3.26, 0), 0.16, Color("#fff0c4"), "glow")
	_bench(k, v3(KLMap.to_world(Vector2(-42, -26))))
	_bench(k, v3(KLMap.to_world(Vector2(181, 41))))
	# Gapura desa di ujung barat jalan utama.
	k.origin = v3(KLMap.to_world(Vector2(-109, -5.5)))
	for z in [-1.9, 1.9]:
		k.box(Vector3(0, 1.5, z), Vector3(0.7, 3.0, 0.7), Color("#c9704a"))
		k.add("cone", Vector3(0, 3.4, z), Vector3(0.6, 0.9, 0.6), Color("#8f4630"))
	k.box(Vector3(0, 3.0, 0), Vector3(0.4, 0.5, 4.2), Color("#8f4630"))
	k.origin = Vector3.ZERO

static func car(k: KLMeshKit, paint: Color) -> void:
	k.box(Vector3(0, 0.6, 0), Vector3(1.35, 0.5, 2.7), paint)
	k.box(Vector3(0, 1.05, -0.2), Vector3(1.2, 0.5, 1.5), GLASS.darkened(0.3))
	k.box(Vector3(0, 1.33, -0.2), Vector3(1.25, 0.08, 1.55), paint)
	for x in [-0.66, 0.66]:
		for z in [-0.85, 0.85]:
			k.pole(Vector3(x, 0.34, z), 0.34, 0.2, Color("#222426"), Vector3(0, 0, 90))
	for x in [-0.45, 0.45]:
		k.box(Vector3(x, 0.66, 1.36), Vector3(0.26, 0.16, 0.04), Color("#fff2c0"))

# --- Bagian yang berubah mengikuti progres pemain -------------------------

static func player_home(k: KLMeshKit, home_id: String, level: int) -> void:
	match home_id:
		"small_house": house(k, Vector2(5.6, 3.8), 2.6, Color("#f0dcae"), Color("#a94c38"))
		"modern_house": house(k, Vector2(6.0, 4.2), 3.2, Color("#eef0ee"), Color("#4d6272"))
		"luxury_house":
			house(k, Vector2(6.0, 4.2), 4.4, Color("#fbf6ea"), Color("#8b3f3a"))
			for x in [-2.6, 2.6]:
				k.pole(Vector3(x, 2.2, 2.6), 0.14, 4.0, Color("#e0c26a"))
			for x in [-1.8, 1.8]:
				window(k, Vector3(x, 3.4, 2.12))
		_: house(k, Vector2(5.2, 3.6), 2.3, Color("#cfa877"), Color("#a05f42"), true)
	if level >= 2:
		_garden(k, Vector3(2.0, 0, 2.75))
	if level >= 3:
		_garden(k, Vector3(-2.0, 0, 2.75))
	if level >= 4:
		_bench(k, Vector3(-3.6, 0, 1.5))

static func player_warung(k: KLMeshKit, level: int) -> void:
	if level <= 0:
		k.box(Vector3(0, 0.03, 0), Vector3(6.0, 0.06, 4.6), Color("#b7a06f"))
		for x in [-2.9, 2.9]:
			for z in [-2.2, 2.2]:
				k.box(Vector3(x, 0.35, z), Vector3(0.12, 0.7, 0.12), WOOD)
		k.box(Vector3(0, 0.65, 1.4), Vector3(0.12, 1.3, 0.12), WOOD)
		k.box(Vector3(0, 1.4, 1.45), Vector3(2.2, 0.8, 0.1), CREAM)
		return
	var width := 4.4 + level * 0.32
	house(k, Vector2(width, 3.8), 2.4 + level * 0.12, Color("#f0c27a"), Color("#3f7f8c") if level >= 3 else Color("#9a5a3a"))
	_awning(k, 2.45, 2.55, width, Color("#2f8f7b"), CREAM)
	k.box(Vector3(1.4, 0.7, 2.3), Vector3(1.7, 0.9, 0.5), WOOD)
	for i in mini(5, level + 1):
		k.box(Vector3(0.8 + i * 0.3, 1.25, 2.3), Vector3(0.2, 0.28, 0.2), [Color("#d9503f"), Color("#efc04b"), Color("#4f9fb5"), Color("#6fae55"), CREAM][i])

static func crop(k: KLMeshKit, growth: float, watered: bool) -> void:
	if watered:
		k.box(Vector3(0, 0.1, 0), Vector3(KLMap.PLOT_SIZE.x - 0.1, 0.06, KLMap.PLOT_SIZE.y - 0.1), Color("#4b3a29"))
	var ripe := growth >= 1.0
	var height := lerpf(0.18, 0.85, growth)
	var color := Color("#dcb84a") if ripe else Color("#6bab3f").lerp(Color("#a9bb48"), growth * 0.6)
	for x in 5:
		for z in 8:
			var at := Vector3(-0.76 + x * 0.38, 0.1 + height * 0.5, -1.5 + z * 0.43)
			k.add("cone", at, Vector3(0.13, height, 0.13), color, Vector3(0, 0, (x % 3 - 1) * 5), "leaf")
			if ripe:
				k.ball(at + Vector3(0.05, height * 0.45, 0), 0.08, Color("#f0d06a"))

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
					k.ball(Vector3(-1.2 + x * 0.6, 0.28, -1.0 + z * 0.66), 0.22, LEAF[(x + z) % 3], "leaf")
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
