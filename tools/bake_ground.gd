extends SceneTree

# Memanggang peta tanah dari KLMap. Jalankan ulang setiap kali tata letak desa berubah:
#   godot --headless --path . --script res://tools/bake_ground.gd
# Kanal = jarak bertanda (-2..2 m -> 0..1): R jalan tanah, G aspal, B air, A benda padat.
const SIZE := Vector2i(1088, 384)
const AREA := Vector2(136, 48)

func _initialize() -> void:
	var img := Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	var solids := KLMap.solids()
	var pond := KLMap.to_world(KLMap.PLACES["Embung"].at)
	solids = solids.filter(func(r): return not r.has_point(pond))
	for i in KLFarmSystem.PLOTS.size():
		solids.append(Rect2(KLMap.plot_center(i) - KLMap.PLOT_SIZE * 0.5, KLMap.PLOT_SIZE).grow(0.1))
	var dirt: Array[Rect2] = []
	var asphalt: Array[Rect2] = []
	var z0 := KLMap.to_world(Vector2(0, -58)).y
	var z1 := KLMap.to_world(Vector2(0, 47.5)).y
	for x in KLMap.ROADS_X:
		var half := KLMap.road_half(x)
		(asphalt if x in KLMap.MAIN_ROADS_X else dirt).append(Rect2(KLMap.to_world(Vector2(x, 0)).x - half, z0, half * 2, z1 - z0))
	for road in KLMap.ROADS_Z:
		var a := KLMap.to_world(Vector2(road[1], road[0]))
		var b := KLMap.to_world(Vector2(road[2], road[0]))
		var half := 0.95 if road[3] else 0.65
		(asphalt if road[3] else dirt).append(Rect2(a.x - 0.65, a.y - half, b.x - a.x + 1.3, half * 2))
	# Jalan setapak dari pintu ke jalan terdekat di selatannya.
	for place in KLMap.PLACES:
		var at := KLMap.entrance(place)
		var goal := KLMap.to_world(Vector2(0, -21 if at.y < 0 else 47.5)).y
		dirt.append(Rect2(at.x - 0.5, at.y - 1.0, 1.0, goal - at.y + 1.0))
	for y in SIZE.y:
		for x in SIZE.x:
			var p := (Vector2(x + 0.5, y + 0.5) / Vector2(SIZE) - Vector2(0.5, 0.5)) * AREA
			var water := KLMap.river_distance(p) - KLMap.RIVER_HALF
			var q := (p - pond) / Vector2(4.6, 2.9)
			water = minf(water, (q.length() - 1.0) * 2.9)
			var solid := _near(p, solids)
			for tree in KLMap.trees():
				solid = minf(solid, p.distance_to(tree) - 0.1)
			img.set_pixel(x, y, Color(_pack(_near(p, dirt)), _pack(_near(p, asphalt)), _pack(water), _pack(solid)))
	img.save_png("res://assets/ground/ground_map.png")
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	noise.fractal_octaves = 4
	var broad := noise.get_seamless_image(256, 256)
	noise.seed = 9
	noise.frequency = 0.09
	var fine := noise.get_seamless_image(256, 256)
	var out := Image.create(256, 256, false, Image.FORMAT_RGB8)
	for y in 256:
		for x in 256:
			out.set_pixel(x, y, Color(broad.get_pixel(x, y).r, fine.get_pixel(x, y).r, 0))
	out.save_png("res://assets/ground/noise.png")
	quit()

func _pack(d: float) -> float:
	return clampf(d * 0.25 + 0.5, 0.0, 1.0)

func _near(p: Vector2, rects: Array[Rect2]) -> float:
	var best := 9.0
	for r in rects:
		var d := (p - r.get_center()).abs() - r.size * 0.5
		best = minf(best, Vector2(maxf(d.x, 0), maxf(d.y, 0)).length() + minf(maxf(d.x, d.y), 0.0))
	return best
