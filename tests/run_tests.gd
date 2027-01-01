extends SceneTree

# Jalankan: godot --headless --path . --fixed-fps 60 --script res://tests/run_tests.gd
# Tambahkan "-- peta" atau "-- main" untuk menjalankan separuhnya saja (bisa paralel, pakai HOME berbeda).
# Tes memakai file save terpisah, jadi save asli tidak tersentuh.
const TEST_SAVE := "user://test_save.json"
var failures := 0
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("GAGAL: [%s] %s" % [KLMap.city_id, what])

func frames(count: int) -> void:
	for i in count:
		await process_frame

func _run() -> void:
	_clean(TEST_SAVE)
	KLVillage3DView.sliced = false
	var part := " ".join(OS.get_cmdline_user_args())
	if part.begins_with("kota"):
		for id in part.trim_prefix("kota").strip_edges().split(" "):
			_test_city(id)
	elif part != "main":
		_test_city(KLKota.AWAL)
		_test_relocation()
		await _test_sliced()
	if part in ["", "main"]:
		_test_money()
		_test_save()
		_test_backup()
		_test_archive()
		_test_login()
		await _test_menu()
		await _test_touch()
		_test_economy()
		_test_java()
		_test_rooms()
		_test_characters()
		await _test_game()
	_clean(TEST_SAVE)
	print("%d pemeriksaan, %d gagal" % [checks, failures])
	if failures == 0:
		print("SEMUA TES LULUS")
	quit(1 if failures > 0 else 0)

func _clean(path: String) -> void:
	for ending in ["", ".bak", ".new", ".lama", ".lama.new", ".login", ".login.new"]:
		if FileAccess.file_exists(path + ending):
			DirAccess.remove_absolute(path + ending)

func _test_money() -> void:
	check(KLGameState.money(1250000) == "Rp1.250.000", "format jutaan")
	check(KLGameState.money(950) == "Rp950", "format ratusan")
	check(KLGameState.money(-1000) == "-Rp1.000", "format negatif")

func _test_backup() -> void:
	var a := KLGameState.new()
	a.save_path = "user://test_backup.json"
	a.cash = 111
	check(a.save_local(), "save pertama")
	a.cash = 222
	check(a.save_local(), "save kedua")
	check(int(a.read_local().cash) == 222, "save terbaru dipakai")
	var f := FileAccess.open(a.save_path, FileAccess.WRITE)
	f.store_string("{rusak")
	f.close()
	check(a.load_local() and a.cash == 111, "save rusak memakai cadangan")
	check(a.save_local() and int(a._read(a.save_path + ".bak").cash) == 111, "file rusak tidak menimpa cadangan")
	for ending in ["", ".bak"]:
		DirAccess.remove_absolute(a.save_path + ending)
	a.free()

func _test_archive() -> void:
	const PATH := "user://test_archive.json"
	_clean(PATH)
	var a := KLGameState.new()
	a.save_path = PATH
	a.day = 50
	a.cash = 777
	a.cloud_stamp = "waktu-50"
	a.save_local()
	check(a.archive_save(), "cadangan ditulis")
	a.reset()
	check(a.cloud_stamp.is_empty(), "permainan baru tidak dianggap sama dengan isi cloud")
	for i in 5:
		a.save_local()
	check(int(a.read_archive().day) == 50, "simpan otomatis tidak menimpa cadangan")
	a.archive_save()
	check(int(a.read_archive().day) == 50, "permainan hari pertama tidak menggusur cadangan")
	check(a.restore_archive() and a.day == 50 and a.cash == 777 and a.cloud_stamp == "waktu-50", "permainan sebelumnya kembali utuh")
	check(int(a.read_local().day) == 50 and int(a.read_archive().day) == 1, "pemulihan menukar, tidak menghapus")
	_clean(PATH)
	check(a.archive_save() and not a.restore_archive(), "tanpa save: tidak ada cadangan")
	a.free()

func _test_login() -> void:
	const PATH := "user://test_login.json"
	_clean(PATH)
	var a := KLGameState.new()
	a.save_path = PATH
	a.uid = "u1"
	a.email = "a@contoh.id"
	a.refresh_token = "rahasia"
	a.save_login()
	check(not JSON.stringify(a.to_dict()).contains("rahasia"), "tanda login tidak ikut dalam save")
	var b := KLGameState.new()
	b.save_path = PATH
	b.load_login()
	check(b.uid == "u1" and b.email == "a@contoh.id" and b.refresh_token == "rahasia", "login diingat setelah aplikasi dibuka ulang")
	b.reset()
	check(b.uid == "u1", "permainan baru tidak mengeluarkan akun")
	b.forget_login()
	var c := KLGameState.new()
	c.save_path = PATH
	c.load_login()
	check(c.uid.is_empty() and c.refresh_token.is_empty(), "logout menghapus login dari perangkat")
	check(KLFirebaseService.precondition("") == "?currentDocument.exists=false", "cloud kosong: hanya boleh membuat baru")
	check(KLFirebaseService.precondition("2027-01-01T00:00:00.123456Z") == "?currentDocument.updateTime=2027-01-01T00%3A00%3A00.123456Z", "cloud hanya ditimpa bila belum berubah")
	check(KLFirebaseService.is_conflict({"code": 400, "data": {"error": {"status": "FAILED_PRECONDITION"}}}), "cloud yang berubah dikenali")
	check(not KLFirebaseService.is_conflict({"code": 403, "data": {"error": {"status": "PERMISSION_DENIED"}}}) and not KLFirebaseService.is_conflict({"code": 0, "data": {}}), "gagal lain bukan bentrok")
	for s in [a, b, c]:
		s.free()
	_clean(PATH)

