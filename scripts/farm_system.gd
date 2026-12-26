extends Node
class_name KLFarmSystem

const PLOTS := ["sawah_01", "sawah_02", "sawah_03", "sawah_04", "sawah_05"]
const GROWTH_MINUTES := 360
const BASE_YIELD := 8
const CARE_BONUS := 4
const ACTION_ENERGY := 2

var state: KLGameState

func setup(s: KLGameState) -> void:
	state = s
	if not state.world_flags.get("farm_plots") is Dictionary:
		state.world_flags["farm_plots"] = {}

func plots() -> Dictionary:
	return state.world_flags["farm_plots"]

func crop(id: String) -> Dictionary:
	return plots().get(id, {})

func growth(id: String) -> float:
	var c := crop(id)
	if c.is_empty():
		return 0.0
	return clampf(float(state.total_minutes() - int(c.get("planted_at", 0))) / GROWTH_MINUTES, 0.0, 1.0)

func status(id: String) -> String:
	var c := crop(id)
	if c.is_empty():
		return "Kosong"
	if growth(id) >= 1.0:
		return "Siap panen"
	return "Tumbuh %d%%%s%s" % [int(growth(id) * 100), " • disiram" if c.get("watered", false) else "", " • dipupuk" if c.get("fertilized", false) else ""]

# Langkah paling masuk akal berikutnya untuk petak ini (dipakai tombol aksi).
func next_action(id: String) -> String:
	var c := crop(id)
	if c.is_empty():
		return "plant"
	if growth(id) >= 1.0:
		return "harvest"
	if not c.get("watered", false):
		return "water"
	if not c.get("fertilized", false) and state.item_count("Pupuk") > 0:
		return "fertilize"
	return ""

func act(id: String, action: String) -> String:
	match action:
		"plant": return plant(id)
		"water": return water(id)
		"fertilize": return fertilize(id)
		"harvest": return harvest(id)
	return "!Tunggu padi tumbuh."

func _tired() -> bool:
	return state.energy < ACTION_ENERGY

func plant(id: String) -> String:
	if not PLOTS.has(id):
		return "!Petak sawah tidak ditemukan."
	if not crop(id).is_empty():
		return "!Petak ini masih ditanami."
	if state.item_count("Benih Padi") < 1:
		return "!Tidak punya Benih Padi. Beli di Pasar Desa."
	if _tired():
		return "!Terlalu lelah untuk bertani."
	state.add_item("Benih Padi", -1)
	state.use_energy(ACTION_ENERGY)
	plots()[id] = {"planted_at": state.total_minutes(), "watered": is_raining(), "fertilized": false}
	state.record("plant")
	return "Benih ditanam. Panen dalam 6 jam."

func water(id: String) -> String:
	var c := crop(id)
	if c.is_empty():
		return "!Belum ada tanaman."
	if c.get("watered", false):
		return "!Tanaman sudah disiram."
	if _tired():
		return "!Terlalu lelah untuk bertani."
	state.use_energy(ACTION_ENERGY)
	c["watered"] = true
	state.record("water")
	return "Tanaman disiram. Hasil panen bertambah."

func fertilize(id: String) -> String:
	var c := crop(id)
	if c.is_empty():
		return "!Belum ada tanaman."
	if c.get("fertilized", false):
		return "!Tanaman sudah dipupuk."
	if state.item_count("Pupuk") < 1:
		return "!Tidak punya Pupuk."
	state.add_item("Pupuk", -1)
	c["fertilized"] = true
	return "Tanaman dipupuk. Hasil panen bertambah."

func harvest(id: String) -> String:
	var c := crop(id)
	if c.is_empty():
		return "!Tidak ada tanaman."
	if growth(id) < 1.0:
		return "!Belum siap panen."
	if _tired():
		return "!Terlalu lelah untuk bertani."
	var amount := BASE_YIELD
	if c.get("watered", false):
		amount += CARE_BONUS
	if c.get("fertilized", false):
		amount += CARE_BONUS
	plots().erase(id)
	state.use_energy(ACTION_ENERGY)
	state.add_item("Padi", amount)
	state.record("harvest")
	state.add_xp(12)
	return "Panen! Dapat %d Padi." % amount

func is_raining() -> bool:
	return bool(state.world_flags.get("raining", false))

func on_rain() -> void:
	for id in plots():
		plots()[id]["watered"] = true
