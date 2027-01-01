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
	"Mal Sukaraja": ["Kak Vina", "Selamat datang di Mal Sukaraja! Lagi banyak diskon, lho."],
	"Alun-alun": ["", "Jantung Kota Sukaraja. Duduk santai, jajan, dan lihat orang lewat."],
	"Rumah": ["", "Rumah sendiri, tempat pulang paling nyaman."],
	"Warungku": ["", "Usahamu sendiri di Desa Sukamaju."]
}

var game: Node # main.gd
var page := ""
var _title: Label
var _icon: TextureRect
var _back: Button
var _trail: Array[String] = [] # halaman sebelumnya, untuk tombol kembali
var _money: Label
var _list: VBoxContainer
var _scroll: ScrollContainer
var _sheet: PanelContainer

var _confirm_delete := false
var _far_city := "" # kota yang dilihat di peta Jawa
var _sure_ride := ""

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
	_sheet.add_theme_stylebox_override("panel", KLUi.edge(KLUi.GOLD, Color(KLUi.PAPER, 0.97), 14))
	add_child(_sheet)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_sheet.add_child(box)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	box.add_child(header)
	_back = KLUi.set_icon(KLUi.button("", back, KLUi.PAPER_DARK, KLUi.INK, Vector2(48, 44)), "t_back", 20)
	_back.name = "Back"
	header.add_child(_back)
	_icon = TextureRect.new()
	_icon.custom_minimum_size = Vector2(38, 38)
	_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	header.add_child(_icon)
	_title = KLUi.heading("", 24)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.clip_text = true
	header.add_child(_title)
	_money = KLUi.label("", 18, KLUi.GOLD)
	header.add_child(_money)
	var close_button := KLUi.set_icon(KLUi.button("", close, KLUi.PAPER_DARK, KLUi.INK, Vector2(52, 44)), "t_close", 20)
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
	if not visible:
		_trail.clear()
	elif id != page:
		_trail.append(page)
	_turn_to(id)

# Kembali ke halaman sebelumnya; dari halaman pertama, panel ditutup.
func back() -> void:
	if _trail.is_empty():
		close()
	else:
		_turn_to(_trail.pop_back())

func _turn_to(id: String) -> void:
	_confirm_delete = false
	_far_city = ""
	_sure_ride = ""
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
	_back.visible = not _trail.is_empty()
	_icon.visible = KLUi.has_icon(page)
	if _icon.visible:
		_icon.texture = KLUi.icon(page)
	if KEEPERS.has(page):
		_title.text = "%s %s" % [KLMap.PLACES[page].icon, KLKota.localize(page)]
		var keeper: Array = KEEPERS[page]
		_quote(keeper[0], keeper[1])
		_job_rows(page)
		_project_rows(page)
	if page.begins_with("warga:"):
		_villager(page.trim_prefix("warga:"))
	match page:
		"Rumah": _home()
		"Warung Makan": _goods(KLShopSystem.warung_menu())
		"Pasar Desa": _market()
		"Balai Desa": _hall()
		"Bengkel": _garage()
		"Penggilingan": _mill()
		"Kandang": _livestock()
		"Masjid": _mosque()
		"Sekolah": _school()
		"Embung": _pond()
		"Mal Sukaraja": _leisure(["stroll", "arcade", "cinema"], ["Roti", "Air Mineral", "Beras", "Sayur"])
		"Alun-alun": _leisure(["bench", "photo"], KLShopSystem.WARUNG)
		"Warungku": _warung()
		"bag": _bag()
		"quests": _quests()
		"travel": _travel()
		"java": _java()
		"phone": _phone()
		"build": _build()
		"profile": _profile()
		"settings": _settings()
		"jobs": _jobs()
		"ventures": _ventures()
		"cook": _cook()
		"wardrobe": _wardrobe()
		"storage": _storage()
		"bank": _bank()
		"messages": _messages()
		"property": _property()
		"job": _job_rows(str(KLCareerSystem.JOBS.get(game.state.job_id, {}).get("location", "")))

# --- Komponen -------------------------------------------------------------

func _quote(who: String, text: String) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", KLUi.style(Color("#1a2a2c"), 7, 11))
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_child(KLUi.label(KLKota.localize(("%s: “%s”" % [who, text]) if not who.is_empty() else text), 17, Color("#bfe3cf"), true))
	_list.add_child(card)

func _section(text: String) -> void:
	var l := KLUi.label(KLKota.localize(text), 15, KLUi.MUTED, true)
	_list.add_child(l)

