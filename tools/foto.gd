extends SceneTree

# Foto layar untuk memeriksa tampilan: xvfb-run godot --path . -s res://tools/foto.gd -- <kelompok>
# Hasil di build/foto/*.webp; dengan argumen "cetak" juga ditulis ke keluaran sebagai base64.
var app: Node
var _print := false

func _initialize() -> void:
	_run.call_deferred()

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute("res://build/foto")
	image.save_webp("res://build/foto/%s.webp" % name, true, 0.72)
	if _print:
		var text := Marshalls.raw_to_base64(image.save_webp_to_buffer(true, 0.72))
		for i in range(0, text.length(), 8000):
			print("FOTO ", name, " ", text.substr(i, 8000))

func _size(w: int, h: int) -> void:
	root.size = Vector2i(w, h)
	await _frames(3)

func _look(at: Vector2, toward: Vector2) -> void:
	var g = app.game
	g.leave_room()
	g.player_pos = KLMap.slide(at, Vector2.ZERO)
	g.view.place_player(g.player_pos, (toward - at).normalized() * 0.001, true)
	g.view.avatar.rotation.y = atan2(toward.x - at.x, toward.y - at.y)
	g.view.yaw = g.view.avatar.rotation.y
	g.view._update_camera(1.0)
	await _frames(4)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_print = "cetak" in args
	var part := args[0] if not args.is_empty() else "menu"
	KLGameState.new().free()
	app = load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	app.state.save_path = "user://foto.json"
	await _size(1024, 576)
	if part == "menu":
		await _shot("menu-awal")
		while not app.view.built:
			await process_frame
		await _frames(20)
		await _shot("menu-jadi")
		app.auth._show(app.auth.new_panel)
		await _frames(3)
		await _shot("tokoh")
		app.auth._show(app.auth.city_panel)
		app.auth._pick_city("bandung")
		await _frames(3)
		await _shot("kota-awal-datar")
		await _size(560, 996)
		await _shot("kota-awal-tegak")
		app.auth._show(app.auth.home_panel)
		await _frames(3)
		await _shot("menu-tegak")
		quit()
		return
	var id := part
	app.auth.city = id
	app.auth._new_game()
	await _frames(4)
	if is_instance_valid(app.loading):
		await _shot(id + "-muat")
	while not is_instance_valid(app.game):
		await process_frame
	await _frames(40)
	var g = app.game
	g.life.running = false
	await _shot(id + "-awal")
	for spot in [["jalan", 1, 40.0], ["gapura", 0, KLMap.GATE - 16.0]]:
		var here: Array = KLMap._along(KLMap.paths()[spot[1]], spot[2])
		await _look(here[0], here[0] + here[1] * 5.0)
		await _shot("%s-%s" % [id, spot[0]])
	for place in ["Alun-alun", "Masjid", "Pasar Desa"]:
		var data: Dictionary = KLMap.PLACES[place]
		var at: Vector2 = data.at + KLMap.facing(data.yaw) * (data.size.y * 0.5 + (11.0 if place != "Alun-alun" else KLMap.PARK.size.y * 0.4))
		await _look(at, data.at)
		await _shot("%s-%s" % [id, place.to_lower().replace(" ", "-")])
	if not id in ["sukaraja", "bandung"]: # tampilan menu sama di semua kota
		g.open_page("travel")
		await _frames(4)
		await _shot(id + "-peta")
		if id == "jakarta":
			g.panel.close()
			var rail := KLMap.rail()
			await _look(rail[rail.size() / 2] + Vector2(-16, 0), rail[rail.size() / 2] + Vector2(0, -14))
			await _shot(id + "-rel")
		quit()
		return
	await _look(KLMap.entrance("Sawah"), KLMap.plot_center(0))
	await _shot(id + "-sawah")
	g.open_page("phone")
	await _frames(4)
	await _shot(id + "-hp")
	g.open_page("bag")
	await _frames(4)
	await _shot(id + "-tas")
	g.panel.close()
	g.open_page("travel")
	await _frames(4)
	await _shot(id + "-peta")
	g.open_page("java")
	g.panel._far_city = "surabaya" if id != "surabaya" else "serang"
	g.panel.refresh()
	await _frames(4)
	await _shot(id + "-rantau")
	await _size(560, 996)
	await _shot(id + "-rantau-tegak")
	g.panel.close()
	g.open_page("phone")
	await _frames(4)
	await _shot(id + "-hp-tegak")
	g.panel.close()
	g.hud.set_touch(true)
	g.controls._used_touch = true
	g.controls.queue_redraw()
	await _frames(4)
	await _shot(id + "-tegak")
	await _size(1024, 576)
	await _shot(id + "-sentuh")
	quit()
