extends Node
class_name KLHousingSystem

const HOMES := {
	"family_house": {"name": "Rumah Keluarga", "icon": "🏚", "price": 0, "upgrade_cost": 750000, "max_level": 3, "comfort": 1},
	"small_house": {"name": "Rumah Sederhana", "icon": "🏠", "price": 6000000, "rent": 100000, "upgrade_cost": 1500000, "max_level": 3, "comfort": 2},
	"modern_house": {"name": "Rumah Modern", "icon": "🏡", "price": 25000000, "rent": 400000, "upgrade_cost": 5000000, "max_level": 4, "comfort": 4},
	"luxury_house": {"name": "Rumah Mewah", "icon": "🏰", "price": 90000000, "rent": 1400000, "upgrade_cost": 15000000, "max_level": 5, "comfort": 6}
}

const FURNITURE := {
	"bed": {"name": "Kasur Empuk", "icon": "🛏", "price": 350000, "comfort": 1},
	"fan": {"name": "Kipas Angin", "icon": "💨", "price": 250000, "comfort": 1},
	"tv": {"name": "Televisi", "icon": "📺", "price": 1200000, "comfort": 1},
	"sofa": {"name": "Sofa", "icon": "🛋", "price": 1800000, "comfort": 1},
	"fridge": {"name": "Kulkas", "icon": "🧊", "price": 2500000, "comfort": 2}
}
const BILL_DAYS := 7
const KOS := 40000 # kamar kos mingguan di perantauan

var state: KLGameState

func setup(s: KLGameState) -> void:
	state = s
	if not state.world_flags.get("house_levels") is Dictionary:
		state.world_flags["house_levels"] = {}
	if not state.world_flags.get("furniture") is Array:
		state.world_flags["furniture"] = []
	if not HOMES.has(state.home_id):
		state.home_id = "family_house"

func home_level(id: String) -> int:
	return int(state.world_flags["house_levels"].get(id, 1))

func buy_home(id: String) -> String:
	if not HOMES.has(id):
		return "!Rumah tidak ditemukan."
	if id == state.home_id and not renting():
		return "!Kamu sudah tinggal di sini."
	var home: Dictionary = HOMES[id]
	if int(home.price) > 0 and not id in state.owned_properties:
		if state.cash < price(id):
			return "!Uang kurang. Butuh %s." % KLGameState.money(price(id))
		state.cash -= price(id)
		state.owned_properties.append(id)
		state.reputation += 5
		state.record("home")
	state.home_id = id
	state.world_flags["rented"] = ""
	return "Sekarang kamu tinggal di %s." % home_name(state, id)

# Di perantauan belum ada rumah keluarga: pemain mulai dari kamar kos.
func kos() -> bool:
	return state.home_id == "family_house" and away(state)

static func away(s: KLGameState) -> bool:
	return KLRantauSystem.city(s) != str(s.world_flags.get("asal", KLKota.AWAL))

static func home_name(s: KLGameState, id: String) -> String:
	return "Kamar Kos" if id == "family_house" and away(s) else str(HOMES[id].name)

func price(id: String) -> int:
	return KLKota.cost(int(HOMES[id].price))

func rent_price(id: String) -> int:
	return KLKota.cost(int(HOMES[id].get("rent", 0)))

func renting() -> bool:
	return str(state.world_flags.get("rented", "")) == state.home_id

func rent_home(id: String) -> String:
	var rent := rent_price(id) if HOMES.has(id) else 0
	if rent <= 0 or id in state.owned_properties or id == state.home_id:
		return "!Rumah ini tidak bisa disewa."
	if state.cash < rent:
		return "!Uang kurang. Sewa seminggu %s." % KLGameState.money(rent)
	state.cash -= rent
	state.home_id = id
	state.world_flags["rented"] = id
	state.record("rent")
	return "Kamu menyewa %s. Sewa ditagih tiap Senin." % HOMES[id].name

func upgrade_cost() -> int:
	return int(HOMES[state.home_id].upgrade_cost) * home_level(state.home_id)

func upgrade_home() -> String:
	if renting():
		return "!Rumah sewa tidak bisa direnovasi."
	if kos():
		return "!Kamar kos tidak bisa direnovasi. Beli rumah dulu."
	var home: Dictionary = HOMES[state.home_id]
	if home_level(state.home_id) >= int(home.max_level):
		return "!Rumah sudah level maksimal."
	var cost := upgrade_cost()
	if state.cash < cost:
		return "!Uang kurang. Butuh %s." % KLGameState.money(cost)
	state.cash -= cost
	state.world_flags["house_levels"][state.home_id] = home_level(state.home_id) + 1
	state.record("home_upgrade")
	return "%s naik ke level %d!" % [home.name, home_level(state.home_id)]

# Rumah lebih nyaman memulihkan energi dan kesehatan lebih banyak.
func comfort() -> int:
	return int(HOMES[state.home_id].comfort) + home_level(state.home_id) - 1 + furniture_comfort()

func owns(id: String) -> bool:
	return id in state.world_flags["furniture"]

func furniture_comfort() -> int:
	var total := 0
	for id in FURNITURE:
		if owns(id):
			total += int(FURNITURE[id].comfort)
	return total

func buy_furniture(id: String) -> String:
	if not FURNITURE.has(id) or owns(id):
		return "!Perabot ini sudah ada di rumah."
	var data: Dictionary = FURNITURE[id]
	if state.cash < int(data.price):
		return "!Uang kurang. Butuh %s." % KLGameState.money(data.price)
	state.cash -= int(data.price)
	state.world_flags["furniture"].append(id)
	state.record("furniture")
	return "%s diantar ke rumahmu!" % data.name

# Listrik dan air, dibayar otomatis tiap Senin pagi.
func bill() -> int:
	return 10000 + int(HOMES[state.home_id].comfort) * 10000 + state.world_flags["furniture"].size() * 3000 + (KLKota.cost(KOS) if kos() else 0)

func on_new_day() -> void:
	if state.day <= 1 or (state.day - 1) % BILL_DAYS != 0:
		return
	if renting():
		var rent := rent_price(state.home_id)
		if state.cash >= rent:
			state.cash -= rent
			state.toast.emit("Sewa rumah minggu ini: %s." % KLGameState.money(rent))
		else:
			state.home_id = "family_house"
			state.world_flags["rented"] = ""
			state.toast.emit("!Sewa tidak terbayar. Kamu kembali ke %s." % home_name(state, "family_house"))
	var paid := mini(bill(), state.cash)
	state.cash -= paid
	state.toast.emit(("Kos, listrik & air minggu ini: %s." if kos() else "Tagihan listrik & air mingguan: %s.") % KLGameState.money(paid))

func sleep_energy() -> int:
	return mini(100, 75 + comfort() * 5)

func nap_energy() -> int:
	return 15 + comfort() * 3
