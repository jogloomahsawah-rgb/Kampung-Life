extends SceneTree

# Memanggang peta tanah dari KLMap. Jalankan ulang setiap kali tata letak berubah:
#   for i in 0 1 2 3; do godot --headless -s res://tools/bake_ground.gd -- $i 4 & done; wait
#   godot --headless -s res://tools/bake_ground.gd -- gabung 4
# tanah_a: jarak bertanda (-3..3 m -> 0..1) R jalan tanah, G aspal, B air, A konblok.
# tanah_b: R benda padat, G petak sawah, B lantai kota (beton), A sisa.
const PER_METER := 4

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var size := Vector2i(KLMap.AREA) * PER_METER
	var parts := int(args[1])
	if args[0] == "gabung":
		for name in ["a", "b"]:
			var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
			for part in parts:
				var piece := Image.load_from_file("user://tanah_%s%d.png" % [name, part])
				piece.convert(Image.FORMAT_RGBA8)
				img.blit_rect(piece, Rect2i(Vector2i.ZERO, piece.get_size()), Vector2i(0, size.y / parts * part))
			img.save_png("res://assets/ground/tanah_%s.png" % name)
		quit()
		return
	KLMap.prepare()
	var trails := []
	for data in KLMap.PLACES.values() + KLMap.HOMES + KLMap.lots():
		if data.at.x < KLMap.CITY_X:
			var door := KLMap.door(data) - KLMap.facing(data.yaw) * 1.4
			trails.append([door, _nearest_road(door)])
	var part := int(args[0])
	var rows := size.y / parts
	var a := Image.create(size.x, rows, false, Image.FORMAT_RGBA8)
	var b := Image.create(size.x, rows, false, Image.FORMAT_RGBA8)
	for y in rows:
		for x in size.x:
			var p := (Vector2(x, y + rows * part) + Vector2(0.5, 0.5)) / PER_METER - KLMap.AREA * 0.5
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
			for tree in KLMap.trees():
				solid = minf(solid, p.distance_to(tree) - 0.15)
			var paddy := 3.0
			for field in KLMap.PADDIES:
				paddy = minf(paddy, KLMap.rect_distance(field, p))
			for i in KLFarmSystem.PLOTS.size():
				paddy = minf(paddy, KLMap.rect_distance({"at": KLMap.plot_center(i), "yaw": 0.0, "size": KLMap.PLOT_SIZE}, p))
			var park := KLMap.rect_distance(KLMap.PARK, p)
			var town := maxf(KLMap.CITY_X + 1.5 - p.x, -park)
			# Jalan setapak menyilang alun-alun.
			var q := p - (KLMap.PARK.at as Vector2)
			if park < 0.0:
				paving = minf(paving, minf(minf(absf(q.x), absf(q.y)) - 1.6, absf(q.length() - 6.5) - 1.3))
			var market := KLMap.rect_distance({"at": KLMap.PLACES["Pasar Desa"].at, "yaw": 0.0, "size": Vector2(21, 14)}, p)
			paving = minf(paving, minf(market, KLMap.rect_distance({"at": KLMap.PLACES["Mal Sukaraja"].at, "yaw": 0.0, "size": Vector2(33, 20)}, p)))
			a.set_pixel(x, y, Color(_pack(dirt), _pack(asphalt), _pack(KLMap.water_distance(p)), _pack(paving)))
			b.set_pixel(x, y, Color(_pack(solid), _pack(paddy), _pack(town), 1.0))
	a.save_png("user://tanah_a%d.png" % part)
	b.save_png("user://tanah_b%d.png" % part)
	quit()

func _pack(d: float) -> float:
	return clampf(d / 6.0 + 0.5, 0.0, 1.0)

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
