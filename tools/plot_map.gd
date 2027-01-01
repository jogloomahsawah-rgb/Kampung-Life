extends SceneTree
# Gambar denah untuk memeriksa tata letak: godot --headless -s res://tools/plot_map.gd -- keluaran.png
func _initialize() -> void:
	var t := Time.get_ticks_msec()
	KLMap.prepare()
	print("siap %d ms, bangunan %d, lot %d, pohon %d, tiang %d" % [Time.get_ticks_msec() - t, KLMap.solids().size(), KLMap.lots().size(), KLMap.trees().size(), KLMap.poles().size()])
	var k := 4
	var img := Image.create(int(KLMap.AREA.x) * k, int(KLMap.AREA.y) * k, false, Image.FORMAT_RGB8)
	var rows := []
	rows.resize(img.get_height())
	var width := img.get_width()
	var task := WorkerThreadPool.add_group_task(func(y): rows[y] = _row(y, width, k), rows.size())
	WorkerThreadPool.wait_for_group_task_completion(task)
	for y in rows.size():
		for x in width: img.set_pixel(x, y, rows[y][x])
	for tree in KLMap.trees(): _dot(img, tree, k, Color("#1f5a2a"), 4)
	for pole in KLMap.poles(): _dot(img, pole.at, k, Color.YELLOW, 2)
	for place in KLMap.location_names(): _dot(img, KLMap.entrance(place), k, Color.MAGENTA, 5)
	for place in KLMap.PLACES: _dot(img, KLMap.PLACES[place].at, k, Color.WHITE, 6)
	img.save_png(OS.get_cmdline_user_args()[0])
	quit()
func _row(y: int, width: int, k: int) -> PackedColorArray:
	var row := PackedColorArray()
	for x in width:
		var p := Vector2(x + 0.5, y + 0.5) / k - KLMap.AREA * 0.5
		var c := Color("#7da65a") if not KLMap.in_city(p) else Color("#a9a894")
		if KLMap.in_yard(p): c = Color("#a8c860")
		if KLMap.water_distance(p) < 0: c = Color("#4d9db4")
		var d := KLMap.road_distance(p)
		if d < 0: c = Color("#d8d0c0")
		if KLMap.road_distance(p, false) < 0: c = Color("#d9b27c")
		if KLMap.road_distance(p, false, "asphalt") < 0: c = Color("#55585c")
		if KLMap.box_distance(p) < 0: c = Color("#b5543a")
		row.append(c)
	return row

func _dot(img: Image, p: Vector2, k: int, c: Color, r: int) -> void:
	var at := Vector2i((p + KLMap.AREA * 0.5) * k)
	img.fill_rect(Rect2i(at - Vector2i(r, r), Vector2i(r, r) * 2), c)
