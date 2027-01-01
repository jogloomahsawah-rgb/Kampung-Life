extends Node
class_name KLConstructionSystem

const RECIPES := {
	"pagar": {"name": "Pagar Kayu", "icon": "🚧", "price": 45000, "materials": {"Kayu": 4}, "size": 1.2, "benefit": "+1 reputasi"},
	"gazebo": {"name": "Gazebo", "icon": "🏕", "price": 175000, "materials": {"Kayu": 7, "Batu": 4}, "size": 1.9, "benefit": "+3 reputasi"},
	"kebun": {"name": "Kebun Sayur", "icon": "🥬", "price": 85000, "materials": {"Kayu": 3, "Semen": 2}, "size": 1.8, "benefit": "3 Sayur tiap hari"},
	"kandang": {"name": "Kandang Ternak", "icon": "🐄", "price": 250000, "materials": {"Kayu": 10, "Batu": 5}, "size": 2.0, "benefit": "+8 kapasitas ternak"},
	"pondok": {"name": "Pondok Sewa", "icon": "🏚", "price": 350000, "materials": {"Kayu": 12, "Batu": 5}, "size": 2.0, "benefit": "Sewa Rp30.000/hari"},
	"toko": {"name": "Kios Sewa", "icon": "🏪", "price": 650000, "materials": {"Kayu": 12, "Batu": 10, "Semen": 5}, "size": 2.2, "benefit": "Sewa Rp60.000/hari"}
}
const RENT := {"pondok": 30000, "toko": 60000}
const REPUTATION := {"pagar": 1, "gazebo": 3}
const BASE_LIMIT := 3
const LAND := {
	"small_land": {"name": "Tanah Kecil", "price": 1500000, "slots": 4},
	"medium_land": {"name": "Tanah Sedang", "price": 5000000, "slots": 8},
	"large_land": {"name": "Tanah Luas", "price": 15000000, "slots": 15}
}

var state: KLGameState

func setup(s: KLGameState) -> void:
	state = s
	if not state.world_flags.get("constructions") is Array:
		state.world_flags["constructions"] = []
	if not state.world_flags.get("owned_land") is Array:
		state.world_flags["owned_land"] = []
	# Koordinat bangunan sebelum skema 3 memakai peta lama.
	var kept := []
	for building in built():
		if building is Dictionary and RECIPES.has(building.get("recipe", "")) and building.has("wx"):
			kept.append(building)
	state.world_flags["constructions"] = kept
	_relocate(kept)

# Peta bisa berganti di versi baru: bangunan yang tempatnya sudah terpakai dipindah ke rumput kosong terdekat
# di sekitar desa. Yang masih pas tidak disentuh, dan tidak ada yang hilang.
func _relocate(buildings: Array) -> void:
	var placed := []
	var moving := []
	for building in buildings:
		var half := float(RECIPES[building.recipe].size)
		var at := Vector2(building.wx, building.wz)
		if KLMap.is_buildable(at, half) and placed.all(func(o): return maxf(absf(o[0].x - at.x), absf(o[0].y - at.y)) > (half + o[1]) * 0.95):
			placed.append([at, half])
		else:
			moving.append(building)
	for building in moving:
		var half := float(RECIPES[building.recipe].size)
		var found := false
		for i in 4000:
			var at := KLMap.entrance("Rumah") + Vector2.from_angle(i * 2.39996) * sqrt(i) * 1.6
			if KLMap.is_buildable(at, half) and placed.all(func(o): return o[0].distance_to(at) > (half + o[1]) * 1.45 + 0.3):
				placed.append([at, half])
				building.wx = at.x
				building.wz = at.y
				found = true
				break
		if not found:
			push_warning("Tidak ada lahan untuk %s" % building.recipe)

func built() -> Array:
	return state.world_flags["constructions"]

static func count_built(s: KLGameState, recipe: String) -> int:
	var total := 0
	for building in s.world_flags.get("constructions", []):
		if building.get("recipe", "") == recipe:
			total += 1
	return total

func limit() -> int:
	var total := BASE_LIMIT
	for id in state.world_flags["owned_land"]:
		total += int(LAND.get(id, {}).get("slots", 0))
	return total

func buy_land(id: String) -> String:
	if not LAND.has(id):
		return "!Tanah tidak ditemukan."
	if id in state.world_flags["owned_land"]:
		return "!Tanah ini sudah milikmu."
	if state.cash < int(LAND[id].price):
		return "!Uang kurang. Butuh %s." % KLGameState.money(LAND[id].price)
	state.cash -= int(LAND[id].price)
	state.world_flags["owned_land"].append(id)
	return "%s jadi milikmu. Batas bangunan %d." % [LAND[id].name, limit()]

func missing(recipe_id: String) -> String:
	var recipe: Dictionary = RECIPES[recipe_id]
	var parts: Array[String] = []
	for material in recipe.materials:
		var lack: int = int(recipe.materials[material]) - state.item_count(material)
		if lack > 0:
			parts.append("%d %s" % [lack, material])
	if state.cash < int(recipe.price):
		parts.append("uang")
	return ", ".join(parts)

func build(recipe_id: String, at: Vector2, yaw := 0.0) -> String:
	if not RECIPES.has(recipe_id):
		return "!Bangunan tidak ditemukan."
	if built().size() >= limit():
		return "!Batas bangunan tercapai. Beli tanah di Balai Desa."
	var lack := missing(recipe_id)
	if not lack.is_empty():
		return "!Masih kurang: %s." % lack
	var recipe: Dictionary = RECIPES[recipe_id]
	if not KLMap.is_buildable(at, recipe.size):
		return "!Tidak bisa di sini. Cari rumput kosong, jauh dari jalan dan sungai."
	for other in built():
		var gap: float = recipe.size + float(RECIPES[other.recipe].size) + 0.3
		if absf(other.wx - at.x) < gap and absf(other.wz - at.y) < gap:
			return "!Terlalu dekat dengan bangunanmu yang lain."
	state.cash -= int(recipe.price)
	for material in recipe.materials:
		state.add_item(material, -int(recipe.materials[material]))
	built().append({"recipe": recipe_id, "wx": at.x, "wz": at.y, "yaw": roundf(yaw)})
	state.reputation += int(REPUTATION.get(recipe_id, 0))
	state.record("construct")
	state.add_xp(20)
	return "%s selesai dibangun!" % recipe.name

func remove_at(index: int) -> String:
	if index < 0 or index >= built().size():
		return "!Bangunan tidak ditemukan."
	var removed: Dictionary = built()[index]
	built().remove_at(index)
	state.reputation = maxi(0, state.reputation - int(REPUTATION.get(removed.recipe, 0)))
	return "%s dibongkar." % RECIPES[removed.recipe].name

func on_new_day() -> void:
	var income := 0
	var vegetables := 0
	for building in built():
		income += int(RENT.get(building.recipe, 0))
		if building.recipe == "kebun":
			vegetables += 3
	if income > 0:
		state.cash += income
		state.record("earned", income)
	if vegetables > 0:
		state.add_item("Sayur", vegetables)
	if income > 0 or vegetables > 0:
		state.toast.emit("Hasil bangunanmu: %s, %d Sayur." % [KLGameState.money(income), vegetables])
