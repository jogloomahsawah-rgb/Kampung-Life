extends SceneTree

# Memanggang data kota supaya HP tidak perlu menghitungnya. Jalankan ulang setiap kali tata letak berubah:
#   godot --headless -s res://tools/panggang_kota.gd -- bandung
# Hasil: data/kota/<id>.kota berisi kapling, tiang, pohon; kota selain Sukaraja juga gambar tanah (WebP) dan papan nama.
# a: jarak bertanda (-3..3 m -> 0..1) R jalan tanah, G aspal, B air, A konblok.
# b: R benda padat, G petak sawah, B lantai kota (beton), A sisa.
const PER_METER := 2

var _trees := {}

func _initialize() -> void:
	var id := OS.get_cmdline_user_args()[0]
	ProjectSettings.set_setting("rendering/textures/webp_compression/compression_method", 6)
	ProjectSettings.set_setting("rendering/textures/webp_compression/lossless_compression_factor", 100.0)
	KLMap.ignore_baked = true
	KLMap.use(id)
	KLMap.prepare()
	var result := {"kapling": Array(KLMap.lots()).duplicate(true), "tiang": Array(KLMap.poles()).duplicate(true), "pohon": PackedVector2Array(KLMap.trees())}
	if id != KLKota.AWAL:
		_paint(result)
		var signs := Image.load_from_file("res://tools/art/papan/%s.png" % id)
		signs.convert(Image.FORMAT_RGB8)
		result["papan"] = signs.save_webp_to_buffer(true, 0.72)
	var path := "res://data/kota/%s.kota" % id
	FileAccess.open(path, FileAccess.WRITE).store_var(result)
	print("PANGGANG %s %d kapling %d tiang %d pohon %d byte" % [id, result.kapling.size(), result.tiang.size(), result.pohon.size(), FileAccess.get_file_as_bytes(path).size()])
	quit()

func _paint(result: Dictionary) -> void:
	for tree in KLMap.trees():
		for x in range(-1, 2):
			for y in range(-1, 2):
				var key := Vector2i((tree / 4.0).floor()) + Vector2i(x, y)
				if not _trees.has(key):
					_trees[key] = []
				_trees[key].append(tree)
	var trails := []
	for data in KLMap.PLACES.values() + KLMap.HOMES + KLMap.lots():
		if not KLMap.in_city(data.at):
			var door := KLMap.door(data) - KLMap.facing(data.yaw) * 1.4
			trails.append([door, _nearest_road(door)])
	var size := Vector2i(KLMap.AREA) * PER_METER
	var a := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var b := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for y in size.y:
		for x in size.x:
			var p := (Vector2(x, y) + Vector2(0.5, 0.5)) / PER_METER - KLMap.AREA * 0.5
			var dirt := KLMap.road_distance(p, false, "dirt")
			for trail in trails:
				if absf(p.x - trail[0].x) < 24.0 and absf(p.y - trail[0].y) < 24.0:
					dirt = minf(dirt, p.distance_to(Geometry2D.get_closest_point_to_segment(p, trail[0], trail[1])) - 0.75)
			dirt = minf(dirt, KLMap.rect_distance(KLMap.COURT, p))
			var asphalt := KLMap.road_distance(p, false, "asphalt")
			var paving := KLMap.road_distance(p, false, "paving")
			if KLMap.river_distance(p) < KLMap.RIVER_HALF + 0.8:
				dirt = 3.0 # jembatan digambar sendiri
				asphalt = 3.0
				paving = 3.0
			var solid := KLMap.box_distance(p)
			for tree in _trees.get(Vector2i((p / 4.0).floor()), []):
				solid = minf(solid, p.distance_to(tree) - 0.15)
			var paddy := 3.0
			for field in KLMap.PADDIES:
				paddy = minf(paddy, KLMap.rect_distance(field, p))
			for i in KLFarmSystem.PLOTS.size():
				paddy = minf(paddy, KLMap.rect_distance({"at": KLMap.plot_center(i), "yaw": 0.0, "size": KLMap.PLOT_SIZE}, p))
			var park := KLMap.rect_distance(KLMap.PARK, p)
			var town := maxf(1.5 - KLMap.inland(p), -park)
			# Jalan setapak menyilang alun-alun.
			var q := KLMap.local(KLMap.PARK, p)
			if park < 0.0:
				paving = minf(paving, minf(minf(absf(q.x), absf(q.y)) - 1.6, absf(q.length() - 6.5) - 1.3))
			for yard in [["Pasar Desa", Vector2(21, 14)], ["Mal Sukaraja", Vector2(33, 20)]]:
				var place: Dictionary = KLMap.PLACES[yard[0]]
				paving = minf(paving, KLMap.rect_distance({"at": place.at, "yaw": place.yaw, "size": yard[1]}, p))
			a.set_pixel(x, y, Color(_pack(dirt), _pack(asphalt), _pack(KLMap.water_distance(p)), _pack(paving)))
			b.set_pixel(x, y, Color(_pack(solid), _pack(paddy), _pack(town), 1.0))
	result["a"] = a.save_webp_to_buffer(false)
	result["b"] = b.save_webp_to_buffer(false)

func _pack(d: float) -> float:
	return clampf(roundf((d / 6.0 + 0.5) * 64.0) / 64.0, 0.0, 1.0) # selisih 9 cm tidak terlihat, berkas jauh lebih kecil

func _nearest_road(p: Vector2) -> Vector2:
	var best := p
	var distance := 22.0
	for path in KLMap.paths():
		for i in path.size() - 1:
			var q := Geometry2D.get_closest_point_to_segment(p, path[i], path[i + 1])
			if p.distance_to(q) < distance:
				distance = p.distance_to(q)
				best = q
	return best