# buttons: Array of [teks, callback, aktif]
func _row(icon: String, title: String, detail: String, buttons: Array = [], progress := -1.0) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", KLUi.style(Color("#1b222d"), 7, 9))
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	_list.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_child(row)
	row.add_child(KLUi.picture(icon))
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	texts.add_theme_constant_override("separation", -3)
	texts.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(texts)
	texts.add_child(KLUi.label(KLKota.localize(title), 18, KLUi.INK, true))
	if not detail.is_empty():
		texts.add_child(KLUi.label(KLKota.localize(detail), 14, KLUi.MUTED, true))
	if progress >= 0.0:
		var bar := KLUi.bar(KLUi.GREEN, Vector2(60, 8))
		bar.add_theme_stylebox_override("background", KLUi.style(Color("#323d4b"), 3, 0))
		bar.value = progress * 100.0
		texts.add_child(bar)
	for entry in buttons:
		var callback: Callable = entry[1]
		var b := KLUi.button(entry[0], func(): _run(callback), KLUi.GOLD, KLUi.PAPER, Vector2(76, 48))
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
	_row(job.icon, "%s (%s)" % [job.title, game.career.rank(id)], "%s. Upah pokok %s, energi %d. Naik jabatan tiap %d shift (sudah %d)." % [job.task, _rp(game.career.salary(id)), job.energy, KLCareerSystem.RAISE_EVERY, shifts],
		[["Kerja", func(): return game.start_shift(), game.career.shift_problem().is_empty()]])
	_job_quest_row()
	var problem: String = game.career.shift_problem()
	if not problem.is_empty():
		_section(problem.trim_prefix("!"))

# Proyek aktif yang tempat kerjanya di lokasi ini.
func _project_rows(place: String) -> void:
	for project in game.freelance.at_place(place):
		var problem: String = game.freelance.problem()
		_project_row(project, [["Kerjakan", func(): return game.work_project(project.id), problem.is_empty()]])
		if not problem.is_empty():
			_section(problem.trim_prefix("!"))

func _project_row(project: Dictionary, buttons: Array) -> void:
	var data: Dictionary = KLFreelanceSystem.PROJECTS[project.id]
	var left: int = game.freelance.days_left(project)
	_row(data.icon, "Proyek: %s" % data.title, "%s • sesi %d/%d • %s\n%s, bayaran sekitar %s" % [data.at, int(project.done), data.sessions,
		"hari terakhir!" if left <= 0 else "sisa %d hari" % left, data.client, _rp(KLKota.wage(int(data.pay)))], buttons, float(project.done) / int(data.sessions))

func _jobs() -> void:
	_title.text = "Cari kerja"
	var s: KLGameState = game.state
	if s.job_id != "none":
		_section("Pekerjaan tetapmu")
		var mine: Dictionary = KLCareerSystem.JOBS[s.job_id]
		_row(mine.icon, "%s (%s)" % [mine.title, game.career.rank(s.job_id)], "Masuk kerja di %s, pukul 06.00–18.00. Upah pokok %s." % [mine.location, _rp(game.career.salary(s.job_id))],
			[["Berhenti", func(): return game.career.resign()]])
	else:
		_quote("", "Lamar kerja tetap, ambil kerja lepas, atau buka usaha sendiri di menu Usaha. Boleh semuanya.")
	var f: KLFreelanceSystem = game.freelance
	if not f.active().is_empty():
		_section("Proyek berjalan %d/%d" % [f.active().size(), KLFreelanceSystem.MAX_ACTIVE])
		for project in f.active():
			_project_row(project, [])
	_section("Kerja lepas • tawaran berganti tiap hari")
	for id in f.offers():
		var data: Dictionary = KLFreelanceSystem.PROJECTS[id]
		_row(data.icon, data.title, "%s • %s • %d sesi, tenggat %d hari\nSekitar %s • butuh level %d" % [data.client, data.at, data.sessions, data.days, _rp(KLKota.wage(int(data.pay))), data.level],
			[["Ambil", func(): return f.accept(id), s.level >= int(data.level) and f.active().size() < KLFreelanceSystem.MAX_ACTIVE]])
	_section("Lowongan kerja tetap")
	for id in KLCareerSystem.JOBS:
		if id == s.job_id:
			continue
		var job: Dictionary = KLCareerSystem.JOBS[id]
		_row(job.icon, job.title, "%s • %s per shift • butuh level %d\n%s" % [job.location, _rp(game.career.salary(id)), job.level, job.task],
			[["Lamar", func(): return game.career.apply(id), s.level >= int(job.level)]])

