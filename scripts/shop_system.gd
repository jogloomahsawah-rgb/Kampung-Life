extends Node
class_name KLShopSystem

signal transaction_completed(message: String)

const GOODS := {
	"nasi_goreng": {"name":"Nasi Goreng","price":15000,"type":"food","restore":35},
	"air_mineral": {"name":"Air Mineral","price":5000,"type":"drink","restore":40},
	"roti": {"name":"Roti","price":8000,"type":"food","restore":20},
	"benih_padi": {"name":"Benih Padi","price":12000,"type":"material","restore":0},
	"pupuk": {"name":"Pupuk","price":18000,"type":"material","restore":0},
	"kayu": {"name":"Kayu","price":10000,"type":"material","restore":0}
}

var state: KLGameState

func setup(player_state: KLGameState) -> void:
	state = player_state

func buy(id: String, amount: int = 1) -> String:
	if not GOODS.has(id) or amount < 1 or amount > 99:
		return "Barang atau jumlah tidak valid."
	var item: Dictionary = GOODS[id]
	var total: int = int(item.price) * amount
	if state.cash < total:
		return "Uang tidak cukup. Dibutuhkan Rp%d." % total
	state.cash -= total
	state.inventory[id] = int(state.inventory.get(id, 0)) + amount
	state.changed.emit()
	state.save_local()
	var message := "Berhasil membeli %s x%d." % [item.name, amount]
	transaction_completed.emit(message)
	return message

func use(id: String) -> String:
	if not GOODS.has(id):
		return "Barang tidak ditemukan."
	if int(state.inventory.get(id, 0)) < 1:
		return "Barang tidak tersedia."
	var item: Dictionary = GOODS[id]
	match item.type:
		"food":
			state.hunger = mini(100, state.hunger + int(item.restore))
		"drink":
			state.thirst = mini(100, state.thirst + int(item.restore))
		_:
			return "Barang ini belum bisa digunakan."
	state.inventory[id] = int(state.inventory[id]) - 1
	state.changed.emit()
	state.save_local()
	return "%s berhasil digunakan." % item.name

func sell(id: String, amount: int = 1) -> String:
	if not GOODS.has(id) or amount < 1:
		return "Transaksi tidak valid."
	if int(state.inventory.get(id, 0)) < amount:
		return "Barang tidak cukup."
	var price: int = int(GOODS[id].price) * amount * 65 / 100
	state.inventory[id] = int(state.inventory[id]) - amount
	state.cash += price
	state.changed.emit()
	state.save_local()
	return "Barang terjual. Kamu menerima Rp%d." % price
