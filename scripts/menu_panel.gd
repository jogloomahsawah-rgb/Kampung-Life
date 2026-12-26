extends Control
class_name KLMenuPanel

# Satu panel untuk semua menu. Setiap halaman hanya mendaftar baris; setelah
# sebuah aksi dijalankan, halaman digambar ulang dengan data terbaru.
signal closed

const KEEPERS := {
	"Warung Makan": ["Bu Sari", "Mau makan apa hari ini? Masih hangat semua."],
	"Pasar Desa": ["Pak Joko", "Beli benih, jual panen, semua ada di pasar."],
	"Balai Desa": ["Pak Lurah", "Selamat datang di Sukamaju! Rajin bekerja, desa ikut maju."],
	"Bengkel": ["Pak Darto", "Cari kendaraan? Yang di sini terawat semua."],
	"Agen Ekspedisi": ["Mbak Rina", "Paket menumpuk! Kami butuh kurir yang gesit."],
	"Penggilingan": ["Pak Slamet", "Dua padi jadi satu beras. Harganya lebih bagus."],
	"Kandang": ["Pak Budi", "Beri pakan, tunggu sebentar, lalu ambil hasilnya."],
	"Masjid": ["Ustadz Hasan", "Assalamualaikum. Mari berbagi untuk warga."],
	"Sekolah": ["Bu Guru Ani", "Belajar tidak kenal usia. Mau ikut kelas?"],
	"Embung": ["", "Air tenang, ikan banyak. Siapkan umpan!"],
	"Rumah": ["", "Rumah sendiri, tempat pulang paling nyaman."],
	"Warungku": ["", "Usahamu sendiri di Desa Sukamaju."]
}

var game: Node # main.gd
var page := ""
var _title: Label
var _money: Label
var _list: VBoxContainer
var _scroll: ScrollContainer
var _sheet: PanelContainer

func setup(main: Node) -> void:
	game = main
	theme = KLUi.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.45)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed:
			close())
	add_child(shade)
	_sheet = PanelContainer.new()
	_sheet.add_theme_stylebox_override("panel", KLUi.style(KLUi.PAPER, 20, 14))
	add_child(_sheet)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_sheet.add_child(box)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	box.add_child(header)
	_title = KLUi.label("", 25)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.clip_text = true
	header.add_child(_title)
	_money = KLUi.label("", 18, Color("#8a6410"))
	header.add_child(_money)
	var close_button := KLUi.button("Tutup", close, KLUi.RED, KLUi.PAPER, Vector2(84, 46))
	close_button.name = "Close"
	header.add_child(close_button)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 7)
	_scroll.add_child(_list)
	resized.connect(_layout)
	hide()

func _layout() -> void:
	var portrait := size.x < size.y
	var target := Vector2(minf(680, size.x - 24), size.y - (120 if portrait else 28))
	_sheet.position = (size - target) * 0.5
	_sheet.size = target

func open(id: String) -> void:
	page = id
	show()
	_layout()
	refresh()
	_scroll.scroll_vertical = 0

func close() -> void:
	if visible:
		hide()
		closed.emit()

func refresh() -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_money.text = KLGameState.money(game.state.cash)
	if KEEPERS.has(page):
		_title.text = "%s %s" % [KLMap.PLACES[page].icon, page]
		var keeper: Array = KEEPERS[page]
		_quote(keeper[0], keeper[1])
		_job_rows(page)
	match page:
		"Rumah": _home()
		"Warung Makan": _goods(KLShopSystem.WARUNG)
		"Pasar Desa": _market()
		"Balai Desa": _hall()
		"Bengkel": _garage()
		"Penggilingan": _mill()
		"Kandang": _livestock()
		"Masjid": _mosque()
		"Sekolah": _school()
		"Embung": _pond()
		"Warungku": _warung()
		"bag": _bag()
		"quests": _quests()
		"travel": _travel()
		"phone": _phone()
		"build": _build()
		"profile": _profile()
		"settings": _settings()
		"job": _job_rows(str(KLCareerSystem.JOBS.get(game.state.job_id, {}).get("location", "")))

