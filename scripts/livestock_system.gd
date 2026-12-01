extends Node
class_name KLLivestockSystem

signal livestock_changed
var state: KLGameState

const ANIMALS := {
	"chicken": {"name":"Ayam","price":75000,"feed":"Pakan Ayam","feed_price":5000,"product":"Telur","production_minutes":180,"yield":2},
	"cow": {"name":"Sapi","price":2500000,"feed":"Pakan Sapi","feed_price":18000,"product":"Susu","production_minutes":360,"yield":3}
}
const SELL_PRICES := {"Telur":3500,"Susu":12000}

func setup(s: KLGameState) -> void:
	state = s
	if not state.world_flags.has("livestock"):
		state.world_flags["livestock"] = []

func game_minutes() -> int:
	return state.day * 1440 + state.hour * 60 + state.minute

func animals() -> Array:
	return state.world_flags.get("livestock", [])

func buy_animal(kind: String, quantity: int = 1) -> String:
	if not ANIMALS.has(kind):
		return "Jenis hewan tidak tersedia."
	if quantity < 1 or quantity > 10:
		return "Jumlah hewan harus 1 sampai 10."
	var data: Dictionary = ANIMALS[kind]
	var total := int(data.price) * quantity
	if state.cash < total:
		return "Uang tidak cukup untuk membeli hewan."
	var owned := animals()
	if owned.size() + quantity > 20:
		return "Kapasitas kandang maksimal 20 hewan."
	state.cash -= total
	for i in range(quantity):
		owned.append({"id":"%s_%d_%d" % [kind, Time.get_ticks_msec(), i],"kind":kind,"fed":false,"last_production":game_minutes(),"health":100})
	state.world_flags["livestock"] = owned
	_save()
	return "Berhasil membeli %d %s." % [quantity, data.name]

func buy_feed(kind: String, quantity: int = 1) -> String:
	if not ANIMALS.has(kind):
		return "Jenis pakan tidak ditemukan."
	if quantity < 1 or quantity > 50:
		return "Jumlah pakan tidak valid."
	var data: Dictionary = ANIMALS[kind]
	var total := int(data.feed_price) * quantity
	if state.cash < total:
		return "Uang tidak cukup membeli pakan."
	state.cash -= total
	state.inventory[data.feed] = int(state.inventory.get(data.feed, 0)) + quantity
	_save()
	return "Membeli %d %s." % [quantity, data.feed]

func feed_animal(index: int) -> String:
	var owned := animals()
	if index < 0 or index >= owned.size():
		return "Hewan tidak ditemukan."
	var animal: Dictionary = owned[index]
	var kind := str(animal.get("kind", ""))
	if not ANIMALS.has(kind):
		return "Data hewan tidak valid."
	if bool(animal.get("fed", false)):
		return "Hewan ini sudah diberi pakan."
	var data: Dictionary = ANIMALS[kind]
	var feed_name: String = data.feed
	if int(state.inventory.get(feed_name, 0)) < 1:
		return "Pakan habis. Beli pakan dahulu."
	state.inventory[feed_name] = int(state.inventory.get(feed_name, 0)) - 1
	animal["fed"] = true
	animal["last_production"] = game_minutes()
	owned[index] = animal
	state.world_flags["livestock"] = owned
	_save()
	return "%s berhasil diberi pakan." % data.name

func collect_products() -> String:
	var owned := animals()
	var produced: Dictionary = {}
	var now := game_minutes()
	for i in range(owned.size()):
		var animal: Dictionary = owned[i]
		var kind := str(animal.get("kind", ""))
		if not ANIMALS.has(kind) or not bool(animal.get("fed", false)):
			continue
		var data: Dictionary = ANIMALS[kind]
		var last := int(animal.get("last_production", now))
		if now - last < int(data.production_minutes):
			continue
		var product: String = data.product
		produced[product] = int(produced.get(product, 0)) + int(data.yield)
		animal["last_production"] = now
		animal["fed"] = false
		owned[i] = animal
	state.world_flags["livestock"] = owned
	if produced.is_empty():
		return "Belum ada hasil. Pastikan hewan diberi pakan dan waktu produksi cukup."
	for product in produced:
		state.inventory[product] = int(state.inventory.get(product, 0)) + int(produced[product])
	_save()
	var messages: Array[String] = []
	for product in produced:
		messages.append("%d %s" % [produced[product], product])
	return "Hasil peternakan: " + ", ".join(messages)

func sell_product(product: String, quantity: int) -> String:
	if not SELL_PRICES.has(product):
		return "Produk tidak dapat dijual di pasar ini."
	if quantity < 1:
		return "Jumlah penjualan tidak valid."
	var stock := int(state.inventory.get(product, 0))
	if stock < quantity:
		return "Stok produk tidak mencukupi."
	var revenue := int(SELL_PRICES[product]) * quantity
	state.inventory[product] = stock - quantity
	state.cash += revenue
	state.reputation += 1
	_save()
	return "Terjual %d %s. Mendapat Rp%d." % [quantity, product, revenue]

func _save() -> void:
	state.save_local()
	state.changed.emit()
	livestock_changed.emit()
