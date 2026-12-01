extends Node
class_name KLFarmSystem

signal farm_changed

var state: KLGameState
var world: KLVillageWorld

const PLOTS := [
	{"id":"sawah_01","position":Vector2(-5,-7)},
	{"id":"sawah_02","position":Vector2(-6,-8)},
	{"id":"sawah_03","position":Vector2(-7,-9)},
	{"id":"sawah_04","position":Vector2(-8,-10)},
	{"id":"sawah_05","position":Vector2(-9,-11)}
]

const SEED_PRICE := 3500
const GROWTH_MINUTES := 360
const BASE_YIELD := 8
const SELL_PRICE := 6500

func setup(s: KLGameState, w: KLVillageWorld) -> void:
	state = s
	world = w
	if not state.world_flags.has("farm_plots"):
		state.world_flags["farm_plots"] = {}

func game_minutes() -> int:
	return state.day * 1440 + state.hour * 60 + state.minute

func plot_data(plot_id: String) -> Dictionary:
	var plots: Dictionary = state.world_flags.get("farm_plots", {})
	return plots.get(plot_id, {})

func buy_seeds(quantity: int = 1) -> String:
	if quantity < 1 or quantity > 50:
		return "Jumlah benih tidak valid."

	var total := quantity * SEED_PRICE
	if state.cash < total:
		return "Uang tidak cukup untuk membeli benih."

	state.cash -= total
	state.inventory["Benih Padi"] = int(state.inventory.get("Benih Padi", 0)) + quantity
	state.save_local()
	state.changed.emit()
	return "Membeli %d benih padi." % quantity

func plant(plot_id: String) -> String:
	if not _valid_plot(plot_id):
		return "Petak sawah tidak ditemukan."

	var plots: Dictionary = state.world_flags.get("farm_plots", {})
	var current: Dictionary = plots.get(plot_id, {})

	if not current.is_empty():
		return "Petak ini masih digunakan. Panen dahulu."

	if int(state.inventory.get("Benih Padi", 0)) < 1:
		return "Kamu belum memiliki benih padi."

	state.inventory["Benih Padi"] -= 1
	plots[plot_id] = {
		"planted_at":game_minutes(),
		"watered":false,
		"status":"growing"
	}

	state.world_flags["farm_plots"] = plots
	_save_update()
	return "Benih berhasil ditanam. Padi siap dipanen dalam 6 jam waktu game."

func water(plot_id: String) -> String:
	if not _valid_plot(plot_id):
		return "Petak tidak ditemukan."

	var plots: Dictionary = state.world_flags.get("farm_plots", {})
	if not plots.has(plot_id):
		return "Belum ada tanaman di petak ini."

	var crop: Dictionary = plots[plot_id]
	if bool(crop.get("watered", false)):
		return "Tanaman sudah disiram."

	if state.cash < 500:
		return "Uang tidak cukup untuk biaya penyiraman."

	state.cash -= 500
	crop["watered"] = true
	plots[plot_id] = crop
	state.world_flags["farm_plots"] = plots
	_save_update()
	return "Tanaman berhasil disiram."

func harvest(plot_id: String) -> String:
	if not _valid_plot(plot_id):
		return "Petak tidak ditemukan."

	var plots: Dictionary = state.world_flags.get("farm_plots", {})
	if not plots.has(plot_id):
		return "Tidak ada tanaman untuk dipanen."

	var crop: Dictionary = plots[plot_id]
	var elapsed := game_minutes() - int(crop.get("planted_at", 0))

	if elapsed < GROWTH_MINUTES:
		var remaining := GROWTH_MINUTES - elapsed
		return "Belum siap panen. Sisa %d jam %d menit." % [
			int(remaining / 60),
			remaining % 60
		]

	var amount := BASE_YIELD + (4 if crop.get("watered", false) else 0)
	state.inventory["Padi"] = int(state.inventory.get("Padi", 0)) + amount

	plots.erase(plot_id)
	state.world_flags["farm_plots"] = plots
	state.add_xp(15)
	_save_update()
	return "Panen berhasil! Mendapatkan %d Padi." % amount

func sell_rice(quantity: int) -> String:
	if quantity < 1:
		return "Jumlah penjualan tidak valid."

	var stock := int(state.inventory.get("Padi", 0))
	if stock < quantity:
		return "Stok padi tidak mencukupi."

	var revenue := quantity * SELL_PRICE
	state.inventory["Padi"] = stock - quantity
	state.cash += revenue
	state.reputation += 1
	_save_update()
	return "Menjual %d Padi. Mendapat Rp%d." % [quantity, revenue]

func crop_status(plot_id: String) -> String:
	var crop := plot_data(plot_id)
	if crop.is_empty():
		return "Kosong"

	var elapsed := game_minutes() - int(crop.get("planted_at", 0))
	if elapsed >= GROWTH_MINUTES:
		return "Siap panen"

	return "Tumbuh — %d%%" % mini(99, int(elapsed * 100 / GROWTH_MINUTES))

func _valid_plot(plot_id: String) -> bool:
	for plot in PLOTS:
		if plot.id == plot_id:
			return true
	return false

func _save_update() -> void:
	state.save_local()
	state.changed.emit()
	farm_changed.emit()
	if is_instance_valid(world):
		world.queue_redraw()