# --- Komponen -------------------------------------------------------------

func _quote(who: String, text: String) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", KLUi.style(Color("#e6efd2"), 12, 10))
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_child(KLUi.label(("%s: “%s”" % [who, text]) if not who.is_empty() else text, 17, Color("#3d5a31"), true))
	_list.add_child(card)

func _section(text: String) -> void:
	_list.add_child(KLUi.label(text, 17, KLUi.MUTED))

# buttons: Array of [teks, callback, aktif]
func _row(icon: String, title: String, detail: String, buttons: Array = [], progress := -1.0) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", KLUi.style(KLUi.PAPER_DARK, 12, 8))
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	_list.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_child(row)
	var picture := KLUi.label(icon, 29)
	picture.custom_minimum_size.x = 42
	picture.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	picture.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(picture)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	texts.add_theme_constant_override("separation", -3)
	texts.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(texts)
	texts.add_child(KLUi.label(title, 18, KLUi.INK, true))
	if not detail.is_empty():
		texts.add_child(KLUi.label(detail, 14, KLUi.MUTED, true))
	if progress >= 0.0:
		var bar := KLUi.bar(KLUi.GREEN, Vector2(60, 8))
		bar.add_theme_stylebox_override("background", KLUi.style(Color("#d5c49a"), 5, 0))
		bar.value = progress * 100.0
		texts.add_child(bar)
	for entry in buttons:
		var callback: Callable = entry[1]
		var b := KLUi.button(entry[0], func(): _run(callback), KLUi.GREEN, KLUi.PAPER, Vector2(76, 48))
		b.add_theme_font_size_override("font_size", 16)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.disabled = entry.size() > 2 and not entry[2]
		row.add_child(b)

func _run(callback: Callable) -> void:
	var before := page
	var result: Variant = callback.call()
	if result is String and not result.is_empty():
		game.report(result)
	if visible and page == before:
		var scroll := _scroll.scroll_vertical
		refresh()
		_scroll.set_deferred("scroll_vertical", scroll)

func _rp(value: int) -> String:
	return KLGameState.money(value)

# --- Halaman lokasi --------------------------------------------------------

func _job_rows(place: String) -> void:
	var id: String = game.career.job_at(place)
	if id.is_empty():
		return
	var job: Dictionary = KLCareerSystem.JOBS[id]
	if game.state.job_id != id:
		_row(job.icon, "Lowongan: %s" % job.title, "Upah pokok %s • energi %d • butuh level %d" % [_rp(game.career.salary(id)), job.energy, job.level],
			[["Lamar", func(): return game.career.apply(id), game.state.level >= int(job.level)]])
		return
	var shifts: int = game.state.stat("shift_" + id)
	_row(job.icon, "Shift %s" % job.title, "%s. Upah pokok %s, energi %d. Naik gaji tiap %d shift (sudah %d)." % [job.task, _rp(game.career.salary(id)), job.energy, KLCareerSystem.RAISE_EVERY, shifts],
		[["Kerja", func(): return game.start_shift(), game.career.shift_problem().is_empty()]])
	var problem: String = game.career.shift_problem()
	if not problem.is_empty():
		_section(problem.trim_prefix("!"))

func _goods(items: Array) -> void:
	for item in items:
		var data: Dictionary = KLItems.DATA[item]
		var effect := ""
		if data.type == "food":
			effect = " • kenyang +%d" % data.restore
		elif data.type == "drink":
			effect = " • haus −%d" % data.restore
		var price := int(data.buy)
		_row(data.icon, item, "%s%s • punya %d" % [_rp(price), effect, game.state.item_count(item)], [
			["Beli 1", func(): return game.shop.buy(item), game.state.cash >= price],
			["Beli 5", func(): return game.shop.buy(item, 5), game.state.cash >= price * 5]])

