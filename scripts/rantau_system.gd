extends Node
class_name KLRantauSystem

# Merantau: pindah kota di Pulau Jawa. Uang, tabungan, tas, kendaraan, pekerjaan, teman, dan misi ikut pemain.
# Rumah, tanah, bangunan, ternak, sawah, dan warung milik pemain tinggal di kotanya, dititipkan, dan kembali utuh saat pulang.

const FLAGS := ["house_levels", "furniture", "rented", "owned_land", "constructions", "livestock", "farm_plots", "storage", "orders",
	"side", "friends", "supplier", "business_daily_report", "business_history"]
const MIN_ENERGY := 15

var state: KLGameState

func setup(s: KLGameState) -> void:
	state = s
	if not state.world_flags.get("titipan") is Dictionary:
		state.world_flags["titipan"] = {}
	if not state.world_flags.has("asal"):
		state.world_flags["asal"] = KLKota.AWAL
	state.world_flags["kota"] = city(state)

# Simpanan lama belum punya catatan kota: pemiliknya tetap di Sukaraja.
static func city(s: KLGameState) -> String:
	var id := str(s.world_flags.get("kota", KLKota.AWAL))
	return id if KLKota.DATA.has(id) else KLKota.AWAL

func has_assets(id: String) -> bool:
	return state.world_flags["titipan"].has(id)

# Kosong berarti boleh berangkat.
func problem(id: String, ride: String) -> String:
	var here := city(state)
	if not KLKota.DATA.has(id) or not KLKota.RIDES.has(ride):
		return "!Kota tidak ditemukan."
	if id == here:
		return "!Kamu sudah di %s." % KLKota.title(id)
	if ride == "mobil" and not "car" in state.vehicles:
		return "!Kamu belum punya mobil."
	if state.energy < MIN_ENERGY:
		return "!Terlalu lelah untuk perjalanan jauh. Tidur dulu."
	var fare := KLKota.fare(ride, KLKota.distance(here, id))
	if state.cash < fare:
		return "!Uang kurang. Ongkosnya %s." % KLGameState.money(fare)
	return ""

func depart(id: String, ride: String) -> String:
	var trouble := problem(id, ride)
	if not trouble.is_empty():
		return trouble
	var km := KLKota.distance(city(state), id)
	state.cash -= KLKota.fare(ride, km)
	state.use_energy(int(KLKota.RIDES[ride].lelah))
	_pass_time(KLKota.hours(ride, km))
	state.record("rantau")
	state.record("rantau_" + id)
	move(state, id)
	state.save_local()
	return "Sampai di %s setelah %d jam. Semangat merantau!" % [KLKota.title(id), KLKota.hours(ride, km)]

# Lama perjalanan. Urusan di kota lama berhenti selama ditinggal.
func _pass_time(hours: int) -> void:
	for i in hours:
		state.hour += 1
		state.hunger = maxi(10, state.hunger - 3)
		state.thirst = maxi(10, state.thirst - 3)
		if state.hour >= 24:
			state.hour = 0
			state.day += 1

# Menitipkan milik pemain di kota lama, lalu memasang yang ada di kota tujuan.
static func move(s: KLGameState, id: String) -> void:
	var flags := s.world_flags
	var stored: Dictionary = flags.get("titipan", {})
	if str(flags.get("rented", "")) == s.home_id: # kontrakan dilepas, bukan dititipkan
		s.home_id = "family_house"
		flags["rented"] = ""
	var box := {"home_id": s.home_id, "properties": s.owned_properties.duplicate(), "businesses": s.businesses.duplicate(true), "stock": s.business_stock.duplicate(), "flags": {}}
	for key in FLAGS:
		if flags.has(key):
			box.flags[key] = flags[key]
			flags.erase(key)
	stored[city(s)] = box
	var back: Dictionary = stored.get(id, {})
	stored.erase(id)
	s.home_id = str(back.get("home_id", "family_house"))
	s.owned_properties.clear()
	for value in back.get("properties", []):
		s.owned_properties.append(str(value))
	s.businesses.clear()
	for value in back.get("businesses", []):
		s.businesses.append(value)
	s.business_stock = back.get("stock", {}).duplicate()
	for key in s.business_stock: # JSON menyimpan angka sebagai pecahan
		s.business_stock[key] = int(s.business_stock[key])
	for key in back.get("flags", {}):
		flags[key] = back.flags[key]
	flags["titipan"] = stored
	flags["kota"] = id
	s.position = Vector2.INF

# Ringkasan milik pemain di kota lain, untuk layar peta Jawa.
func summary(id: String) -> String:
	var box: Dictionary = state.world_flags["titipan"].get(id, {})
	var parts: Array[String] = []
	if str(box.get("home_id", "family_house")) != "family_house":
		parts.append(str(KLHousingSystem.HOMES.get(box.home_id, {}).get("name", "Rumah")))
	if not box.get("businesses", []).is_empty():
		parts.append("warung")
	var flags: Dictionary = box.get("flags", {})
	if flags.get("constructions") is Array and not flags.constructions.is_empty():
		parts.append("%d bangunan" % flags.constructions.size())
	return ", ".join(parts)