func _business_quest_row() -> void:
	var quest: Dictionary = game.quests.business_quest()
	if quest.is_empty():
		return
	var value: int = game.quests.progress(quest)
	_section("Misi wirausaha %d/%d" % [game.quests.business_index() + 1, KLQuestSystem.BUSINESS_QUESTS.size()])
	_row("📈", quest.title, "%s\nHadiah %s • %s" % [quest.text, _rp(quest.reward), _progress_text(value, quest.target)], [], float(value) / quest.target)

func _ventures() -> void:
	_title.text = "Usaha"
	var s: KLGameState = game.state
	var v: KLVentureSystem = game.ventures
	_quote("", "Laba masuk tiap pagi. Usaha yang tidak diurus makin sepi, jadi rawat sendiri atau bayar pengelola.")
	_business_quest_row()
	_section("Warung")
	_row("🏪", game.business.warung().get("name", "Warung sendiri"), "Level %d, atur stok dan harga di lokasi Warungku." % game.business.level() if game.business.owned() else "Bangun di lokasi Warungku • modal %s" % _rp(KLBusinessSystem.BUILD_COST))
	if not v.owned().is_empty():
		_section("Usahamu")
	for id in KLVentureSystem.VENTURES:
		if not v.owns(id):
			continue
		var data: Dictionary = KLVentureSystem.VENTURES[id]
		var maxed := v.level(id) >= KLVentureSystem.MAX_LEVEL
		_row(data.icon, "%s level %d" % [data.name, v.level(id)], "Kondisi %d%% • laba sekitar %s/hari\nUrus: bahan %s" % [v.care(id), _rp(v.daily_income(id)), _rp(v.supply_cost(id))],
			[["Urus", func(): return v.tend(id), v.care(id) < 100 and s.cash >= v.supply_cost(id)]], v.care(id) / 100.0)
		_row("👷", "Kelola %s" % data.name, "Pengelola %s/hari%s" % [_rp(v.wage(id)), " • level maksimal" if maxed else "\nUpgrade %s" % _rp(v.upgrade_cost(id))],
			[["Berhentikan" if v.managed(id) else "Rekrut", func(): return v.toggle_manager(id)],
			["Upgrade", func(): return v.upgrade(id), not maxed and s.cash >= v.upgrade_cost(id)]])
	if v.owned().size() < KLVentureSystem.VENTURES.size():
		_section("Buka usaha baru")
	for id in KLVentureSystem.VENTURES:
		if v.owns(id):
			continue
		var data: Dictionary = KLVentureSystem.VENTURES[id]
		_row(data.icon, data.name, "Modal %s • laba sekitar %s/hari\nButuh reputasi %d (punyamu %d)" % [_rp(data.price), _rp(data.income), data.reputation, s.reputation],
			[["Buka", func(): return v.open_venture(id), s.cash >= int(data.price) and s.reputation >= int(data.reputation)]])

func _job_quest_row() -> void:
	var quest: Dictionary = game.quests.job_quest()
	if quest.is_empty():
		return
	var value: int = game.quests.progress(quest)
	_row("📋", "Misi kerja %d/4: %s" % [game.quests.job_index() + 1, quest.title], "%s\nHadiah %s • %s" % [quest.text, _rp(quest.reward), _progress_text(value, quest.target)], [], float(value) / quest.target)

func _villager(who: String) -> void:
	var quests: KLQuestSystem = game.quests
	_title.text = "💬 " + who
	_quote(who, game.villager_line)
	_row("❤", quests.friend_title(who), "Pertemanan %d / 100" % quests.friendship(who), [], quests.friendship(who) / 100.0)
	if quests.side_quest(who).is_empty():
		_section("Semua permintaan %s sudah kamu bantu." % who)
	else:
		_side_row(who, true)
	if int(game.state.world_flags.get("gift_" + who, 0)) == game.state.day:
		_section("Hadiah hari ini sudah diberikan.")
		return
	for item in game.state.inventory:
		if KLItems.DATA.get(item, {}).get("type", "") in ["food", "drink"]:
			_row("🎁", "Beri %s" % item, "Pertemanan +8, sekali sehari.", [["Beri", func(): return quests.gift(who, item)]])