func _market() -> void:
	var sellable := []
	for item in game.state.inventory:
		if int(KLItems.DATA.get(item, {}).get("sell", 0)) > 0:
			sellable.append(item)
	_section("Jual hasilmu" if not sellable.is_empty() else "Belum ada hasil untuk dijual.")
	for item in sellable:
		var count: int = game.state.item_count(item)
		var price := int(KLItems.DATA[item].sell)
		_row(KLItems.icon(item), "%s ×%d" % [item, count], "%s per buah • total %s" % [_rp(price), _rp(price * count)], [
			["Jual 1", func(): return game.shop.sell(item, 1)],
			["Semua", func(): return game.shop.sell(item, count)]])
	_section("Kebutuhan tani")
	_goods(KLShopSystem.PASAR)
	_section("Bahan bangunan")
	_goods(KLShopSystem.MATERIAL)

func _hall() -> void:
	_section("Koperasi desa • bunga 0,5% per hari")
	var state: KLGameState = game.state
	_row("🏦", "Tabungan %s" % _rp(state.bank), "Uang tabungan aman saat kamu pingsan.", [])
	for amount in [50000, 250000, 1000000]:
		_row("💰", _rp(amount), "", [
			["Nabung", func(): return game.bank.deposit(amount), state.cash >= amount],
			["Tarik", func(): return game.bank.withdraw(amount), state.bank >= amount]])
	_row("💰", "Semuanya", "", [
		["Nabung", func(): return game.bank.deposit(state.cash), state.cash > 0],
		["Tarik", func(): return game.bank.withdraw(state.bank), state.bank > 0]])
	_section("Tanah desa • batas bangunanmu %d" % game.construction.limit())
	for id in KLConstructionSystem.LAND:
		var land: Dictionary = KLConstructionSystem.LAND[id]
		var mine: bool = id in state.world_flags["owned_land"]
		_row("📍", land.name, "+%d bangunan • %s" % [land.slots, _rp(land.price)],
			[["Milikmu" if mine else "Beli", func(): return game.construction.buy_land(id), not mine and state.cash >= int(land.price)]])

func _garage() -> void:
	_section("Kendaraan")
	for id in KLTransportSystem.VEHICLES:
		var data: Dictionary = KLTransportSystem.VEHICLES[id]
		var mine: bool = id in game.state.vehicles
		_row(data.icon, data.name, "Kecepatan ×%.1f • %s" % [data.speed, "sudah milikmu" if mine else _rp(data.price)],
			[["Milikmu" if mine else "Beli", func(): return game.transport.buy(id), not mine and game.state.cash >= int(data.price)]])

func _mill() -> void:
	var batches: int = game.state.item_count("Padi") / 2
	_row("🌾", "Padi %d • Beras %d" % [game.state.item_count("Padi"), game.state.item_count("Beras")],
		"2 Padi jadi 1 Beras, ongkos %s. Beras laku %s." % [_rp(KLShopSystem.MILL_FEE), _rp(KLItems.DATA["Beras"].sell)], [
		["Giling 1", func(): return game.shop.mill(1), batches >= 1],
		["Semua", func(): return game.shop.mill(batches), batches >= 1]])

func _livestock() -> void:
	var farm: KLLivestockSystem = game.livestock
	_row("🧺", "Hewan %d/%d" % [farm.animals().size(), farm.capacity()],
		"%d lapar • %d siap diambil hasilnya" % [farm.hungry_count(), farm.ready_count()], [
		["Pakan", func(): return farm.feed_all(), farm.hungry_count() > 0],
		["Ambil", func(): return farm.collect(), farm.ready_count() > 0]])
	for kind in KLLivestockSystem.ANIMALS:
		var data: Dictionary = KLLivestockSystem.ANIMALS[kind]
		_row(data.icon, data.name, "%d %s tiap %d jam • %s" % [data.yield, data.product, data.minutes / 60, _rp(data.price)],
			[["Beli", func(): return farm.buy_animal(kind), game.state.cash >= int(data.price)]])
	_section("Pakan")
	_goods(["Pakan Ayam", "Pakan Sapi"])

func _mosque() -> void:
	var done: bool = int(game.state.world_flags.get("infaq_day", 0)) == game.state.day
	_row("🤲", "Infak Rp10.000", "Reputasi +1, sekali sehari.", [["Sudah" if done else "Infak", game.give_infaq, not done]])

