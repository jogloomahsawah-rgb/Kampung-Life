extends Node
class_name KLShopSystem

# Belanja, menjual hasil, memakai barang, dan menggiling padi.
# Semua sistem mengembalikan pesan; awalan "!" menandakan gagal.
const PASAR := ["Benih Padi", "Pupuk", "Umpan", "Pakan Ayam", "Pakan Sapi", "Sayur", "Beras"]
const MATERIAL := ["Kayu", "Batu", "Semen"]
const WARUNG := ["Nasi Goreng", "Roti", "Air Mineral"]
const MILL_FEE := 500

var state: KLGameState

func setup(s: KLGameState) -> void:
	state = s

func buy(item: String, amount: int = 1) -> String:
	var price := int(KLItems.DATA.get(item, {}).get("buy", 0))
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
	var price := int(KLItems.DATA.get(item, {}).get("sell", 0))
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