func _side_row(who: String, here: bool) -> void:
	var quests: KLQuestSystem = game.quests
	var quest := quests.side_quest(who)
	var text: String = quest.text
	if not quests.side_accepted(who):
		_row("❗", quest.title, "“%s”\nHadiah %s" % [text, _rp(quest.reward)], [["Terima", func(): return quests.accept_side(who)]] if here else [])
		return
	if quest.has("items"):
		var parts: Array[String] = []
		for item in quest.items:
			parts.append("%s %s %d/%d" % [KLItems.icon(item), item, game.state.item_count(item), quest.items[item]])
		text = ", ".join(parts)
	var value := quests.side_progress(who)
	_row("❓" if quests.side_ready(who) else "📍", "%s • %s" % [quest.title, who] if not here else quest.title,
		"%s\nHadiah %s • %d / %d%s" % [text, _rp(quest.reward), value[0], value[1], " • temui %s" % who if not here and quests.side_ready(who) else ""],
		[["Selesai", func(): return quests.finish_side(who), quests.side_ready(who)]] if here else [], float(value[0]) / value[1])

func _goods(items: Array) -> void:
	for item in items:
		var data: Dictionary = KLItems.DATA[item]
		var effect := ""
		if data.type == "food":
			effect = " • kenyang +%d" % data.restore
		elif data.type == "drink":
			effect = " • haus −%d" % data.restore
		var price := KLItems.buy_price(item)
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
		var price := KLItems.sell_price(item)
		_row(KLItems.icon(item), "%s ×%d" % [item, count], "%s per buah • total %s" % [_rp(price), _rp(price * count)], [
			["Jual 1", func(): return game.shop.sell(item, 1)],
			["Semua", func(): return game.shop.sell(item, count)]])
	_section("Kebutuhan tani")
	_goods(KLShopSystem.PASAR)
	_section("Bahan bangunan")
	_goods(KLShopSystem.MATERIAL)

func _hall() -> void:
	_bank_rows()
	_land_rows()

func _bank() -> void:
	_title.text = "Bank"
	_row("💰", "Dompet %s" % _rp(game.state.cash), "Uang tunai yang kamu bawa.")
	_bank_rows()
	if game.business.owned():
		_section("Kas usaha")
		_row("🏪", "Kas warung %s" % _rp(game.business.balance()), "Terpisah dari uang pribadi.", [["Ambil", func(): return game.business.withdraw(), game.business.balance() > 0]])

func _property() -> void:
	_title.text = "Properti"
	_home()
	_land_rows()

func _bank_rows() -> void:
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

func _land_rows() -> void:
	var state: KLGameState = game.state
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
	_vehicle_care()

func _vehicle_care() -> void:
	var t: KLTransportSystem = game.transport
	if game.state.vehicles.is_empty():
		return
	_section("Bensin & servis")
	for id in game.state.vehicles:
		var data: Dictionary = KLTransportSystem.VEHICLES[id]
		var buttons := []
		for entry in [["fuel", "Isi"], ["condition", "Servis"]]:
			var cost := t.care_cost(entry[0], id)
			if entry[0] == "condition" or float(data.burn) > 0.0:
				buttons.append(["%s %s" % [entry[1], _rp(cost)] if cost > 0 else entry[1], func(): return t.care(entry[0], id), cost > 0 and game.state.cash >= cost])
		_row(data.icon, data.name, "%sKondisi %d%%" % ["Bensin %d%% • " % ceili(t.level("fuel", id)) if float(data.burn) > 0.0 else "", ceili(t.level("condition", id))], buttons)

func _cook() -> void:
	_title.text = "🍳 Memasak"
	_section("Sekali masak 30 menit, jadi 2 porsi.")
	for dish in KLShopSystem.RECIPES:
		var needs: Dictionary = KLShopSystem.RECIPES[dish].needs
		var parts: Array[String] = []
		for item in needs:
			parts.append("%s %s %d/%d" % [KLItems.icon(item), item, game.state.item_count(item), needs[item]])
		_row(KLItems.icon(dish), dish, "%s\nKenyang +%d" % [", ".join(parts), KLItems.DATA[dish].restore], [["Masak", func(): game.cook(dish), game.shop.can_cook(dish)]])

func _wardrobe() -> void:
	_title.text = "👕 Lemari pakaian"
	var editor := KLLookEditor.new().setup(game.state.world_flags.get("look", {}), game.state.gender == "Perempuan", ["style", "shirt", "pants", "extra"])
	editor.changed.connect(func(): game.set_look(editor.look))
	_list.add_child(editor)

func _storage() -> void:
	_title.text = "📦 Lemari & kulkas"
	var stored: Dictionary = game.shop.storage()
	_section("Tersimpan %d/%d" % [game.shop.stored_total(), KLShopSystem.STORAGE])
	for item in stored:
		_row(KLItems.icon(item), "%s ×%d" % [item, int(stored[item])], "", [["Ambil", func(): return game.shop.take_out(item)]])
	_section("Isi tas")
	for item in game.state.inventory:
		_row(KLItems.icon(item), "%s ×%d" % [item, game.state.item_count(item)], "", [["Simpan", func(): return game.shop.put_away(item)]])

