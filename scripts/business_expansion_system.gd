extends Node
class_name KLBusinessExpansionSystem

const UPGRADE_COSTS := {
	2: 1500000,
	3: 4000000,
	4: 9000000,
	5: 18000000
}

const STAFF_COST := 350000
const STAFF_DAILY_SALARY := 25000

var state: KLGameState

func setup(s: KLGameState) -> void:
	state = s
	_migrate()

func _migrate() -> void:
	if state.businesses.is_empty():
		return
	var b: Dictionary = state.businesses[0]
	b["level"] = int(b.get("level", 1))
	b["staff"] = int(b.get("staff", 0))
	b["price_level"] = int(b.get("price_level", 0))
	b["stock_capacity"] = 50 + (int(b["level"]) - 1) * 50
	state.businesses[0] = b

func _business() -> Dictionary:
	if state.businesses.is_empty():
		return {}
	return state.businesses[0]

func upgrade() -> String:
	if state.businesses.is_empty():
		return "Bangun warung terlebih dahulu."
	var b := _business()
	var level := int(b.get("level", 1))
	if level >= 5:
		return "Warung sudah mencapai level maksimal."
	var next_level := level + 1
	var cost := int(UPGRADE_COSTS[next_level])
	if state.cash < cost:
		return "Dana upgrade belum cukup. Dibutuhkan Rp%d." % cost
	state.cash -= cost
	b["level"] = next_level
	b["stock_capacity"] = 50 + (next_level - 1) * 50
	state.businesses[0] = b
	_save()
	return "Warung berhasil ditingkatkan ke level %d. Kapasitas stok %d." % [next_level, int(b["stock_capacity"])]

func hire_staff(quantity: int = 1) -> String:
	if state.businesses.is_empty():
		return "Bangun warung terlebih dahulu."
	if quantity < 1 or quantity > 5:
		return "Jumlah pegawai harus 1 sampai 5."
	var b := _business()
	var current := int(b.get("staff", 0))
	if current + quantity > 10:
		return "Maksimal 10 pegawai."
	var cost := STAFF_COST * quantity
	if state.cash < cost:
		return "Dana perekrutan belum cukup. Dibutuhkan Rp%d." % cost
	state.cash -= cost
	b["staff"] = current + quantity
	state.businesses[0] = b
	_save()
	return "Berhasil merekrut %d pegawai." % quantity

func set_price_level(level: int) -> String:
	if state.businesses.is_empty():
		return "Bangun warung terlebih dahulu."
	if level < 0 or level > 3:
		return "Pilihan harga tidak valid."
	var b := _business()
	b["price_level"] = level
	state.businesses[0] = b
	_save()
	var labels := ["Normal", "Naik 5%", "Naik 10%", "Naik 15%"]
	return "Strategi harga diubah: %s." % labels[level]

func stock_capacity() -> int:
	var b := _business()
	if b.is_empty():
		return 0
	return int(b.get("stock_capacity", 50))

func stock_total() -> int:
	var total := 0
	for item in state.business_stock:
		total += int(state.business_stock[item])
	return total

func add_stock(product: String, quantity: int) -> String:
	if state.businesses.is_empty():
		return "Bangun warung terlebih dahulu."
	if quantity < 1 or quantity > 50:
		return "Jumlah stok tidak valid."
	var current := stock_total()
	if current + quantity > stock_capacity():
		return "Kapasitas stok penuh. Upgrade warung untuk menambah kapasitas."
	var wholesale := {
		"Beras": 12000,
		"Air Mineral": 3000,
		"Sayur": 5500,
		"Telur": 2200,
		"Susu": 8000
	}
	if not wholesale.has(product):
		return "Produk tidak tersedia dari pemasok."
	var cost := int(wholesale[product]) * quantity
	if state.cash < cost:
		return "Uang tidak cukup. Dibutuhkan Rp%d." % cost
	state.cash -= cost
	state.business_stock[product] = int(state.business_stock.get(product, 0)) + quantity
	_save()
	return "Stok %s bertambah %d." % [product, quantity]

func price_multiplier() -> float:
	var b := _business()
	if b.is_empty():
		return 1.0
	return 1.0 + float(int(b.get("price_level", 0))) * 0.05

func customer_multiplier() -> float:
	var b := _business()
	if b.is_empty():
		return 1.0
	return 1.0 + float(int(b.get("level", 1)) - 1) * 0.15 + float(int(b.get("staff", 0))) * 0.10

func daily_staff_cost() -> int:
	var b := _business()
	if b.is_empty():
		return 0
	return int(b.get("staff", 0)) * STAFF_DAILY_SALARY

func summary() -> String:
	if state.businesses.is_empty():
		return "Kamu belum memiliki warung."
	var b := _business()
	var level := int(b.get("level", 1))
	var staff := int(b.get("staff", 0))
	var price := int(b.get("price_level", 0))
	var price_labels := ["Normal", "+5%", "+10%", "+15%"]
	return "WARUNG KAMPUNG\nLevel: %d/5\nPegawai: %d/10\nStrategi harga: %s\nStok: %d/%d\nBiaya gaji harian: Rp%d" % [
		level, staff, price_labels[price], stock_total(), stock_capacity(), daily_staff_cost()
	]

func _save() -> void:
	state.save_local()
	state.changed.emit()
