extends Node
class_name KLHousingSystem

var state: KLGameState

const HOMES := {
	"family_house": {
		"name":"Rumah Keluarga",
		"price":0,
		"upgrade_cost":2500000,
		"max_level":3,
		"comfort":1
	},
	"small_house": {
		"name":"Rumah Sederhana",
		"price":15000000,
		"upgrade_cost":5000000,
		"max_level":3,
		"comfort":2
	},
	"modern_house": {
		"name":"Rumah Modern",
		"price":65000000,
		"upgrade_cost":15000000,
		"max_level":4,
		"comfort":4
	},
	"luxury_house": {
		"name":"Rumah Mewah",
		"price":250000000,
		"upgrade_cost":40000000,
		"max_level":5,
		"comfort":7
	}
}

const LAND := {
	"small_land":{"name":"Tanah Kecil","price":10000000},
	"medium_land":{"name":"Tanah Sedang","price":30000000},
	"large_land":{"name":"Tanah Luas","price":75000000}
}

func setup(s: KLGameState) -> void:
	state = s
	if not state.world_flags.has("house_levels"):
		state.world_flags["house_levels"] = {"family_house":1}
	if not state.world_flags.has("owned_land"):
		state.world_flags["owned_land"] = []

func get_home_level(home_id: String) -> int:
	var levels: Dictionary = state.world_flags.get("house_levels", {})
	return int(levels.get(home_id, 1))

func buy_home(home_id: String) -> String:
	if not HOMES.has(home_id):
		return "Rumah tidak ditemukan."
	if home_id == state.home_id:
		return "Kamu sudah tinggal di rumah ini."
	if home_id in state.owned_properties:
		state.home_id = home_id
		state.save_local()
		state.changed.emit()
		return "Kamu pindah ke %s." % HOMES[home_id].name

	var home: Dictionary = HOMES[home_id]
	if state.cash < home.price:
		return "Uang belum cukup. Harga rumah Rp%d." % home.price

	state.cash -= home.price
	state.owned_properties.append(home_id)
	state.home_id = home_id

	var levels: Dictionary = state.world_flags.get("house_levels", {})
	levels[home_id] = 1
	state.world_flags["house_levels"] = levels

	state.save_local()
	state.changed.emit()
	return "Berhasil membeli %s!" % home.name

func upgrade_home() -> String:
	var home_id := state.home_id
	if not HOMES.has(home_id):
		return "Data rumah tidak ditemukan."

	var home: Dictionary = HOMES[home_id]
	var level := get_home_level(home_id)

	if level >= home.max_level:
		return "Rumah sudah mencapai level maksimal."

	var cost := int(home.upgrade_cost) * level
	if state.cash < cost:
		return "Uang belum cukup. Upgrade membutuhkan Rp%d." % cost

	state.cash -= cost
	var levels: Dictionary = state.world_flags.get("house_levels", {})
	levels[home_id] = level + 1
	state.world_flags["house_levels"] = levels

	state.save_local()
	state.changed.emit()
	return "Rumah berhasil ditingkatkan ke level %d!" % (level + 1)

func buy_land(land_id: String) -> String:
	if not LAND.has(land_id):
		return "Jenis tanah tidak ditemukan."

	var owned: Array = state.world_flags.get("owned_land", [])
	if land_id in owned:
		return "Kamu sudah memiliki tanah ini."

	var land: Dictionary = LAND[land_id]
	if state.cash < land.price:
		return "Uang belum cukup. Harga tanah Rp%d." % land.price

	state.cash -= land.price
	owned.append(land_id)
	state.world_flags["owned_land"] = owned

	state.save_local()
	state.changed.emit()
	return "Berhasil membeli %s!" % land.name

func rest_at_home() -> String:
	var home_id := state.home_id
	var level := get_home_level(home_id)
	var comfort := 1

	if HOMES.has(home_id):
		comfort = int(HOMES[home_id].comfort)

	var recovery := mini(100, 35 + level * 10 + comfort * 3)
	state.energy = mini(100, state.energy + recovery)
	state.health = mini(100, state.health + 10 + level * 3)
	state.hunger = mini(100, state.hunger + 8)
	state.thirst = mini(100, state.thirst + 8)

	state.save_local()
	state.changed.emit()
	return "Beristirahat di rumah. Energi pulih %d poin." % recovery
