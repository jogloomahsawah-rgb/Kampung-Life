extends Node
class_name KLConstructionSystem

signal construction_changed

var state: KLGameState
var world: KLVillageWorld

const MATERIALS := {
	"kayu":{"name":"Kayu","price":12000},
	"batu":{"name":"Batu","price":8000},
	"semen":{"name":"Semen","price":15000},
	"cat":{"name":"Cat","price":22000}
}

const RECIPES := {
	"pondok":{
		"name":"Pondok Kayu",
		"price":150000,
		"materials":{"Kayu":8,"Batu":3},
		"kind":"house",
		"color":"#b88958"
	},
	"toko":{
		"name":"Toko Kecil",
		"price":450000,
		"materials":{"Kayu":12,"Batu":10,"Semen":5},
		"kind":"shop",
		"color":"#d5a05e"
	},
	"kebun":{
		"name":"Kebun Sayur",
		"price":85000,
		"materials":{"Kayu":3,"Semen":2},
		"kind":"garden",
		"color":"#76a85e"
	},
	"kandang":{
		"name":"Kandang Ternak",
		"price":250000,
		"materials":{"Kayu":10,"Batu":5},
		"kind":"farm",
		"color":"#b99a69"
	},
	"gazebo":{
		"name":"Gazebo",
		"price":175000,
		"materials":{"Kayu":7,"Batu":4},
		"kind":"decoration",
		"color":"#c69c63"
	},
	"pagar":{
		"name":"Pagar Kayu",
		"price":45000,
		"materials":{"Kayu":4},
		"kind":"decoration",
		"color":"#936b45"
	}
}

func setup(s: KLGameState, w: KLVillageWorld) -> void:
	state = s
	world = w
	if not state.world_flags.has("constructions"):
		state.world_flags["constructions"] = []

func buy_material(material_id: String, quantity: int = 1) -> String:
	if not MATERIALS.has(material_id) or quantity < 1 or quantity > 50:
		return "Material atau jumlah tidak valid."

	var item: Dictionary = MATERIALS[material_id]
	var total := int(item.price) * quantity

	if state.cash < total:
		return "Uang tidak cukup untuk membeli material."

	state.cash -= total
	state.inventory[item.name] = int(state.inventory.get(item.name, 0)) + quantity
	state.save_local()
	state.changed.emit()

	return "Membeli %d %s." % [quantity, item.name]

func can_build(recipe_id: String) -> bool:
	if not RECIPES.has(recipe_id):
		return false

	var recipe: Dictionary = RECIPES[recipe_id]
	if state.cash < int(recipe.price):
		return false

	for material in recipe.materials:
		if int(state.inventory.get(material, 0)) < int(recipe.materials[material]):
			return false

	return true

func build(recipe_id: String, grid_position: Vector2) -> String:
	if not RECIPES.has(recipe_id):
		return "Bangunan tidak ditemukan."

	var constructions: Array = state.world_flags.get("constructions", [])
	if constructions.size() >= 30:
		return "Batas pembangunan tercapai."

	for existing in constructions:
		var old_position := Vector2(
			float(existing.get("x", 0)),
			float(existing.get("y", 0))
		)
		if old_position.distance_to(grid_position) < 2.0:
			return "Lokasi terlalu dekat dengan bangunan lain."

	var recipe: Dictionary = RECIPES[recipe_id]
	if not can_build(recipe_id):
		return "Uang atau material belum mencukupi."

	state.cash -= int(recipe.price)

	for material in recipe.materials:
		state.inventory[material] = int(state.inventory.get(material, 0)) - int(recipe.materials[material])

	constructions.append({
		"id":"build_%d" % Time.get_unix_time_from_system(),
		"recipe":recipe_id,
		"name":recipe.name,
		"kind":recipe.kind,
		"x":grid_position.x,
		"y":grid_position.y,
		"color":recipe.color
	})

	state.world_flags["constructions"] = constructions
	state.save_local()
	state.changed.emit()

	if is_instance_valid(world):
		world.queue_redraw()

	construction_changed.emit()
	return "%s berhasil dibangun!" % recipe.name

func remove_building(index: int) -> String:
	var constructions: Array = state.world_flags.get("constructions", [])
	if index < 0 or index >= constructions.size():
		return "Bangunan tidak ditemukan."

	var removed: Dictionary = constructions[index]
	constructions.remove_at(index)
	state.world_flags["constructions"] = constructions
	state.save_local()
	state.changed.emit()

	if is_instance_valid(world):
		world.queue_redraw()

	return "%s berhasil dibongkar." % removed.get("name", "Bangunan")