func _test_menu() -> void:
	const PATH := "user://test_menu.json"
	_clean(PATH)
	var s := KLGameState.new()
	s.save_path = PATH
	s.player_name = "Lama"
	s.day = 50
	s.save_local()
	var auth := KLAuthScreen.new()
	auth.setup(s)
	var started := [0]
	auth.start_requested.connect(func(): started[0] += 1)
	root.add_child(auth)
	await frames(2)
	auth._show(auth.new_panel)
	auth.enter_button.pressed.emit()
	check(started[0] == 0 and int(s.read_local().day) == 50, "tekan pertama belum mengganti permainan lama")
	check(auth.replace_warning.text.contains("Lama") and auth.replace_warning.text.contains("50"), "konfirmasi menyebut permainan yang diganti")
	auth._show(auth.home_panel)
	auth._show(auth.new_panel)
	auth.enter_button.pressed.emit()
	check(started[0] == 0, "konfirmasi diulang setelah kembali")
	auth.enter_button.pressed.emit()
	check(started[0] == 1 and int(s.read_local().day) == 1 and int(s.read_archive().day) == 50, "tekan kedua mulai baru, yang lama jadi cadangan")
	# Cloud: pilihan pemain menentukan isi cloud mana yang boleh ditimpa.
	s.uid = "u1"
	s.email = "a@contoh.id"
	auth.firebase.loaded_stamp = "waktu-cloud"
	auth._show(auth.home_panel)
	check(auth.account_label.visible, "menu menunjukkan akun yang masuk")
	auth._on_cloud_loaded({"day": 9})
	check(auth.home_panel.visible, "jawaban cloud yang terlambat tidak memindahkan halaman")
	auth._show(auth.cloud_panel)
	auth._on_cloud_loaded({"day": 9})
	check(s.cloud_stamp.is_empty(), "melihat cloud saja belum mengizinkan menimpanya")
	auth._use_device(true)
	check(s.cloud_stamp == "waktu-cloud" and str(s.read_local().cloudStamp) == "waktu-cloud", "memilih perangkat mengizinkan cloud ditimpa")
	s.forget_login()
	auth._on_cloud_unavailable("x")
	check(auth.auth_panel.visible, "sesi berakhir kembali ke halaman masuk")
	auth.queue_free()
	await frames(2)
	s.free()
	_clean(PATH)

