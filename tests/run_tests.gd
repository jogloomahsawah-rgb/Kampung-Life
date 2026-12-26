extends SceneTree

# Jalankan: godot --headless --path . --fixed-fps 60 --script res://tests/run_tests.gd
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
		printerr("GAGAL: " + what)

func frames(count: int) -> void:
	for i in count:
		await process_frame

func _run() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	_test_money()
	_test_save()
	_test_map()
	_test_economy()
	await _test_game()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	print("%d pemeriksaan, %d gagal" % [checks, failures])
	if failures == 0:
		print("SEMUA TES LULUS")
	quit(1 if failures > 0 else 0)

func _test_money() -> void:
	check(KLGameState.money(1250000) == "Rp1.250.000", "format jutaan")
	check(KLGameState.money(950) == "Rp950", "format ratusan")
	check(KLGameState.money(-1000) == "-Rp1.000", "format negatif")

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
	var step := 0.4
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
	for node in KLMap.road_nodes():
		check(not KLMap.next_nodes(node).is_empty(), "persimpangan %s tersambung" % node)
	var solids := KLMap.solids()
	for i in solids.size():
		for j in range(i + 1, solids.size()):
			check(not solids[i].intersects(solids[j]), "bangunan %d & %d tidak bertumpuk" % [i, j])
	var spots := 0
	for x in range(-60, 60, 2):
		for z in range(-19, 19, 2):
			spots += int(KLMap.is_buildable(Vector2(x, z), 2.2))
	check(spots > 25, "ada cukup lahan bangun (%d)" % spots)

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
	check(g.panel.visible and g.panel.page == "Balai Desa", "interaksi membuka halaman lokasi")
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
		if absf(g.minigame.marker() - g.minigame._zone) < 0.03:
			g.minigame.hit()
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
			g.bank.deposit(500000), g.housing.upgrade_home(), g.housing.buy_home("small_house"), g.construction.buy_land("small_land"),
			g.shop.buy("Kayu", 40), g.shop.buy("Batu", 20)]:
		check(not message.begins_with("!"), message)
		g.report(message)
	var spot := Vector2.INF
	for x in range(-60, 60):
		for z in range(-19, 19):
			if spot == Vector2.INF and KLMap.is_buildable(Vector2(x, z), 2.0):
				spot = Vector2(x, z)
	check(not g.construction.build("kandang", spot).begins_with("!"), "membangun kandang")
	check(g.construction.build("kandang", spot).begins_with("!"), "tidak bisa menumpuk bangunan")
	check(g.livestock.capacity() == 12, "kandang menambah kapasitas")
	g.life.advance(1440)
	check(s.stat("customer") > 0, "warung melayani pelanggan")
	check(not g.livestock.collect().begins_with("!"), "ayam bertelur")
	check(s.bank > 500000, "bunga tabungan")

	# Semua halaman harus bisa digambar dengan data terisi.
	for page in KLMenuPanel.KEEPERS.keys() + ["bag", "quests", "travel", "phone", "build", "profile", "settings", "job"]:
		g.open_page(page)
		await process_frame
		check(g.panel._list.get_child_count() > 0, "halaman %s berisi" % page)
	g.panel.close()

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

	# Pemain tidak bisa menembus sungai atau bangunan.
	var home := KLMap.to_world(KLMap.PLACES["Rumah"].at)
	g.player_pos = KLMap.entrance("Rumah")
	for i in 400:
		g.player_pos = KLMap.slide(g.player_pos, Vector2(0, -0.08))
	check(g.player_pos.y > home.y, "dinding rumah menahan pemain")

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
	app.queue_free()
	await frames(2)