func _messages() -> void:
	_title.text = "Pesan"
	_section("Kabar terbaru")
	if game.messages.is_empty():
		_quote("", "Belum ada kabar.")
	for i in mini(8, game.messages.size()):
		_quote("", game.messages[i])
	_section("Kontak warga")
	var hour: float = game.state.hour + game.state.minute / 60.0
	for i in KLVillagers.PEOPLE.size():
		var data: Dictionary = KLVillagers.PEOPLE[i]
		_row("👷" if hour >= 6.5 and hour < 16 else "👋", "%s • %s" % [data.name, data.job], "%s\n%s" % [KLVillagers.activity(i, hour), game.quests.friend_title(data.name)])

func _mill() -> void:
	var batches: int = game.state.item_count("Padi") / 2
	_row("🌾", "Padi %d • Beras %d" % [game.state.item_count("Padi"), game.state.item_count("Beras")],
		"2 Padi jadi 1 Beras, ongkos %s. Beras laku %s." % [_rp(KLShopSystem.MILL_FEE), _rp(KLItems.sell_price("Beras"))], [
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

func _leisure(activities: Array, goods: Array) -> void:
	_section("Hiburan")
	for id in activities:
		var data: Array = KLGame.LEISURE[id]
		_row(data[0], data[1], "%s • %d menit • suasana hati +%d" % ["Gratis" if data[2] == 0 else _rp(data[2]), data[3], data[4]],
			[["Mulai", func(): return game.leisure(id), game.state.cash >= int(data[2])]])
	_section("Jajan")
	_goods(goods)

func _home() -> void:
	var housing: KLHousingSystem = game.housing
	_section("Tidur di kasur, masak di kompor, simpan barang di lemari.")
	var home: Dictionary = KLHousingSystem.HOMES[game.state.home_id]
	var level := housing.home_level(game.state.home_id)
	var maxed := level >= int(home.max_level)
	_row("⬆", "%s level %d/%d" % [housing.home_name(game.state, game.state.home_id), level, home.max_level], ("Rumah sewa, %s tiap Senin." % _rp(housing.rent_price(game.state.home_id))) if housing.renting() else ("Kamar sementara, %s tiap Senin. Beli atau sewa rumah kalau sudah betah." % _rp(KLKota.cost(KLHousingSystem.KOS))) if housing.kos() else "Sudah maksimal." if maxed else "Tidur makin pulih • %s" % _rp(housing.upgrade_cost()),
		[["Upgrade", func(): return housing.upgrade_home(), not maxed and not housing.renting() and not housing.kos() and game.state.cash >= housing.upgrade_cost()]])
	_section("Perabot • tagihan listrik & air %s tiap Senin" % _rp(housing.bill()))
	for id in KLHousingSystem.FURNITURE:
		var data: Dictionary = KLHousingSystem.FURNITURE[id]
		_row(data.icon, data.name, "Kenyamanan +%d • %s" % [data.comfort, "sudah ada" if housing.owns(id) else _rp(data.price)],
			[["Milikmu" if housing.owns(id) else "Beli", func(): return housing.buy_furniture(id), not housing.owns(id) and game.state.cash >= int(data.price)]])
	_section("Pindah rumah")
	for id in KLHousingSystem.HOMES:
		if id == game.state.home_id and not housing.renting():
			continue
		var other: Dictionary = KLHousingSystem.HOMES[id]
		var mine: bool = int(other.price) == 0 or id in game.state.owned_properties
		var buttons := [["Pindah" if mine else "Beli", func(): return housing.buy_home(id), mine or game.state.cash >= housing.price(id)]]
		if not mine and id != game.state.home_id:
			buttons.push_front(["Sewa", func(): return housing.rent_home(id), game.state.cash >= housing.rent_price(id)])
		_row(other.icon, housing.home_name(game.state, id), "Kenyamanan %d • %s" % [other.comfort, "milikmu" if mine else "beli %s atau sewa %s/minggu" % [_rp(housing.price(id)), _rp(housing.rent_price(id))]], buttons)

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
	_row("💰", "Kas usaha %s" % _rp(b.balance()), "Total masuk %s • keluar %s" % [_rp(int(b.warung().get("income", 0))), _rp(int(b.warung().get("expense", 0)))], [["Ambil", func(): return b.withdraw(), b.balance() > 0]])
	for order in b.orders():
		_row("🚚", "%d %s di jalan" % [int(order.amount), order.product], "Tiba sekitar %d menit lagi." % maxi(1, int(order.at) - game.state.total_minutes()))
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
			buttons.append(["+10", func(): return b.restock(product, 10), b.can_afford(int(data.wholesale) * 10) and b.supply_left(product) >= 10])
		_row(KLItems.icon(product), "%s ×%d" % [product, int(game.state.business_stock.get(product, 0))],
			"Jual %s%s" % [_rp(data.retail), " • supplier %s, sisa %d" % [_rp(data.wholesale), b.supply_left(product)] if int(data.wholesale) > 0 else " • dari hasil sendiri"], buttons)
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
	_title.text = "Tas"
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
			detail = "Laku %s di Pasar Desa" % _rp(KLItems.sell_price(item))
		_row(KLItems.icon(item), "%s ×%d" % [item, game.state.item_count(item)], detail, buttons)

func _quests() -> void:
	_title.text = "Misi"
	var quests: KLQuestSystem = game.quests
	var quest := quests.current()
	if quest.is_empty():
		_quote("", "Semua misi utama selesai. Kamu Juragan Sukamaju sejati!")
	else:
		_section("Misi utama %d/%d" % [quests.main_index() + 1, KLQuestSystem.MAIN.size()])
		var value := quests.progress(quest)
		_row("⭐", quest.title, "%s\nHadiah %s • %s" % [quest.text, _rp(quest.reward), _progress_text(value, quest.target)], [], float(value) / quest.target)
	if not quests.job_quest().is_empty():
		_section("Misi kerja • %s" % game.state.job_title)
		_job_quest_row()
	_business_quest_row()
	_section("Misi sampingan")
	var waiting: Array[String] = []
	for who in KLQuestSystem.SIDE:
		if quests.side_accepted(who):
			_side_row(who, false)
		elif not quests.side_quest(who).is_empty():
			waiting.append(who)
	if not waiting.is_empty():
		_row("❗", "Butuh bantuan", "Temui di jalan desa: %s." % ", ".join(waiting))
	_section("Tugas hari ini")
	for task in quests.dailies():
		_row("✅" if task.done else "📍", task.title, "Hadiah %s • %s" % [_rp(task.reward), "selesai" if task.done else _progress_text(task.progress, task.target)], [], float(task.progress) / task.target)

func _progress_text(value: int, target: int) -> String:
	return "%s / %s" % ([_rp(value), _rp(target)] if target >= 10000 else [str(value), str(target)])

func _travel() -> void:
	_title.text = "Peta & ojek"
	var map := KLMiniMap.new()
	map.game = game
	_list.add_child(map)
	if KLMap.city_id != KLKota.AWAL:
		_list.add_child(KLUi.label(KLKota.SUMBER, 12, KLUi.MUTED, true))
	_row("java", "Merantau ke kota lain", "Kamu di %s. Ada %d kota lain di Pulau Jawa." % [KLKota.title(KLMap.city_id), KLKota.DATA.size() - 1], [["Lihat", func(): open("java")]])
	_section("Ketuk peta atau tekan Tuju untuk dipandu berlian kuning.")
	if game.waypoint.is_finite():
		_row("📍", "Tujuan aktif", "", [["Hapus", func(): game.waypoint = Vector2.INF]])
	if not game.route.is_empty():
		_quote("", "Selesaikan antar paket dulu sebelum naik ojek.")
		return
	if not game.state.vehicles.is_empty():
		var active: String = game.transport.active()
		_row("🚲", "Kendaraan", "Dipakai: %s" % (KLTransportSystem.VEHICLES[active].name if not active.is_empty() else "jalan kaki"), [["Ganti", game.cycle_vehicle]])
	_section("Ojek %s, 5 menit" % _rp(KLTransportSystem.FARE))
	for place in KLMap.location_names():
		var here: bool = KLMap.nearest_location(game.player_pos) == place # posisi di luar ruangan
		var icon: String = "🌾" if place == "Sawah" else KLMap.PLACES[place].icon
		_row(icon, place, "", [["Tuju", func(): return game.set_waypoint(KLMap.entrance(place), place), not here], ["Di sini" if here else "Ojek", func(): return game.take_ojek(place), not here and game.state.cash >= KLTransportSystem.FARE]])

# Peta Pulau Jawa: pilih kota, bandingkan, lalu berangkat.
func _java() -> void:
	var here := KLRantauSystem.city(game.state)
	if not KLKota.DATA.has(_far_city):
		_far_city = here
	_title.text = "Merantau"
	var map := KLJavaMap.new()
	map.here = here
	map.owned = KLKota.DATA.keys().filter(game.rantau.has_assets)
	map.select(_far_city)
	map.picked.connect(func(id: String) -> void:
		_far_city = id
		_sure_ride = ""
		refresh())
	_list.add_child(map)
	var data := KLKota.data(_far_city)
	_row("🏘", "%s, %s" % [data.nama, data.prov], "%s\n%s" % [data.ciri, KLJavaMap.facts(_far_city)])
	if _far_city == here:
		_section("Kamu tinggal di sini. Ketuk kota lain di peta untuk melihat ongkosnya.")
		return
	if game.rantau.has_assets(_far_city):
		var mine: String = game.rantau.summary(_far_city)
		_row("📦", "Pernah kamu tinggali", ("Milikmu di sana: %s. " % mine if not mine.is_empty() else "") + "Semuanya kembali seperti saat kamu pergi.")
	var km := KLKota.distance(here, _far_city)
	_section("Berangkat ke %s, %d km" % [data.nama, km])
	for ride in KLKota.RIDES:
		var way: Dictionary = KLKota.RIDES[ride]
		if ride == "mobil" and not "car" in game.state.vehicles:
			continue
		var problem: String = game.rantau.problem(_far_city, ride)
		_row(way.icon, way.nama, "%s • %d jam • energi %d%s" % [_rp(KLKota.fare(ride, km)), KLKota.hours(ride, km), way.lelah, "\n" + problem.trim_prefix("!") if not problem.is_empty() else ""],
			[["Yakin?" if _sure_ride == ride else "Berangkat", func() -> String: return _leave_for(ride), problem.is_empty()]])
	_section("Ikut pindah: uang, tabungan, tas, kendaraan, pekerjaan, teman, dan misi. Rumah, tanah, ternak, sawah, dan warung ditinggal dan berhenti sampai kamu pulang. Kontrakan dilepas.")

# Tekan dua kali: sekali untuk melihat akibatnya, sekali untuk berangkat.
func _leave_for(ride: String) -> String:
	if _sure_ride != ride:
		_sure_ride = ride
		return ""
	_sure_ride = ""
	return game.depart(_far_city, ride)

# Aplikasi di layar HP: [halaman dan nama ikon, tulisan].
const APPS := [["quests", "Misi"], ["bag", "Tas"], ["travel", "Peta"], ["java", "Merantau"], ["jobs", "Kerja"], ["ventures", "Usaha"],
	["bank", "Bank"], ["property", "Properti"], ["build", "Bangun"], ["messages", "Pesan"], ["profile", "Profil"], ["settings", "Setelan"]]

# Jam besar seperti layar depan HP; warnanya mengikuti waktu.
func _phone_clock() -> void:
	var s: KLGameState = game.state
	var night := s.hour >= 18 or s.hour < 5
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", KLUi.style(Color("#27386b") if night else Color("#2f7fb8") if s.hour >= 9 and s.hour < 16 else Color("#b8683a"), 16, 12))
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	_list.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_child(row)
	var clock := KLUi.label("%02d.%02d" % [s.hour, s.minute], 40, Color.WHITE)
	clock.add_theme_font_override("font", KLUi.bold())
	row.add_child(clock)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	texts.mouse_filter = Control.MOUSE_FILTER_PASS
	texts.add_theme_constant_override("separation", -2)
	row.add_child(texts)
	texts.add_child(KLUi.label("%s, hari %d" % [s.day_name(), s.day], 17, Color.WHITE, true))
	texts.add_child(KLUi.label("%s • level %d" % [KLKota.title(KLMap.city_id), s.level], 14, Color(1, 1, 1, 0.85), true))
	row.add_child(KLUi.picture("🌧" if game.farm.is_raining() else "🌙" if night else "☀", 52))

func _phone() -> void:
	_title.text = "HP"
	_phone_clock()
	var grid := GridContainer.new()
	grid.columns = 6 if size.x > 660 else 4
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 8)
	_list.add_child(grid)
	for entry in APPS:
		var b := KLUi.app_button(entry[0], entry[1], func(): open(entry[0]))
		b.name = entry[0]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(b)
	_row("t_save", "Simpan permainan", "Tersimpan otomatis tiap 30 detik di perangkat ini.", [["Simpan", game.save_now]])
	if not game.state.uid.is_empty():
		var note: String = game.state.cloud_note
		_row("t_cloud", "Simpan ke cloud", game.state.email + "\n" + (note if not note.is_empty() else "Terunggah otomatis setiap kamu tidur di rumah."), [["Unggah", game.save_cloud]])
	else:
		_row("t_cloud", "Simpan cloud tidak aktif", "Kemajuan hanya ada di perangkat ini. Masuk lewat Menu utama, lalu Akun & simpan cloud.")
	if not game.state.uid.is_empty():
		_row("t_lock", "Keluar akun", "Save di perangkat ini tetap ada.", [["Logout", game.logout]])
	_row("t_exit", "Menu utama", "Permainan disimpan dulu.", [["Keluar", game.exit_to_menu]])

func _build() -> void:
	_title.text = "Bangun"
	var c: KLConstructionSystem = game.construction
	_quote("", "Berdirilah di rumput kosong wilayah desa, bangunan muncul di depanmu. Terpakai %d/%d. Bahan ada di Pasar Desa." % [c.built().size(), c.limit()])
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
	_title.text = s.player_name
	_row("⭐", "Level %d" % s.level, "%d / %d XP" % [s.xp, s.xp_needed()], [], float(s.xp) / s.xp_needed())
	_row("💼", s.job_title + (" (%s)" % game.career.rank(s.job_id) if s.job_id != "none" else ""), "%d shift selesai" % s.stat("shift"))
	_row("💰", "Kekayaan %s" % _rp(s.cash + s.bank + game.business.balance()), "Tunai %s • tabungan %s" % [_rp(s.cash), _rp(s.bank)])
	_row("👍", "Reputasi %d" % s.reputation, "Makin tinggi, makin banyak pelanggan warungmu.")
	_row("🏠", KLHousingSystem.home_name(s, s.home_id), "Kenyamanan %d • %d perabot" % [game.housing.comfort(), s.world_flags["furniture"].size()])
	_row("🙂", "Suasana hati %d%%" % s.mood, "Hasil kerja ×%.2f. Naik dengan makan, tidur, dan hiburan." % game.career.mood_factor(), [], s.mood / 100.0)
	_row("❤", "Bantuan untuk warga %d" % s.stat("side"), "%d orang sudah jadi teman" % KLQuestSystem.SIDE.keys().filter(func(who): return game.quests.friendship(who) >= 15).size())
	_row("📈", "Total pendapatan %s" % _rp(s.stat("earned")), "%d panen • %d ikan • %d pelanggan" % [s.stat("harvest"), s.stat("fish"), s.stat("customer")])

func _settings() -> void:
	_title.text = "Pengaturan"
	_row("🔊", "Efek suara", "", [["Aktif" if KLSettings.sound else "Mati", func(): KLSettings.sound = not KLSettings.sound; game.apply_settings()]])
	_row("🎵", "Musik", "", [["Aktif" if KLSettings.music else "Mati", func(): KLSettings.music = not KLSettings.music; game.apply_settings()]])
	_row("📱", "Kualitas grafis", "Pilih Hemat bila permainan tersendat.", [[KLSettings.QUALITY[KLSettings.quality], func(): KLSettings.auto_quality = false; KLSettings.quality = (KLSettings.quality + 1) % 3; game.apply_settings()]])

	_row("t_shield", "Kebijakan privasi", "Data apa yang disimpan dan cara menghapusnya.", [["Buka", func(): OS.shell_open(KLSettings.PRIVACY_URL)]])
	if not game.state.uid.is_empty():
		_row("t_cloud", "Hapus data cloud", "Hanya save Kampung Life. Akun login dan save di perangkat tetap ada." if not _confirm_delete else "Yakin? Save di cloud tidak bisa dikembalikan.",
			[["Hapus" if not _confirm_delete else "Ya, hapus", _delete_cloud]])
	_row("travel", "Sumber peta", KLKota.SUMBER + ". Jalan, nama jalan, dan sungai mengikuti peta nyata yang diperkecil; sisi desa dan isi bangunannya rekaan.", [["Lisensi", func(): OS.shell_open(KLSettings.MAP_URL)]])
	_row("🏠", "Kampung Life %s" % ProjectSettings.get_setting("application/config/version"), "Dibuat dengan Godot Engine. Huruf: Plus Jakarta Sans dan Noto Color Emoji (SIL OFL). Tubuh karakter: MakeHuman (CC0).")

func _delete_cloud() -> void:
	_confirm_delete = not _confirm_delete
	if not _confirm_delete:
		game.firebase.delete_cloud_save()

func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_pressed() and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		back()
