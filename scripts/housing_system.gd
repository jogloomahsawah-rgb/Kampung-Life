extends Node
class_name KLHousingSystem

const HOMES := {
	"family_house": {"name": "Rumah Keluarga", "icon": "🏚", "price": 0, "upgrade_cost": 750000, "max_level": 3, "comfort": 1},
	"small_house": {"name": "Rumah Sederhana", "icon": "🏠", "price": 6000000, "upgrade_cost": 1500000, "max_level": 3, "comfort": 2},
	"modern_house": {"name": "Rumah Modern", "icon": "🏡", "price": 25000000, "upgrade_cost": 5000000, "max_level": 4, "comfort": 4},
	"luxury_house": {"name": "Rumah Mewah", "icon": "🏰", "price": 90000000, "upgrade_cost": 15000000, "max_level": 5, "comfort": 6}
}

var state: KLGameState

func setup(s: KLGameState) -> void:
	state = s
	if not state.world_flags.get("house_levels") is Dictionary:
		state.world_flags["house_levels"] = {}
	if not HOMES.has(state.home_id):
		state.home_id = "family_house"

func home_level(id: String) -> int:
	return int(state.world_flags["house_levels"].get(id, 1))

func buy_home(id: String) -> String:
	if not HOMES.has(id):
		return "!Rumah tidak ditemukan."
	if id == state.home_id:
		return "!Kamu sudah tinggal di sini."
	var home: Dictionary = HOMES[id]
	if int(home.price) > 0 and not id in state.owned_properties:
		if state.cash < int(home.price):
			return "!Uang kurang. Butuh %s." % KLGameState.money(home.price)
		state.cash -= int(home.price)
		state.owned_properties.append(id)
		state.reputation += 5
		state.record("home")
	state.home_id = id
	return "Sekarang kamu tinggal di %s." % home.name

func upgrade_cost() -> int:
	return int(HOMES[state.home_id].upgrade_cost) * home_level(state.home_id)

func upgrade_home() -> String:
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
	return int(HOMES[state.home_id].comfort) + home_level(state.home_id) - 1

func sleep_energy() -> int:
	return mini(100, 75 + comfort() * 5)

func nap_energy() -> int:
	return 15 + comfort() * 3