func _school() -> void:
	var done: bool = int(game.state.world_flags.get("class_day", 0)) == game.state.day
	_row("🎓", "Kelas keterampilan Rp40.000", "+45 XP, 2 jam, energi 10. Sekali sehari.", [["Sudah" if done else "Ikut", game.take_class, not done]])

func _pond() -> void:
	_row("🎣", "Memancing", "Butuh 1 Umpan dan 6 energi • umpanmu %d" % game.state.item_count("Umpan"),
		[["Pancing", game.start_fishing, game.state.item_count("Umpan") > 0 and game.state.energy >= 6]])
	_goods(["Umpan"])

func _home() -> void:
	var housing: KLHousingSystem = game.housing
	var night: bool = game.life.can_sleep()
	_row("🛏", "Tidur sampai pagi", "Bangun pukul 06.00, energi jadi %d%%." % housing.sleep_energy() if night else "Bisa mulai pukul 18.00, atau saat energi di bawah 35.",
		[["Tidur", game.sleep_at_home, night or game.state.energy < 35]])
	_row("💤", "Istirahat 1 jam", "Energi +%d." % housing.nap_energy(), [["Rebahan", game.nap_at_home, game.state.energy < 100]])
	var home: Dictionary = KLHousingSystem.HOMES[game.state.home_id]
	var level := housing.home_level(game.state.home_id)
	var maxed := level >= int(home.max_level)
	_row("⬆", "%s level %d/%d" % [home.name, level, home.max_level], "Sudah maksimal." if maxed else "Tidur makin pulih • %s" % _rp(housing.upgrade_cost()),
		[["Upgrade", func(): return housing.upgrade_home(), not maxed and game.state.cash >= housing.upgrade_cost()]])
	_section("Pindah rumah")
	for id in KLHousingSystem.HOMES:
		if id == game.state.home_id:
			continue
		var other: Dictionary = KLHousingSystem.HOMES[id]
		var mine: bool = int(other.price) == 0 or id in game.state.owned_properties
		_row(other.icon, other.name, "Kenyamanan %d • %s" % [other.comfort, "milikmu" if mine else _rp(other.price)],
			[["Pindah" if mine else "Beli", func(): return housing.buy_home(id), mine or game.state.cash >= int(other.price)]])

func _warung() -> void:
	var b: KLBusinessSystem = game.business
	if not b.owned():
		_row("🚧", "Tanah kosong", "Dirikan warungmu di sini. Modal %s, stok awal gratis." % _rp(KLBusinessSystem.BUILD_COST),
			[["Bangun", func(): return b.build_warung(), game.state.cash >= KLBusinessSystem.BUILD_COST]])
		return
	var today := b.today()
	var is_open := bool(b.warung().get("open", true))
	_row("🏪", "%s • level %d" % [b.warung().get("name", "Warung"), b.level()],
		"Hari ini %d pelanggan, omzet %s. Buka 07.00–21.00." % [int(today.get("customers", 0)), _rp(int(today.get("revenue", 0)))],
		[["Tutup" if is_open else "Buka", func(): return b.toggle_open()]])
	var last := b.last_report()
	if not last.is_empty():
		_row("📈", "Laporan hari ke-%d" % int(last.day), "Omzet %s • biaya %s • selisih %s" % [_rp(last.revenue), _rp(last.cost), _rp(int(last.revenue) - int(last.cost))])
	_section("Rak %d/%d" % [b.stock_total(), b.capacity()])
	for product in KLBusinessSystem.PRODUCTS:
		var data: Dictionary = KLBusinessSystem.PRODUCTS[product]
		var own: int = game.state.item_count(product)
		var buttons := []
		if own > 0:
			buttons.append(["Pajang %d" % own, func(): return b.stock_from_bag(product)])
		if int(data.wholesale) > 0:
			buttons.append(["+10", func(): return b.restock(product, 10), game.state.cash >= int(data.wholesale) * 10])
		_row(KLItems.icon(product), "%s ×%d" % [product, int(game.state.business_stock.get(product, 0))],
			"Jual %s%s" % [_rp(data.retail), " • kulakan %s" % _rp(data.wholesale) if int(data.wholesale) > 0 else " • dari hasil sendiri"], buttons)
	_section("Kelola")
	if b.level() < 5:
		var cost: int = KLBusinessSystem.UPGRADE_COSTS[b.level() + 1]
		_row("⬆", "Upgrade ke level %d" % (b.level() + 1), "Pelanggan & kapasitas bertambah • %s" % _rp(cost), [["Upgrade", func(): return b.upgrade(), game.state.cash >= cost]])
	_row("👷", "Pegawai %d/%d" % [b.staff(), KLBusinessSystem.MAX_STAFF], "+15%% pelanggan • rekrut %s, gaji %s/hari" % [_rp(KLBusinessSystem.STAFF_COST), _rp(KLBusinessSystem.STAFF_SALARY)], [
		["Kurangi", func(): return b.fire_staff(), b.staff() > 0],
		["Rekrut", func(): return b.hire(), b.staff() < KLBusinessSystem.MAX_STAFF and game.state.cash >= KLBusinessSystem.STAFF_COST]])
	_row("💰", "Harga: %s" % KLBusinessSystem.PRICE_LABELS[b.price_level()], "Harga tinggi mengurangi pelanggan.", [["Ubah", func(): return b.cycle_price()]])

