extends Node
class_name KLVentureSystem

# Wirausaha di luar warung. Tiap usaha memberi laba harian yang naik bersama level,
# tetapi turun kalau tidak diurus. Pengelola mengurusnya otomatis dengan upah.
const MAX_LEVEL := 5
const DECAY := 25
const CARE_ENERGY := 6
const VENTURES := {
	"meatball": {"name": "Gerobak Bakso", "icon": "🍜", "price": 900000, "income": 80000, "supply": 12000, "reputation": 0},
	"catfish": {"name": "Kolam Lele", "icon": "🐟", "price": 2200000, "income": 180000, "supply": 25000, "reputation": 5},
	"laundry": {"name": "Laundry Kiloan", "icon": "🧺", "price": 4500000, "income": 340000, "supply": 45000, "reputation": 10},
	"catering": {"name": "Katering", "icon": "🍛", "price": 9000000, "income": 640000, "supply": 90000, "reputation": 20},
	"boarding": {"name": "Kos-kosan", "icon": "🏚", "price": 20000000, "income": 1300000, "supply": 120000, "reputation": 30},
	"minimarket": {"name": "Minimarket", "icon": "🏪", "price": 45000000, "income": 2800000, "supply": 350000, "reputation": 45}
}

var state: KLGameState

func setup(s: KLGameState) -> void:
	state = s
	if not state.world_flags.get("ventures") is Dictionary:
		state.world_flags["ventures"] = {}

func owned() -> Dictionary:
	return state.world_flags["ventures"]

func owns(id: String) -> bool:
	return owned().has(id)

func level(id: String) -> int:
	return int(owned().get(id, {}).get("level", 1))

func care(id: String) -> int:
	return int(owned().get(id, {}).get("care", 0))

func managed(id: String) -> bool:
	return bool(owned().get(id, {}).get("manager", false))

func supply_cost(id: String) -> int:
	return int(VENTURES[id].supply) * level(id)

func wage(id: String) -> int:
	return int(VENTURES[id].income) * level(id) / 5

func upgrade_cost(id: String) -> int:
	return int(VENTURES[id].price) * level(id)

# Perkiraan laba sehari dengan kondisi sekarang.
func daily_income(id: String) -> int:
	return int(VENTURES[id].income) * level(id) * care(id) / 100

func open_venture(id: String) -> String:
	if not VENTURES.has(id) or owns(id):
		return "!Usaha ini sudah kamu miliki."
	var data: Dictionary = VENTURES[id]
	if state.reputation < int(data.reputation):
		return "!Butuh reputasi %d agar warga percaya." % data.reputation
	if state.cash < int(data.price):
		return "!Modal kurang. Butuh %s." % KLGameState.money(data.price)
	state.cash -= int(data.price)
	owned()[id] = {"level": 1, "care": 100, "manager": false}
	state.reputation += 2
	state.record("venture")
	return "%s resmi dibuka! Laba masuk tiap pagi." % data.name

func tend(id: String) -> String:
	if not owns(id) or care(id) >= 100:
		return "!Usaha ini masih terurus."
	if state.energy < CARE_ENERGY:
		return "!Terlalu lelah. Istirahat dulu."
	if state.cash < supply_cost(id):
		return "!Uang kurang untuk bahan: %s." % KLGameState.money(supply_cost(id))
	state.cash -= supply_cost(id)
	state.use_energy(CARE_ENERGY)
	owned()[id]["care"] = 100
	state.record("tend")
	state.add_xp(8)
	return "%s terisi bahan dan bersih lagi." % VENTURES[id].name

func upgrade(id: String) -> String:
	if not owns(id) or level(id) >= MAX_LEVEL:
		return "!Usaha sudah level maksimal."
	var cost := upgrade_cost(id)
	if state.cash < cost:
		return "!Modal kurang. Butuh %s." % KLGameState.money(cost)
	state.cash -= cost
	owned()[id]["level"] = level(id) + 1
	state.record("venture_upgrade")
	return "%s naik ke level %d!" % [VENTURES[id].name, level(id)]

func toggle_manager(id: String) -> String:
	if not owns(id):
		return "!Usaha ini belum kamu miliki."
	owned()[id]["manager"] = not managed(id)
	return "Pengelola %s mulai bekerja." % VENTURES[id].name if managed(id) else "Pengelola %s berhenti." % VENTURES[id].name

func on_new_day() -> void:
	var total := 0
	for id in owned():
		if not VENTURES.has(id):
			continue
		var profit := int(round(daily_income(id) * randf_range(0.85, 1.15) / 1000.0)) * 1000
		if managed(id):
			profit -= wage(id) + supply_cost(id) * DECAY / 100
			owned()[id]["care"] = 100
		else:
			owned()[id]["care"] = maxi(0, care(id) - DECAY)
		total += profit
	if owned().is_empty():
		return
	state.cash = maxi(0, state.cash + total)
	if total > 0:
		state.record("earned", total)
		state.record("venture_income", total)
	state.toast.emit("Laba usahamu pagi ini: %s." % KLGameState.money(total))
