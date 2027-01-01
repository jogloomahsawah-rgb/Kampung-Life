extends Node
class_name KLShopSystem

# Belanja, menjual hasil, memakai barang, dan menggiling padi.
# Semua sistem mengembalikan pesan; awalan "!" menandakan gagal.
const PASAR := ["Benih Padi", "Pupuk", "Umpan", "Pakan Ayam", "Pakan Sapi", "Sayur", "Beras"]
const MATERIAL := ["Kayu", "Batu", "Semen"]
const WARUNG := ["Nasi Goreng", "Roti", "Air Mineral"]

# Warung Makan juga menjual makanan khas kotanya.
static func warung_menu() -> Array:
	return [KLKota.data().sajian] + WARUNG

const MILL_FEE := 500
const RECIPES := {
	"Nasi Goreng": {"needs": {"Beras": 1, "Telur": 1}, "makes": 2},
	"Sayur Sop": {"needs": {"Sayur": 2}, "makes": 2},
	"Ikan Bakar": {"needs": {"Ikan": 1, "Beras": 1}, "makes": 2}
}
const STORAGE := 80

var state: KLGameState

func setup(s: KLGameState) -> void:
	state = s

func buy(item: String, amount: int = 1) -> String:
	var price := KLItems.buy_price(item)
	if price <= 0 or amount < 1:
		return "!Barang tidak dijual."
	var total := price * amount
	if state.cash < total:
		return "!Uang kurang. Butuh %s." % KLGameState.money(total)
	state.cash -= total
	state.add_item(item, amount)
	state.record("buy", amount)
	return "Membeli %d %s." % [amount, item]

func sell(item: String, amount: int) -> String:
	var price := KLItems.sell_price(item)
	if price <= 0 or amount < 1:
		return "!Barang ini tidak laku di pasar."
	if state.item_count(item) < amount:
		return "!Stok %s tidak cukup." % item
	var revenue := price * amount
	state.add_item(item, -amount)
	state.cash += revenue
	state.record("sell", amount)
	state.record("earned", revenue)
	return "Menjual %d %s, dapat %s." % [amount, item, KLGameState.money(revenue)]

func use(item: String) -> String:
	var data: Dictionary = KLItems.DATA.get(item, {})
	var type := str(data.get("type", ""))
	if state.item_count(item) < 1:
		return "!%s habis." % item
	if type == "food":
		if state.hunger >= 100:
			return "!Kamu masih kenyang."
		state.hunger = mini(100, state.hunger + int(data.restore))
		state.record("eat")
		state.cheer(4)
		state.add_item(item, -1)
		return "Makan %s. Kenyang!" % item
	if type == "drink":
		if state.thirst >= 100:
			return "!Kamu tidak haus."
		state.thirst = mini(100, state.thirst + int(data.restore))
		state.record("drink")
		state.add_item(item, -1)
		return "Minum %s. Segar!" % item
	return "!Barang ini tidak bisa dipakai langsung."

func can_cook(dish: String) -> bool:
	for item in RECIPES[dish].needs:
		if state.item_count(item) < int(RECIPES[dish].needs[item]):
			return false
	return true

func cook(dish: String) -> String:
	if not RECIPES.has(dish) or not can_cook(dish):
		return "!Bahan masakan kurang."
	for item in RECIPES[dish].needs:
		state.add_item(item, -int(RECIPES[dish].needs[item]))
	state.add_item(dish, int(RECIPES[dish].makes))
	state.record("cook")
	state.cheer(3)
	state.add_xp(6)
	return "%d %s matang!" % [RECIPES[dish].makes, dish]

# --- Lemari di rumah ---------------------------------------------------------------

func storage() -> Dictionary:
	if not state.world_flags.get("storage") is Dictionary:
		state.world_flags["storage"] = {}
	return state.world_flags["storage"]

func stored_total() -> int:
	var total := 0
	for item in storage():
		total += int(storage()[item])
	return total

func put_away(item: String) -> String:
	var amount := mini(state.item_count(item), STORAGE - stored_total())
	if amount < 1:
		return "!Lemari penuh." if state.item_count(item) > 0 else "!Barang tidak ada di tas."
	state.add_item(item, -amount)
	storage()[item] = int(storage().get(item, 0)) + amount
	return "%d %s disimpan." % [amount, item]

func take_out(item: String) -> String:
	var amount := int(storage().get(item, 0))
	if amount < 1:
		return "!Barang tidak ada di lemari."
	storage().erase(item)
	state.add_item(item, amount)
	return "%d %s masuk tas." % [amount, item]

func mill(batches: int) -> String:
	if batches < 1 or state.item_count("Padi") < batches * 2:
		return "!Butuh minimal 2 Padi untuk 1 Beras."
	var fee := MILL_FEE * batches
	if state.cash < fee:
		return "!Uang kurang untuk ongkos giling."
	state.cash -= fee
	state.add_item("Padi", -batches * 2)
	state.add_item("Beras", batches)
	state.record("mill", batches)
	return "Menggiling %d Padi menjadi %d Beras." % [batches * 2, batches]