# --- Halaman umum ----------------------------------------------------------

func _bag() -> void:
	_title.text = "🎒 Tas"
	if game.state.inventory.is_empty():
		_quote("", "Tas kosong. Makanan ada di Warung Makan, benih di Pasar Desa.")
	for item in game.state.inventory:
		var data: Dictionary = KLItems.DATA.get(item, {})
		var type := str(data.get("type", ""))
		var buttons := []
		var detail := "Bahan"
		if type == "food":
			detail = "Kenyang +%d" % data.restore
			buttons.append(["Makan", func(): return game.shop.use(item), game.state.hunger < 100])
		elif type == "drink":
			detail = "Haus −%d" % data.restore
			buttons.append(["Minum", func(): return game.shop.use(item), game.state.thirst < 100])
		elif int(data.get("sell", 0)) > 0:
			detail = "Laku %s di Pasar Desa" % _rp(data.sell)
		_row(KLItems.icon(item), "%s ×%d" % [item, game.state.item_count(item)], detail, buttons)

func _quests() -> void:
	_title.text = "📋 Misi"
	var quests: KLQuestSystem = game.quests
	var quest := quests.current()
	if quest.is_empty():
		_quote("", "Semua misi utama selesai. Kamu Juragan Sukamaju sejati!")
	else:
		_section("Misi utama %d/%d" % [quests.main_index() + 1, KLQuestSystem.MAIN.size()])
		var value := quests.progress(quest)
		_row("⭐", quest.title, "%s\nHadiah %s • %s" % [quest.text, _rp(quest.reward), _progress_text(value, quest.target)], [], float(value) / quest.target)
	_section("Tugas hari ini")
	for task in quests.dailies():
		_row("✅" if task.done else "📍", task.title, "Hadiah %s • %s" % [_rp(task.reward), "selesai" if task.done else _progress_text(task.progress, task.target)], [], float(task.progress) / task.target)

func _progress_text(value: int, target: int) -> String:
	return "%s / %s" % ([_rp(value), _rp(target)] if target >= 10000 else [str(value), str(target)])

func _travel() -> void:
	_title.text = "🗺 Peta & ojek"
	var map := KLMiniMap.new()
	map.game = game
	_list.add_child(map)
	if not game.route.is_empty():
		_quote("", "Selesaikan antar paket dulu sebelum naik ojek.")
		return
	if not game.state.vehicles.is_empty():
		var active: String = game.transport.active()
		_row("🚲", "Kendaraan", "Dipakai: %s" % (KLTransportSystem.VEHICLES[active].name if not active.is_empty() else "jalan kaki"), [["Ganti", game.cycle_vehicle]])
	_section("Ojek %s, 5 menit" % _rp(KLTransportSystem.FARE))
	for place in KLMap.location_names():
		var here: bool = KLMap.nearest_location(game.player_pos) == place
		var icon: String = "🌾" if place == "Sawah" else KLMap.PLACES[place].icon
		_row(icon, place, "", [["Di sini" if here else "Ojek", func(): return game.take_ojek(place), not here and game.state.cash >= KLTransportSystem.FARE]])