# Kirim sentuhan lewat jalur masukan asli, termasuk klik tiruan dari jari pertama.
func touch(finger: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = root.get_final_transform() * at
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await frames(2)

func _test_touch() -> void:
	var controls := KLMobileControls.new()
	root.add_child(controls)
	var hud := KLHudUI.new()
	root.add_child(hud)
	hud.map.hide() # peta butuh permainan yang sedang berjalan
	hud.set_touch(true)
	hud.set_action("Masuk")
	var count := {"aksi": 0, "halaman": 0}
	hud.action_pressed.connect(func(): count.aksi += 1)
	hud.open_page.connect(func(_page): count.halaman += 1)
	await frames(3)
	var action := hud.action_button.get_global_rect().get_center()
	var run := hud.run_button.get_global_rect().get_center()
	# Satu jari: tepat satu kali, bukan dua.
	await touch(0, action, true)
	await touch(0, action, false)
	check(count.aksi == 1, "satu ketukan = satu aksi (%d)" % count.aksi)
	# Jempol kiri di joystick, jempol kanan di tombol.
	var stick := Vector2(100, controls.size.y - 100)
	await touch(0, stick, true)
	check(controls._touch == 0, "joystick dipegang jari pertama")
	await touch(1, action, true)
	check(controls._look == -1, "menekan tombol tidak memutar kamera")
	await touch(1, action, false)
	check(count.aksi == 2, "tombol aksi jalan saat joystick ditahan")
	await touch(1, run, true)
	await touch(1, run, false)
	check(hud.run_button.button_pressed, "tombol lari jalan saat joystick ditahan")
	var bag: Control = hud.find_child("bag", true, false)
	await touch(1, bag.get_global_rect().get_center(), true)
	await touch(1, bag.get_global_rect().get_center(), false)
	check(count.halaman == 1, "tombol tas jalan saat joystick ditahan")
	await touch(1, action, true)
	var slide := InputEventScreenDrag.new() # jari sungguhan selalu mengirim geseran sebelum lepas
	slide.index = 1
	slide.position = root.get_final_transform() * Vector2(500, 200)
	Input.parse_input_event(slide)
	Input.flush_buffered_events()
	await frames(1)
	await touch(1, Vector2(500, 200), false)
	check(count.aksi == 2, "jari digeser keluar membatalkan aksi")
	check(controls._touch == 0, "joystick tetap dipegang")
	await touch(0, stick, false)
	check(controls.move_vector == Vector2.ZERO, "joystick dilepas")
	hud.queue_free()
	controls.queue_free()
	await frames(2)

func _test_ground() -> void:
	# Peta tanah dipanggang; tes ini gagal bila tata letak berubah tanpa memanggang ulang.
	var a: Image = KLMap.ground("a").get_image()
	var b: Image = KLMap.ground("b").get_image()
	var read := func(image: Image, p: Vector2) -> Color:
		return image.get_pixelv(Vector2i((p / KLMap.AREA + Vector2(0.5, 0.5)) * Vector2(image.get_size())))
	var wrong := 0
	for p in KLMap.river_path():
		if absf(p.x) < 140 and absf(p.y) < 90 and KLMap.road_distance(p) > 3.0:
			wrong += int(read.call(a, p).b > 0.4)
	check(wrong == 0, "sungai di peta tanah cocok dengan KLMap")
	for r in KLMap.ROADS.size():
		var channel: int = {"dirt": 0, "asphalt": 1, "paving": 3}[KLMap.ROADS[r].kind]
		for p in KLMap.paths()[r]:
			if absf(p.x) < 140 and absf(p.y) < 92 and KLMap.river_distance(p) > KLMap.RIVER_HALF + 1.4:
				if read.call(a, p)[channel] > 0.5:
					wrong += 1
					print("  meleset: jalan %d di %s %s" % [r, p, read.call(a, p)])
	check(wrong == 0, "jalan di peta tanah cocok dengan KLMap (%d meleset)" % wrong)
	wrong = 0
	for lot in KLMap.lots():
		wrong += int(read.call(b, lot.at).r > 0.5)
	check(wrong == 0, "bangunan di peta tanah cocok dengan KLMap (%d meleset)" % wrong)

func _test_city(id: String) -> void:
	KLMap.use(id)
	KLMap.prepare()
	if id != KLKota.AWAL:
		_test_real(id)
	check(KLMap.city_id == id and FileAccess.file_exists("res://data/kota/%s.kota" % id), "kota sudah dipanggang")
	_test_baked(id)
	_test_ground()
	_test_map()
	_test_villagers()
	check(KLMap.billboards().size() >= 3, "ada baliho (%d)" % KLMap.billboards().size())
	var gate: Vector2 = KLMap._along(KLMap.paths()[0], KLMap.GATE)[0]
	check(KLMap._off_others(gate, 4.0, 0) and KLMap.river_distance(gate) > KLMap.RIVER_HALF + 3.0, "gapura tidak di persimpangan atau jembatan")
	KLMap.use(KLKota.AWAL)

# Kota nyata: nama jalan dan tempat dari peta, rel hanya di Jakarta dan tidak menembus bangunan.
func _test_real(id: String) -> void:
	for road in KLMap.ROADS:
		check(road.name.begins_with("Jalan ") or road.name.begins_with("Gang "), "nama jalan %s" % road.name)
	check(KLMap.BUSY.size() == 5 and KLMap.BUSY.all(func(r): return r > 1 and r < KLMap.ROADS.size()), "lalu lintas di lima jalan lain")
	check(KLMap.rail().is_empty() == (id != "jakarta"), "rel layang hanya di Jakarta")
	for box in KLMap.solids():
		for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			check(not KLMap.under_rail(KLMap.from_local(box, box.size * 0.5 * corner), 4.3), "bangunan %s di bawah rel" % box.at)
	for key in KLMap.NAMES:
		var name: String = KLMap.NAMES[key]
		check(KLKota.place(key) == name and KLKota.localize("Ke %s." % key) == "Ke %s." % name, "nama asli %s" % name)
		check(KLKota.localize(KLKota.localize(key)) == name, "nama %s tidak berganda" % name)
	_test_moved()

# Simpanan dari peta rekaan versi lama: bangunan pemain tetap ada semuanya dan pindah bila tempatnya terpakai.
func _test_moved() -> void:
	var s := KLGameState.new()
	s.world_flags["constructions"] = []
	for i in 18:
		s.world_flags["constructions"].append({"recipe": KLConstructionSystem.RECIPES.keys()[i % 6], "wx": KLMap.CITY_X - KLMap.CITY_SIDE * (12.0 + i % 6 * 14.0), "wz": -40.0 + i / 6 * 30.0, "yaw": 90.0})
	s.world_flags["map"] = 4
	var c := KLConstructionSystem.new()
	c.setup(s)
	check(c.built().size() == 18, "semua bangunan lama tetap ada")
	for one in c.built():
		check(KLMap.is_buildable(Vector2(one.wx, one.wz), KLConstructionSystem.RECIPES[one.recipe].size), "%s di lahan kosong" % one.recipe)
	var before := str(c.built())
	c.setup(s)
	check(str(c.built()) == before, "pemindahan hanya sekali")
	c.free()
	s.free()

# Hasil panggang harus sama dengan hitungan dari tata letak; kalau tidak, panggang ulang.
func _test_baked(id: String) -> void:
	var lots := KLMap.lots().size()
	var spots := PackedVector2Array(KLMap.trees())
	var poles := KLMap.poles().size()
	KLMap.ignore_baked = true
	KLMap.use(id)
	KLMap.prepare()
	check(KLMap.lots().size() == lots and KLMap.poles().size() == poles and PackedVector2Array(KLMap.trees()) == spots, "hasil panggang cocok dengan tata letak")
	KLMap.use(id)
	KLMap.ignore_baked = false
	KLMap.prepare()

# Dunia yang dibuat sepotong demi sepotong harus sama dengan yang dibuat sekaligus.
func _test_sliced() -> void:
	var whole := KLVillage3DView.new()
	root.add_child(whole)
	var count := whole.get_child_count()
	whole.free()
	KLVillage3DView.sliced = true
	var view := KLVillage3DView.new()
	root.add_child(view)
	check(not view.built, "dunia tidak dibuat dalam satu gambar")
	var turns := 0
	while not view.built and turns < 2000:
		await process_frame
		turns += 1
	check(view.built and turns > 3, "dunia selesai bertahap (%d gambar)" % turns)
	check(view.get_child_count() == count, "isi dunia sama (%d, %d)" % [view.get_child_count(), count])
	view.free()
	KLVillage3DView.sliced = false

func _test_save() -> void:
	var a := KLGameState.new()
	a.save_path = TEST_SAVE
	a.cash = 123456
	a.vehicles.append("bicycle")
	a.businesses.append({"type": "warung", "level": 2})
	a.business_stock = {"Beras": 4}
	a.record("shift", 3)
	a.position = Vector2(3.5, -2.0)
	check(a.save_local(), "menyimpan")
	var b := KLGameState.new()
	b.save_path = TEST_SAVE
	check(b.load_local(), "memuat")
	check(b.cash == 123456 and b.vehicles == ["bicycle"], "uang & kendaraan kembali")
	check(b.businesses.size() == 1 and int(b.businesses[0].level) == 2, "usaha kembali setelah JSON")
	check(b.stat("shift") == 3 and b.position == Vector2(3.5, -2.0), "statistik & posisi kembali")
	b.from_dict({"cash": 10, "inventory": {"nasi_goreng": 2, "Beras": 1}})
	check(b.item_count("Nasi Goreng") == 2 and b.item_count("Beras") == 1, "save lama dikonversi")
	b.from_dict({"inventory": [], "businesses": "rusak", "worldFlags": null, "position": 5})
	check(b.businesses.is_empty(), "save rusak tidak membuat crash")
	a.free()
	b.free()

# Isi banjir di atas grid: semua lokasi harus bisa dicapai jalan kaki dari rumah.
func _test_map() -> void:
	var step := 0.5
	var start := Vector2i((KLMap.entrance("Rumah") / step).round())
	var seen := {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + d
			if not seen.has(next) and KLMap.is_walkable(Vector2(next) * step):
				seen[next] = true
				queue.append(next)
	for place in KLMap.location_names():
		var at := KLMap.entrance(place)
		check(KLMap.is_walkable(at), "pintu %s tidak terhalang" % place)
		check(seen.has(Vector2i((at / step).round())), "%s bisa dicapai" % place)
		check(KLMap.nearest_location(at) == place, "%s dikenali di pintunya" % place)
	for i in KLFarmSystem.PLOTS.size():
		check(seen.has(Vector2i((KLMap.plot_center(i) / step).round())), "petak %d bisa dicapai" % i)
	var graph := KLMap.graph()
	var ids := graph.get_point_ids()
	for id in ids:
		if graph.get_id_path(ids[0], id).is_empty():
			check(false, "jaringan jalan terputus di %s" % graph.get_point_position(id))
	var solids := KLMap.solids()
	var overlaps := 0
	for i in solids.size():
		for j in range(i + 1, solids.size()):
			if solids[i].at.distance_to(solids[j].at) > 40.0:
				continue
			for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2.ZERO]:
				if KLMap.rect_distance(solids[j], KLMap.from_local(solids[i], solids[i].size * 0.49 * corner)) < -0.15:
					overlaps += 1
					print("  bertumpuk: %s & %s" % [solids[i], solids[j]])
	check(overlaps == 0, "tidak ada bangunan bertumpuk (%d sudut)" % overlaps)
	# Desa dan kota sungguhan: jalan berkelok, bangunan menghadap ke banyak arah.
	var angles := {}
	for lot in KLMap.lots():
		angles[roundi(lot.yaw / 5.0)] = true
		check(KLMap.road_distance(lot.at) > 0.0, "bangunan %s tidak di jalan" % lot.at)
	check(angles.size() > 15, "tata letak tidak simetris (%d arah)" % angles.size())
	check(KLMap.lots().any(func(l): return l.kind == "ruko") and KLMap.lots().any(func(l): return l.kind == "house" and not l.city), "ada desa dan kota")
	var spots := 0
	for x in range(-120, 121, 2):
		for z in range(-70, 70, 2):
			if KLMap.inland(Vector2(x, z)) < 0.0:
				spots += int(KLMap.is_buildable(Vector2(x, z), 2.2))
	check(spots > 60, "ada cukup lahan bangun (%d)" % spots)

# Bangunan pemain dari peta lama pindah ke lahan kosong, tidak ada yang hilang atau bertumpuk.
func _test_relocation() -> void:
	var s := KLGameState.new()
	s.world_flags["constructions"] = []
	for i in 18:
		s.world_flags["constructions"].append({"recipe": KLConstructionSystem.RECIPES.keys()[i % 6], "wx": 3.0 + i, "wz": 0.0})
	var c := KLConstructionSystem.new()
	c.setup(s)
	check(c.built().size() == 18, "semua bangunan lama tetap ada")
	for i in c.built().size():
		var one: Dictionary = c.built()[i]
		var at := Vector2(one.wx, one.wz)
		check(KLMap.is_buildable(at, KLConstructionSystem.RECIPES[one.recipe].size), "bangunan lama %d di lahan kosong" % i)
		for j in i:
			check(at.distance_to(Vector2(c.built()[j].wx, c.built()[j].wz)) > 2.4, "bangunan lama %d & %d terpisah" % [i, j])
	var before: String = str(c.built())
	c.setup(s)
	check(str(c.built()) == before, "pemindahan hanya sekali")
	c.free()
	s.free()

# Semua pilihan penampilan bisa dibangun untuk kedua tubuh.
func _test_characters() -> void:
	for female in [false, true]:
		for field in KLCharacter.LOOKS:
			for i in KLCharacter.LOOKS[field].size():
				var actor := KLCharacter.new()
				root.add_child(actor)
				actor.build_look({field: i}, female)
				check(actor._skeleton.get_bone_count() == 21 and actor._skeleton.find_bone("head") >= 0, "penampilan %s %d" % [field, i])
				actor.free()

func _test_economy() -> void:
	for item in KLItems.DATA:
		var data: Dictionary = KLItems.DATA[item]
		if data.buy > 0:
			check(data.sell < data.buy, "%s tidak bisa diputar jadi untung" % item)
	for product in KLBusinessSystem.PRODUCTS:
		var sell := int(KLItems.DATA[product].sell)
		check(int(KLBusinessSystem.PRODUCTS[product].retail) > sell, "%s lebih untung di warung" % product)
	for quest in KLQuestSystem.MAIN:
		check(quest.at in KLMap.location_names() + ["", "job"], "lokasi misi %s ada" % quest.title)

# Semua titik interaksi di setiap ruangan harus bisa dicapai dari pintu.
func _test_rooms() -> void:
	var s := KLGameState.new()
	s.world_flags["furniture"] = KLHousingSystem.FURNITURE.keys()
	for place in KLInterior.ROOMS:
		var room := KLInterior.new()
		room.build(place, s, null)
		var step := 0.1
		var start := Vector2i(((room.door() + Vector2(0, -0.5)) / step).round())
		check(room.walkable(Vector2(start) * step), "pintu %s bebas" % place)
		var seen := {start: true}
		var queue: Array[Vector2i] = [start]
		while not queue.is_empty():
			var cell: Vector2i = queue.pop_back()
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if not seen.has(cell + d) and room.walkable(Vector2(cell + d) * step):
					seen[cell + d] = true
					queue.append(cell + d)
		for spot in room.spots:
			var near := false
			for cell in seen:
				near = near or (Vector2(cell) * step).distance_to(spot.stand) < 0.2
			check(near, "%s: %s bisa dicapai" % [place, spot.label])
		for i in room.blocks.size():
			for j in range(i + 1, room.blocks.size()):
				check(not room.blocks[i].intersects(room.blocks[j]), "%s: perabot %d & %d tidak bertumpuk" % [place, i, j])
		for guest in KLInterior.ROOMS[place].guests:
			check(guest[3] == "sit" or room.walkable(Vector2(guest[0], guest[1])), "%s: tempat warga bebas" % place)
		room.free()
	s.free()

# Jadwal warga: tujuan sah, rute hanya lewat tempat yang bisa dilalui.
func _test_villagers() -> void:
	for i in KLVillagers.PEOPLE.size():
		var data: Dictionary = KLVillagers.PEOPLE[i]
		check(KLVillagers.goal_at(i, 9.0) == data.work and KLVillagers.goal_at(i, 23.0) == "home", "jadwal %s" % data.name)
		var from := KLVillagers.spot("home", i)
		for hour in [9.0, 12.5, 14.0, 17.0, 20.0, 22.0]:
			var to := KLVillagers.spot(KLVillagers.goal_at(i, hour), i)
			check(KLMap.is_walkable(to), "%s: tujuan pukul %s bebas" % [data.name, hour])
			var path := KLVillagers.route(from, to, true)
			check(path[-1] == to, "%s sampai tujuan" % data.name)
			var at := from
			var blocked := Vector2.INF
			for point in path:
				for n in 40:
					var p := at.lerp(point, n / 40.0)
					# Menyerempet tepi sedalam 3 cm tidak terlihat; yang dicari adalah menembus.
					if not KLMap.is_walkable(p) and not [Vector2(0.03, 0), Vector2(-0.03, 0), Vector2(0, 0.03), Vector2(0, -0.03)].any(func(d): return KLMap.is_walkable(p + d)):
						blocked = p
						print("  terhalang: %s -> %s, lurus %s, kotak %.2f air %.2f" % [at, point, KLMap.line_clear(at, point), KLMap.box_distance(p), KLMap.water_distance(p)])
				at = point
			check(blocked == Vector2.INF, "%s pukul %s menembus %s" % [data.name, hour, blocked])
			from = to

# Pakai benda di ruangan, seperti pemain berdiri di depannya lalu menekan tombol aksi.
func use(g: KLGame, action: String) -> void:
	var spot := g.room.spot_for(action)
	check(not spot.is_empty(), "ada titik %s" % action)
	g.room_pos = spot.stand
	await frames(2)
	check(g.room.nearest(g.room_pos).get("action", "") == action, "tombol aksi menunjuk %s" % action)
	g.interact()
	while g.acting:
		await process_frame
	await frames(1)

func _test_home_life(g: KLGame) -> void:
	var s := g.state
	g.panel.close()
	g._teleport("Rumah")
	await frames(2)
	g.interact()
	check(g.room.place == "Rumah" and g.state.position == g.player_pos, "masuk rumah, posisi luar tetap tersimpan")
	s.hour = 20
	var day := s.day
	g.room_pos = g.room.spot_for("sleep").stand
	await frames(2)
	g.interact()
	await frames(2)
	check(g.view.avatar.pose == "sleep" and not g.life.running, "berbaring di kasur")
	while g.acting:
		await process_frame
	check(s.day == day + 1 and s.hour == 6 and g.view.avatar.pose == "", "bangun pagi")
	s.mood = 40
	await use(g, "tv")
	check(s.mood > 40, "menonton TV memperbaiki suasana hati")
	s.add_item("Beras", 1)
	s.add_item("Telur", 1)
	var had := s.item_count("Nasi Goreng")
	await use(g, "cook")
	check(g.panel.page == "cook", "kompor membuka menu masak")
	await g.cook("Nasi Goreng")
	check(s.item_count("Nasi Goreng") == had + 2, "memasak dua porsi")
	check((await g.cook("Ikan Bakar")).begins_with("!") or s.item_count("Ikan") > 0, "tanpa bahan tidak bisa masak")
	await use(g, "storage")
	check(not g.shop.put_away("Nasi Goreng").begins_with("!") and s.item_count("Nasi Goreng") == 0, "simpan di lemari")
	check(not g.shop.take_out("Nasi Goreng").begins_with("!") and s.item_count("Nasi Goreng") == had + 2, "ambil dari lemari")
	g.panel.close()
	await use(g, "wardrobe")
	g.set_look({"shirt": 3, "extra": 1})
	check(int(s.world_flags["look"].shirt) == 3 and is_instance_valid(g.view.avatar), "ganti pakaian")
	g.panel.close()
	g.report(g.housing.buy_furniture("sofa"))
	check(not g.room.spot_for("relax").is_empty(), "sofa yang dibeli langsung muncul")
	g.room_pos = g.room.door()
	await frames(2)
	g.interact()
	check(not is_instance_valid(g.room) and not g.view.indoors, "keluar rumah")

func _test_new_systems(g: KLGame) -> void:
	var s := g.state
	# Bensin dan servis.
	g.report(g.transport.buy("motorcycle"))
	var speed := g.transport.speed_multiplier()
	g.transport.travel(10000)
	check(g.transport.level("fuel", "motorcycle") == 0.0 and g.transport.speed_multiplier() < 1.0 and speed > 1.0, "bensin habis memperlambat")
	check(not g.transport.care("fuel", "motorcycle").begins_with("!") and not g.transport.care("condition", "motorcycle").begins_with("!"), "isi bensin & servis")
	check(g.transport.speed_multiplier() == speed, "motor kembali normal")
	g.report(g.transport.ride("bicycle"))
	# Pembukuan warung: kas terpisah, kiriman butuh waktu, supplier terbatas.
	s.world_flags["orders"] = []
	s.business_stock = {"Beras": 5}
	g.business.warung()["balance"] = 200000
	var cash := s.cash
	check(not g.business.restock("Telur", 10).begins_with("!") and s.cash == cash and g.business.balance() == 162000, "kulakan dari kas usaha")
	check(int(s.business_stock.get("Telur", 0)) == 0, "kiriman belum tiba")
	check(g.business.restock("Telur", 95).begins_with("!"), "supplier terbatas per hari")
	s.hour = 1
	s.world_flags["orders"][0].at = s.total_minutes() + 120
	g.life.advance(180)
	check(int(s.business_stock.get("Telur", 0)) == 10, "kiriman tiba")
	g.report(g.business.withdraw())
	check(s.cash >= cash + 162000 and g.business.balance() == 0, "tarik kas usaha")
	# Pelanggan terlihat datang, memilih, membayar, dan pulang.
	s.hour = 9
	s.minute = 0
	g._teleport("Warungku")
	await frames(2)
	g.interact()
	check(g.room.place == "Warungku" and g.business.attended, "masuk warung sendiri")
	var served := s.stat("customer")
	g.room._next_customer = 0.0
	var guard := 0
	while s.stat("customer") == served and guard < 2400:
		await process_frame
		guard += 1
	check(s.stat("customer") == served + 1 and g.business.balance() > 0, "pelanggan membayar di kasir")
	g.leave_room()
	# Sewa rumah.
	s.world_flags["rented"] = ""
	var home := s.home_id
	check(not g.housing.rent_home("modern_house").begins_with("!") and g.housing.renting(), "menyewa rumah")
	check(g.housing.upgrade_home().begins_with("!"), "rumah sewa tidak bisa direnovasi")
	s.day = 15
	cash = s.cash
	g.housing.on_new_day()
	check(cash - s.cash == int(KLHousingSystem.HOMES["modern_house"].rent) + g.housing.bill(), "sewa mingguan ditarik")
	s.cash = 0
	g.housing.on_new_day()
	check(s.home_id == "family_house" and not g.housing.renting(), "gagal bayar sewa kembali ke rumah keluarga")
	s.cash = cash
	g.housing.buy_home(home)
	# Tujuan di peta dan warga di dalam bangunan.
	g.report(g.set_waypoint(KLMap.entrance("Masjid"), "Masjid"))
	await frames(2)
	check(g.view.guide_target == KLMap.entrance("Masjid"), "panah menuju tujuan pilihan")
	g._teleport("Masjid")
	await frames(2)
	check(not g.waypoint.is_finite(), "tujuan selesai saat tiba")
	s.hour = 9
	g.view.people.snap(9.0)
	g._teleport("Balai Desa")
	await frames(2)
	g.interact()
	await frames(3)
	var talk := g.room.spot_for("talk")
	check(talk.get("who", "") == "Pak RT", "warga yang bekerja terlihat di dalam bangunan")
	await use(g, "talk")
	check(g.panel.page == "warga:Pak RT", "menyapa warga di dalam bangunan")
	g.panel.close()
	g.leave_room()
	# Berjalan antar jadwal sampai tiba.
	g.view.people.snap(11.9)
	for i in 4000:
		g.view.people.advance(0.05, 12.9, Vector2.INF)
	check(g.view.people.occupants("Warung Makan").size() >= 3, "warga makan siang di warung")
	s.world_flags.erase("look")
	g.view.dress()
	s.uid = "tes"
	g.logout()
	check(s.uid.is_empty() and g.firebase.user_id.is_empty(), "logout")

# Bermain seperti pemain yang teliti.
func play(game: Control) -> void:
	if game is KLTimingGame:
		if absf(game.marker() - game._zone) < 0.03:
			game.hit()
	elif game.ready_to_pick():
		for option in game.rounds[game._round].answer:
			game.pick(option)

# Peta Jawa: setiap kota bisa diketuk, dan nama kota tidak saling menutupi titiknya.
func _test_java() -> void:
	for wide in [372.0, 510.0, 620.0]:
		var map := KLJavaMap.new()
		root.add_child(map)
		map.size.x = wide
		map._fit()
		map.size.y = map.custom_minimum_size.y
		var land := map._shape(KLJavaMap.JAVA)
		check(not Geometry2D.triangulate_polygon(land).is_empty(), "garis pantai Jawa sah")
		for other in [KLJavaMap.SUMATRA, KLJavaMap.BALI, KLJavaMap.MADURA]:
			check(not Geometry2D.triangulate_polygon(map._shape(other)).is_empty(), "garis pulau lain sah")
		for id in KLKota.DATA:
			var at := map.city_point(id)
			check(map.city_at(at) == id, "%s bisa diketuk di lebar %d" % [id, wide])
			check(Rect2(Vector2.ZERO, map.size).grow(-6).has_point(at), "%s di dalam peta" % id)
			var shore := INF
			for i in land.size():
				shore = minf(shore, at.distance_to(Geometry2D.get_closest_point_to_segment(at, land[i], land[(i + 1) % land.size()])))
			check(Geometry2D.is_point_in_polygon(at, land) or shore < 6.0, "%s berada di daratan" % id)
		map.free()
	# Membeli di kota murah lalu menjual di kota mahal tidak boleh jadi mesin uang.
	var cheapest := {}
	var best := {}
	for id in KLKota.DATA:
		KLMap.city_id = id
		for item in KLItems.DATA:
			if int(KLItems.DATA[item].get("buy", 0)) > 0:
				cheapest[item] = mini(cheapest.get(item, 1 << 40), KLItems.buy_price(item))
			best[item] = maxi(best.get(item, 0), KLItems.sell_price(item))
	KLMap.city_id = KLKota.AWAL
	for item in cheapest:
		check(best[item] <= cheapest[item], "%s tidak bisa diperdagangkan antarkota (%d, %d)" % [item, best[item], cheapest[item]])

# Merantau dari permainan yang sudah berjalan, lalu pulang.
func _test_rantau(app: Node) -> void:
	var g: KLGame = app.game
	var s: KLGameState = app.state
	check(KLRantauSystem.city(s) == "sukaraja", "simpanan lama tetap di Sukaraja")
	g.quests.check() # hadiah misi yang sudah terpenuhi jangan ikut terhitung di ongkos
	s.cash = 3000000
	g.quests.check()
	s.cash = 3000000
	s.energy = 100
	s.add_item("Beras", 2)
	var plots := str(s.world_flags.get("farm_plots"))
	var job := s.job_id
	g.open_page("java")
	g.panel._far_city = "bandung"
	g.panel.refresh()
	check(g.panel._leave_for("bus").is_empty() and KLRantauSystem.city(s) == "sukaraja", "berangkat ditanya dulu")
	g.panel._leave_for("bus")
	await frames(4)
	g = app.game
	check(g != null and KLMap.city_id == "bandung" and g.view.built, "pindah ke Bandung")
	check(s.cash < 3000000 and s.item_count("Beras") >= 2 and s.job_id == job, "uang, tas, dan pekerjaan ikut (%d, %d, %s/%s)" % [s.cash, s.item_count("Beras"), s.job_id, job])
	check(s.businesses.is_empty() and s.home_id == "family_house", "rumah dan warung tinggal di Sukaraja")
	check(KLMap.is_walkable(g.player_pos), "tiba di tempat yang bisa dilalui")
	for page in KLMenuPanel.KEEPERS.keys() + ["travel", "java", "phone", "build", "profile", "jobs", "ventures", "property", "storage"]:
		if page != "Warungku":
			g.open_page(page)
			await process_frame
			check(g.panel._list.get_child_count() > 0, "halaman %s berisi di Bandung" % page)
	g.panel.close()
	g._teleport("Balai Desa")
	await frames(2)
	g.interact()
	check(is_instance_valid(g.room), "bisa masuk bangunan di Bandung")
	g.life.advance(1440)
	g.exit_to_menu()
	await frames(4)
	app.auth._continue()
	await frames(3)
	g = app.game
	check(KLMap.city_id == "bandung" and KLRantauSystem.city(s) == "bandung", "lanjut di kota terakhir")
	s.energy = 100
	s.cash = 3000000
	check(g.depart("sukaraja", "kereta").is_empty(), "pulang naik kereta")
	await frames(4)
	g = app.game
	check(KLMap.city_id == "sukaraja" and s.home_id == "small_house" and s.businesses.size() == 1, "rumah dan warung kembali utuh")
	check(str(s.world_flags.get("farm_plots")) == plots, "sawah kembali seperti semula")
	# Permainan baru langsung di kota pilihan.
	g.exit_to_menu()
	await frames(4)
	app.auth._show(app.auth.city_panel)
	app.auth._pick_city("surabaya")
	check(app.auth.enter_button.text.contains("Surabaya"), "tombol menyebut kota pilihan")
	app.auth.city_looked.emit("surabaya")
	app.auth._new_game()
	await frames(4)
	check(KLMap.city_id == "surabaya" and KLRantauSystem.city(s) == "surabaya" and s.world_flags["asal"] == "surabaya", "mulai di Surabaya")
	check(KLHousingSystem.home_name(s, "family_house") != "Kamar Kos", "punya rumah keluarga di kota awal")
	KLMap.use(KLKota.AWAL)

func _test_game() -> void:
	var app: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	await frames(3)
	app.state.save_path = TEST_SAVE
	check(app.auth.play_button is Button, "tombol mulai ada")
	app.auth.name_input.text = "Tester"
	app.auth._new_game()
	await frames(3)
	var g: KLGame = app.game
	check(g != null and g.state.player_name == "Tester", "permainan baru dimulai")
	if g == null:
		return
	var s := g.state

	# Alur misi awal, persis seperti pemain.
	g._teleport("Balai Desa")
	await frames(2)
	g.interact()
	check(is_instance_valid(g.room) and g.room.place == "Balai Desa", "interaksi di pintu masuk ke bangunan")
	await use(g, "service")
	check(g.panel.visible and g.panel.page == "Balai Desa", "bicara dengan penjaga membuka layanan")
	check(g.quests.main_index() == 1, "misi menyapa selesai")
	check(not g.life.running, "waktu berhenti saat panel terbuka")
	g.panel.close()
	check(g.life.running, "waktu lanjut saat panel ditutup")
	g.report(g.career.apply("shopkeeper"))
	check(g.quests.main_index() == 2, "misi kerja selesai")
	var cash := s.cash
	g.start_shift()
	check(is_instance_valid(g.minigame), "minigame shift muncul")
	var guard := 0
	while is_instance_valid(g.minigame) and guard < 4000:
		play(g.minigame)
		await process_frame
		guard += 1
	check(s.stat("shift") == 1 and s.cash > cash + 60000, "shift dibayar")
	check(s.hour >= 10, "shift memakan waktu")
	s.hunger = 50
	g.report(g.shop.use("Nasi Goreng"))
	check(s.hunger == 90, "makan mengurangi lapar")
	s.energy = 20
	g.report(g.sleep_at_home())
	check(s.day == 2 and s.hour == 6 and s.energy >= 75, "tidur sampai pagi")

	# Bertani: tanam, siram, tunggu, panen, giling, jual.
	g.report(g.shop.buy("Benih Padi", 5))
	check(s.item_count("Benih Padi") == 5, "beli benih")
	for id in KLFarmSystem.PLOTS:
		g.report(g.farm.plant(id))
		if not g.farm.crop(id).watered:
			g.report(g.farm.water(id))
	check(g.farm.harvest("sawah_01").begins_with("!"), "belum siap panen ditolak")
	g.life.advance(KLFarmSystem.GROWTH_MINUTES)
	for id in KLFarmSystem.PLOTS:
		g.report(g.farm.harvest(id))
	check(s.item_count("Padi") == 60, "panen 5 petak x 12")
	g.report(g.shop.mill(5))
	g.report(g.shop.sell("Padi", 50))
	check(s.item_count("Padi") == 0 and s.item_count("Beras") == 5, "giling & jual")

	# Usaha, ternak, bangunan, kendaraan, bank.
	s.cash = 40000000
	for message in [g.business.build_warung(), g.business.upgrade(), g.business.hire(), g.business.restock("Beras", 20),
			g.livestock.buy_animal("chicken"), g.shop.buy("Pakan Ayam", 2), g.livestock.feed_all(), g.transport.buy("bicycle"),
			g.bank.deposit(500000), g.housing.upgrade_home(), g.housing.buy_home("small_house"), g.housing.buy_furniture("tv"), g.housing.buy_furniture("bed"), g.construction.buy_land("small_land"),
			g.shop.buy("Kayu", 40), g.shop.buy("Batu", 20)]:
		check(not message.begins_with("!"), message)
		g.report(message)
	var spot := Vector2.INF
	for x in range(-120, 20, 2):
		for z in range(-70, 70, 2):
			if spot == Vector2.INF and KLMap.is_buildable(Vector2(x, z), 2.0):
				spot = Vector2(x, z)
	check(not g.construction.build("kandang", spot).begins_with("!"), "membangun kandang")
	check(g.construction.build("kandang", spot).begins_with("!"), "tidak bisa menumpuk bangunan")
	check(g.construction.build("pagar", KLMap.PARK.at).begins_with("!"), "tidak bisa membangun di alun-alun")
	for id in KLGame.LEISURE:
		var purse_before := s.cash
		s.mood = 40
		check(not g.leisure(id).begins_with("!") and s.mood > 40 and purse_before - s.cash == int(KLGame.LEISURE[id][2]), "hiburan %s" % id)
	# Kamera orang ketiga: arah jalan mengikuti pandangan.
	g.panel.close()
	g._teleport("Alun-alun")
	g.view.yaw = PI * 0.5
	check(g.view.forward().is_equal_approx(Vector2(1, 0)), "arah pandang kamera")
	var stand := g.player_pos
	g.controls.move_vector = Vector2(0, 1)
	await frames(20)
	g.controls.release()
	check(g.player_pos.x < stand.x - 0.4 and absf(g.player_pos.y - stand.y) < 1.0, "mundur menjauhi arah pandang (%s ke %s)" % [stand, g.player_pos])
	check(g.livestock.capacity() == 12, "kandang menambah kapasitas")
	g.life.advance(1440)
	check(s.stat("customer") > 0, "warung melayani pelanggan")
	check(not g.livestock.collect().begins_with("!"), "ayam bertelur")
	check(s.bank > 500000, "bunga tabungan")

	# Semua halaman harus bisa digambar dengan data terisi.
	for page in KLMenuPanel.KEEPERS.keys() + ["bag", "quests", "travel", "java", "phone", "build", "profile", "settings", "job", "jobs", "ventures", "cook", "wardrobe", "storage", "bank", "messages", "property"]:
		g.open_page(page)
		await process_frame
		check(g.panel._list.get_child_count() > 0, "halaman %s berisi" % page)
	g.panel.close()

	# Layar HP: setiap aplikasi punya ikon, membuka halamannya, dan tombol kembali pulang ke layar HP.
	g.open_page("phone")
	for entry in KLMenuPanel.APPS:
		var tile: Button = g.panel._list.find_child(entry[0], true, false)
		check(tile != null and tile.icon != null, "aplikasi %s punya ikon" % entry[1])
		if tile == null:
			continue
		tile.pressed.emit()
		check(g.panel.page == entry[0] and g.panel._back.visible and g.panel._icon.visible, "aplikasi %s terbuka" % entry[1])
		g.panel.back()
		await process_frame
		check(g.panel.visible and g.panel.page == "phone", "kembali dari %s ke layar HP" % entry[1])
	check(not g.panel._back.visible, "layar HP tidak punya halaman sebelumnya")
	g.panel.back()
	check(not g.panel.visible, "kembali dari layar HP menutup panel")

	# Kurir: jalan ke tiga alamat.
	s.level = 5
	g.report(g.career.apply("courier"))
	s.energy = 100
	s.hour = 9
	g.start_shift()
	check(g.route.stops.size() == 3, "rute kurir dibuat")
	for stop in g.route.stops.duplicate():
		g._teleport(stop)
		await frames(2)
	check(g.route.is_empty() and s.stat("shift_courier") == 1, "kurir dibayar setelah 3 alamat")

	# Sapa warga sungguhan, lalu bantu satu permintaan.
	g.panel.close()
	s.hour = 10
	g.leave_room()
	var actor: Dictionary = g.view.people.list[0]
	g.player_pos = Vector2(actor.actor.position.x, actor.actor.position.z)
	g._talk(actor)
	var who_near: String = g.panel.page.trim_prefix("warga:")
	check(g.panel.page.begins_with("warga:"), "menyapa membuka halaman warga")
	g.report(g.quests.accept_side(who_near))
	for item in g.quests.side_quest(who_near).items:
		s.add_item(item, g.quests.side_quest(who_near).items[item])
	g.report(g.quests.finish_side(who_near))
	check(s.stat("side") == 1, "permintaan warga selesai")
	g.panel.close()

	# Kerja lepas: setiap proyek bisa diambil, dikerjakan, dan dibayar.
	s.level = 5
	for id in KLFreelanceSystem.PROJECTS:
		s.world_flags["offers"] = [id]
		check(not g.freelance.accept(id).begins_with("!"), "ambil proyek %s" % id)
		check(not g.freelance.at_place(KLFreelanceSystem.PROJECTS[id].at).is_empty(), "proyek %s muncul di lokasinya" % id)
		var money := s.cash
		for session in KLFreelanceSystem.PROJECTS[id].sessions:
			s.energy = 100
			s.hunger = 100
			s.thirst = 100
			s.hour = 8
			g.work_project(id)
			if not g.route.is_empty():
				for stop in g.route.stops.duplicate():
					g._teleport(stop)
					await frames(2)
			guard = 0
			while is_instance_valid(g.minigame) and guard < 4000:
				play(g.minigame)
				await process_frame
				guard += 1
		check(g.freelance.find(id).is_empty() and s.cash > money, "proyek %s dibayar" % id)
	s.world_flags["offers"] = ["fence"]
	g.freelance.accept("fence")
	g.freelance.find("fence").due = s.day - 1
	g.freelance.on_new_day()
	check(g.freelance.active().is_empty() and g.freelance.offers().size() == 4, "lewat tenggat membatalkan proyek")

	# Wirausaha: buka, urus, upgrade, pengelola, dan seluruh misinya.
	s.cash = 400000000
	check(KLChoiceGame.build_rounds("waiter", 0)[0].hide, "pesanan tamu harus diingat")
	s.reputation = 0
	check(g.ventures.open_venture("minimarket").begins_with("!"), "usaha besar butuh reputasi")
	s.reputation = 60
	for id in KLVentureSystem.VENTURES:
		check(not g.ventures.open_venture(id).begins_with("!"), "buka %s" % id)
	var fresh: int = g.ventures.daily_income("laundry")
	g.ventures.on_new_day()
	check(g.ventures.daily_income("laundry") < fresh, "usaha terbengkalai menurun")
	check(s.stat("venture_income") > 0, "laba usaha masuk")
	for id in KLVentureSystem.VENTURES:
		s.energy = 100
		check(not g.ventures.tend(id).begins_with("!"), "urus %s" % id)
		check(not g.ventures.upgrade(id).begins_with("!"), "upgrade %s" % id)
	check(g.ventures.daily_income("laundry") == fresh * 2, "upgrade menaikkan laba")
	g.ventures.toggle_manager("laundry")
	var purse := s.cash
	g.ventures.on_new_day()
	check(g.ventures.care("laundry") == 100 and s.cash > purse, "pengelola merawat usaha dan tetap untung")
	g.report("Cek misi usaha")
	check(g.quests.business_quest().is_empty(), "misi wirausaha tamat")
	g.open_page("ventures")
	g.panel.close()

	# Rantai misi harus tamat lewat aksi yang tersedia (tanpa mengubah statistik).
	s.cash = 30000000
	g.report(g.business.upgrade())
	for i in 12:
		g.report(g.business.restock("Beras", 50))
		g.life.advance(1440)
		s.hunger = 100
		s.thirst = 100
	g.report("Cek misi")
	check(g.quests.current().is_empty(), "semua misi utama tamat (berhenti di: %s)" % g.quests.current().get("title", "-"))

	# Setiap pekerjaan bisa dijalani dan seluruh misinya bisa ditamatkan.
	s.level = 5
	for job in KLCareerSystem.JOBS:
		if s.job_id != job:
			check(not g.career.apply(job).begins_with("!"), "melamar %s" % job)
		s.energy = 100
		s.hunger = 100
		s.thirst = 100
		s.hour = 9
		var shifts := s.stat("shift_" + job)
		g.start_shift()
		if KLCareerSystem.JOBS[job].kind == "route":
			for stop in g.route.stops.duplicate():
				g._teleport(stop)
				await frames(2)
		guard = 0
		while is_instance_valid(g.minigame) and guard < 4000:
			play(g.minigame)
			await process_frame
			guard += 1
		check(s.stat("shift_" + job) == shifts + 1 and s.stat("good_" + job) > 0, "shift %s selesai dengan baik" % job)
		for i in 12:
			g.report(g.career.finish_shift(1.0))
		check(g.quests.job_quest().is_empty(), "misi kerja %s tamat" % job)
		check(g.career.rank(job) == "Senior" or g.career.raise_level(job) >= 3, "jabatan %s naik" % job)

	# Semua misi sampingan bisa diterima dan diselesaikan.
	for who in KLQuestSystem.SIDE:
		g.open_page("warga:" + who)
		while not g.quests.side_quest(who).is_empty():
			var quest := g.quests.side_quest(who)
			check(not g.quests.accept_side(who).begins_with("!"), "terima %s" % quest.title)
			check(not g.quests.side_ready(who) or quest.has("items"), "%s tidak langsung selesai" % quest.title)
			for item in quest.get("items", {}):
				check(KLItems.DATA.has(item), "barang %s ada" % item)
				s.add_item(item, quest.items[item])
			if quest.has("stat"):
				s.record(quest.stat, quest.target)
			g.panel.refresh()
			check(not g.quests.finish_side(who).begins_with("!"), "selesaikan %s" % quest.title)
	s.add_item("Roti", 1)
	check(not g.quests.gift("Andi", "Roti").begins_with("!") and g.quests.gift("Andi", "Roti").begins_with("!"), "hadiah sekali sehari")
	g.panel.close()
	s.day = 7
	s.hour = 23
	s.minute = 59
	var cash_before := s.cash
	g.business.warung()["open"] = false
	g.housing.on_new_day()
	check(s.cash == cash_before, "tagihan tidak ditarik di hari biasa")
	s.day = 8
	g.housing.on_new_day()
	check(cash_before - s.cash == g.housing.bill(), "tagihan mingguan dibayar")
	g.business.warung()["open"] = true
	s.hour = 10
	s.minute = 0

	await _test_home_life(g)
	await _test_new_systems(g)
	s.hour = 10
	s.minute = 0

	# Pemain tidak bisa menembus sungai atau bangunan.
	var home := KLMap.PLACES["Rumah"].at as Vector2
	g.player_pos = KLMap.entrance("Rumah")
	for i in 400:
		g.player_pos = KLMap.slide(g.player_pos, Vector2(0.08, 0))
	check(g.player_pos.x < home.x, "dinding rumah menahan pemain")

	# Pingsan, lalu simpan-keluar-lanjut.
	g.business.toggle_open()
	s.hunger = 0
	s.health = 5
	var before := s.cash
	g.life.advance(60)
	check(s.health == 50 and before - s.cash == 100000, "pingsan memotong biaya")
	g.exit_to_menu()
	await frames(4)
	check(app.game == null and app.auth.visible, "kembali ke menu")
	app.auth._continue()
	await frames(3)
	check(app.game != null and app.state.businesses.size() == 1 and app.state.home_id == "small_house", "melanjutkan save lengkap")
	await _test_rantau(app)
	app.queue_free()
	await frames(2)
