extends Node
class_name KLEconomyManager

const PRODUCTS := {
	"Beras": {"buy": 14000, "sell": 18000, "supplier": "Penggilingan Pak Budi"},
	"Sayur": {"buy": 6000, "sell": 9000, "supplier": "Petani Bu Sari"},
	"Air Mineral": {"buy": 3000, "sell": 5000, "supplier": "Distributor Tirta"},
	"Pupuk": {"buy": 18000, "sell": 23000, "supplier": "Kios Tani"}
}

func supplier_list() -> Array:
	return [
		{"name":"Penggilingan Pak Budi","goods":["Beras"],"area":"Pasar Desa"},
		{"name":"Petani Bu Sari","goods":["Sayur"],"area":"Sawah Timur"},
		{"name":"Distributor Tirta","goods":["Air Mineral"],"area":"Kota Kecil"},
		{"name":"Kios Tani","goods":["Pupuk"],"area":"Pasar Desa"}
	]

func buy_stock(state: KLGameState, product: String, quantity: int) -> String:
	if not PRODUCTS.has(product) or quantity <= 0: return "Barang atau jumlah tidak valid."
	var total: int = int(PRODUCTS[product].buy) * quantity
	if state.cash < total: return "Uang tunai tidak cukup."
	state.cash -= total
	state.inventory[product] = int(state.inventory.get(product, 0)) + quantity
	state.changed.emit()
	return "Membeli %d %s dari supplier seharga Rp%s." % [quantity, product, _money(total)]

func sell_stock(state: KLGameState, product: String, quantity: int) -> String:
	if not PRODUCTS.has(product) or quantity <= 0: return "Barang atau jumlah tidak valid."
	if int(state.inventory.get(product, 0)) < quantity: return "Stok tidak mencukupi."
	var revenue: int = int(PRODUCTS[product].sell) * quantity
	state.inventory[product] = int(state.inventory.get(product, 0)) - quantity
	state.cash += revenue
	state.reputation += 1
	state.changed.emit()
	return "Terjual %d %s. Pendapatan Rp%s." % [quantity, product, _money(revenue)]

func _money(n: int) -> String:
	return "%s" % n