func _phone() -> void:
	_title.text = "📱 Menu"
	var grid := GridContainer.new()
	grid.columns = 3 if size.x > 560 else 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_list.add_child(grid)
	for entry in [["📋 Misi", "quests"], ["🎒 Tas", "bag"], ["🗺 Peta", "travel"], ["🔨 Bangun", "build"], ["💼 Profil", "profile"], ["⚙ Pengaturan", "settings"]]:
		var b := KLUi.button(entry[0], func(): open(entry[1]), KLUi.PAPER_DARK, KLUi.INK, Vector2(0, 72))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 21)
		grid.add_child(b)
	_row("💾", "Simpan permainan", "Tersimpan otomatis tiap 30 detik di perangkat ini.", [["Simpan", game.save_now]])
	if not game.state.uid.is_empty():
		_row("☁", "Simpan ke cloud", game.state.email, [["Unggah", game.save_cloud]])
	_row("🚪", "Menu utama", "Permainan disimpan dulu.", [["Keluar", game.exit_to_menu]])

func _build() -> void:
	_title.text = "🔨 Bangun"
	var c: KLConstructionSystem = game.construction
	_quote("", "Berdirilah di rumput kosong, bangunan muncul di belakangmu. Terpakai %d/%d. Bahan ada di Pasar Desa." % [c.built().size(), c.limit()])
	for id in KLConstructionSystem.RECIPES:
		var recipe: Dictionary = KLConstructionSystem.RECIPES[id]
		var parts: Array[String] = []
		for material in recipe.materials:
			parts.append("%s %d/%d" % [material, game.state.item_count(material), recipe.materials[material]])
		_row(recipe.icon, recipe.name, "%s\n%s • %s" % [recipe.benefit, _rp(recipe.price), ", ".join(parts)],
			[["Bangun", func(): return game.build_here(id), c.missing(id).is_empty()]])
	if not c.built().is_empty():
		_section("Bangunanmu")
	for i in c.built().size():
		var recipe: Dictionary = KLConstructionSystem.RECIPES[c.built()[i].recipe]
		_row(recipe.icon, recipe.name, recipe.benefit, [["Bongkar", func(): return c.remove_at(i)]])

func _profile() -> void:
	var s: KLGameState = game.state
	_title.text = "💼 %s" % s.player_name
	_row("⭐", "Level %d" % s.level, "%d / %d XP" % [s.xp, s.xp_needed()], [], float(s.xp) / s.xp_needed())
	_row("💼", s.job_title, "%d shift selesai" % s.stat("shift"))
	_row("💰", "Kekayaan %s" % _rp(s.cash + s.bank), "Tunai %s • tabungan %s" % [_rp(s.cash), _rp(s.bank)])
	_row("👍", "Reputasi %d" % s.reputation, "Makin tinggi, makin banyak pelanggan warungmu.")
	_row("📈", "Total pendapatan %s" % _rp(s.stat("earned")), "%d panen • %d ikan • %d pelanggan" % [s.stat("harvest"), s.stat("fish"), s.stat("customer")])

func _settings() -> void:
	_title.text = "⚙ Pengaturan"
	_row("🔊", "Efek suara", "", [["Aktif" if KLSettings.sound else "Mati", func(): KLSettings.sound = not KLSettings.sound; game.apply_settings()]])
	_row("🎵", "Musik", "", [["Aktif" if KLSettings.music else "Mati", func(): KLSettings.music = not KLSettings.music; game.apply_settings()]])
	_row("📱", "Kualitas grafis", "Pilih Hemat bila permainan tersendat.", [[KLSettings.QUALITY[KLSettings.quality], func(): KLSettings.quality = (KLSettings.quality + 1) % 3; game.apply_settings()]])

func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_pressed() and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()
