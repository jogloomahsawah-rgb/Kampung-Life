extends Node
class_name KLBusinessSystem

# Warung milik pemain: pelanggan datang tiap jam, stok habis, laba dihitung pukul 22.
const BUILD_COST := 1500000
const UPGRADE_COSTS := {2: 1500000, 3: 4000000, 4: 9000000, 5: 18000000}
const STAFF_COST := 150000
const STAFF_SALARY := 25000
const MAX_STAFF := 5
const DELIVERY_MINUTES := 120
const DAILY_SUPPLY := 100 # persediaan supplier per barang per hari
const PRICE_LABELS := ["Normal", "+5%", "+10%", "+15%"]
const PRODUCTS := {
	"Beras": {"retail": 18000, "wholesale": 12000},
	"Air Mineral": {"retail": 5000, "wholesale": 3000},
	"Sayur": {"retail": 9000, "wholesale": 5500},
	"Telur": {"retail": 5000, "wholesale": 3800},
	"Susu": {"retail": 16000, "wholesale": 12500},
	"Ikan": {"retail": 20000, "wholesale": 0}
}

var state: KLGameState
# Saat pemain ada di warung, pelanggan datang langsung di depan mata, bukan dihitung per jam.
var attended := false

func setup(s: KLGameState) -> void:
	state = s
	if not state.world_flags.get("business_history") is Array:
		state.world_flags["business_history"] = []
	if not state.world_flags.get("business_daily_report") is Dictionary:
		state.world_flags["business_daily_report"] = _empty_report()

func orders() -> Array:
	if not state.world_flags.get("orders") is Array:
		state.world_flags["orders"] = []
	return state.world_flags["orders"]

func incoming() -> int:
	var total := 0
	for order in orders():
		total += int(order.amount)
	return total

# Kas usaha terpisah dari uang pribadi.
func balance() -> int:
	return int(warung().get("balance", 0))

func _book(amount: int) -> void:
	warung()["balance"] = balance() + amount
	var column := "income" if amount > 0 else "expense"
	warung()[column] = int(warung().get(column, 0)) + absi(amount)

func withdraw() -> String:
	var amount := balance()
	if amount <= 0:
		return "!Kas warung kosong."
	warung()["balance"] = 0
	state.cash += amount
	return "Kas warung %s dipindah ke dompet." % KLGameState.money(amount)

# Bayar dari kas usaha dulu, kekurangannya dari dompet.
func _pay(cost: int) -> bool:
	var from_wallet := maxi(0, cost - maxi(0, balance()))
	if state.cash < from_wallet:
		return false
	state.cash -= from_wallet
	warung()["balance"] = balance() + from_wallet
	_book(-cost)
	return true

func can_afford(cost: int) -> bool:
	return maxi(0, balance()) + state.cash >= cost

func can_sell() -> bool:
	return owned() and state.hour >= 7 and state.hour <= 21 and bool(warung().get("open", true)) and stock_total() > 0

func _empty_report() -> Dictionary:
	return {"day": state.day, "customers": 0, "sold": 0, "revenue": 0, "cost": 0}

func owned() -> bool:
	return not state.businesses.is_empty()

func warung() -> Dictionary:
	return state.businesses[0] if owned() else {}

func level() -> int:
	return int(warung().get("level", 1))

func staff() -> int:
	return int(warung().get("staff", 0))

func price_level() -> int:
	return clampi(int(warung().get("price_level", 0)), 0, 3)

func capacity() -> int:
	return level() * 50

func stock_total() -> int:
	var total := 0
	for item in state.business_stock:
		total += int(state.business_stock[item])
	return total

func today() -> Dictionary:
	return state.world_flags["business_daily_report"]

func last_report() -> Dictionary:
	var history: Array = state.world_flags["business_history"]
	return history[0] if not history.is_empty() else {}

func build_warung() -> String:
	if owned():
		return "!Kamu sudah punya warung."
	if state.cash < BUILD_COST:
		return "!Modal kurang. Butuh %s." % KLGameState.money(BUILD_COST)
	state.cash -= BUILD_COST
	state.businesses.append({"type": "warung", "name": "Warung " + state.player_name, "level": 1, "staff": 0, "price_level": 0, "open": true})
	state.business_stock = {"Beras": 10, "Air Mineral": 12, "Sayur": 8}
	state.world_flags["business_daily_report"] = _empty_report()
	state.reputation += 3
	state.record("warung")
	return "Warungmu berdiri! Stok awal sudah terisi."

func upgrade() -> String:
	if not owned():
		return "!Bangun warung dulu."
	if level() >= 5:
		return "!Warung sudah level maksimal."
	var cost: int = UPGRADE_COSTS[level() + 1]
	if state.cash < cost:
		return "!Uang kurang. Butuh %s." % KLGameState.money(cost)
	state.cash -= cost
	warung()["level"] = level() + 1
	state.record("warung_upgrade")
	return "Warung naik ke level %d. Kapasitas %d." % [level(), capacity()]

func hire() -> String:
	if not owned():
		return "!Bangun warung dulu."
	if staff() >= MAX_STAFF:
		return "!Pegawai sudah maksimal."
	if state.cash < STAFF_COST:
		return "!Uang kurang. Butuh %s." % KLGameState.money(STAFF_COST)
	state.cash -= STAFF_COST
	warung()["staff"] = staff() + 1
	return "Pegawai baru mulai bekerja."

func fire_staff() -> String:
	if staff() < 1:
		return "!Tidak ada pegawai."
	warung()["staff"] = staff() - 1
	return "Satu pegawai berhenti."

func cycle_price() -> String:
	if not owned():
		return "!Bangun warung dulu."
	warung()["price_level"] = (price_level() + 1) % 4
	return "Harga jual: %s." % PRICE_LABELS[price_level()]

func toggle_open() -> String:
	if not owned():
		return "!Bangun warung dulu."
	warung()["open"] = not bool(warung().get("open", true))
	return "Warung dibuka." if warung()["open"] else "Warung ditutup sementara."

func restock(product: String, amount: int) -> String:
	if not owned():
		return "!Bangun warung dulu."
	var price := int(PRODUCTS.get(product, {}).get("wholesale", 0))
	if price <= 0 or amount < 1:
		return "!Produk tidak tersedia dari pemasok."
	if stock_total() + incoming() + amount > capacity():
		return "!Rak penuh (%d). Upgrade warung." % capacity()
	if supply_left(product) < amount:
		return "!Supplier kehabisan %s hari ini." % product
	if not _pay(price * amount):
		return "!Uang kurang. Butuh %s." % KLGameState.money(price * amount)
	orders().append({"product": product, "amount": amount, "at": state.total_minutes() + DELIVERY_MINUTES})
	state.world_flags["supplier"].bought[product] = DAILY_SUPPLY - supply_left(product) + amount
	state.record("restock", amount)
	return "%d %s dipesan ke supplier. Tiba 2 jam lagi." % [amount, product]

func supply_left(product: String) -> int:
	var supplier: Variant = state.world_flags.get("supplier")
	if not supplier is Dictionary or int(supplier.day) != state.day:
		state.world_flags["supplier"] = {"day": state.day, "bought": {}}
	return DAILY_SUPPLY - int(state.world_flags["supplier"].bought.get(product, 0))

func _deliver() -> void:
	var arrived := []
	for order in orders().duplicate():
		if int(order.at) <= state.total_minutes():
			_add_stock(order.product, int(order.amount))
			orders().erase(order)
			arrived.append("%d %s" % [int(order.amount), order.product])
	if not arrived.is_empty():
		state.toast.emit("Kiriman supplier tiba: %s." % ", ".join(arrived))

# Titipkan hasil sendiri (panen, ternak, ikan) supaya dijual dengan harga eceran.
func stock_from_bag(product: String) -> String:
	if not owned():
		return "!Bangun warung dulu."
	var amount := mini(state.item_count(product), capacity() - stock_total() - incoming())
	if not PRODUCTS.has(product) or amount < 1:
		return "!Tidak ada barang atau rak penuh."
	state.add_item(product, -amount)
	_add_stock(product, amount)
	state.record("restock", amount)
	return "%d %s dipajang di warung." % [amount, product]

func _add_stock(product: String, amount: int) -> void:
	state.business_stock[product] = int(state.business_stock.get(product, 0)) + amount

func customer_multiplier() -> float:
	return (1.0 + (level() - 1) * 0.25 + staff() * 0.15 + minf(state.reputation, 50) * 0.01) * (1.0 - price_level() * 0.04)

func on_hour(hour: int) -> void:
	if not owned():
		return
	_deliver()
	if not attended and hour >= 7 and hour <= 21 and bool(warung().get("open", true)):
		_serve(hour)
	if hour == 22:
		_close_day()

func _serve(hour: int) -> void:
	var customers := randi_range(1, 2)
	if hour >= 11 and hour <= 13 or hour >= 17 and hour <= 19:
		customers += randi_range(1, 2)
	customers = int(round(customers * customer_multiplier()))
	for i in customers:
		if serve_one() == 0:
			return

# Satu pelanggan membeli 1-2 barang. Mengembalikan uang yang dibayar (0 = stok habis).
func serve_one() -> int:
	var available: Array[String] = []
	for product in PRODUCTS:
		if int(state.business_stock.get(product, 0)) > 0:
			available.append(product)
	if available.is_empty():
		return 0
	var report := today()
	var chosen: String = available.pick_random()
	var quantity := mini(int(state.business_stock[chosen]), randi_range(1, 2))
	var revenue := int(round(int(PRODUCTS[chosen].retail) * quantity * (1.0 + price_level() * 0.05)))
	state.business_stock[chosen] = int(state.business_stock[chosen]) - quantity
	_book(revenue)
	state.record("earned", revenue)
	state.record("customer")
	report["customers"] = int(report.get("customers", 0)) + 1
	report["sold"] = int(report.get("sold", 0)) + quantity
	report["revenue"] = int(report.get("revenue", 0)) + revenue
	return revenue

func _close_day() -> void:
	var report := today()
	var cost := 5000 + int(report.get("customers", 0)) * 500 + staff() * STAFF_SALARY
	if not _pay(cost):
		cost = maxi(0, balance()) + state.cash
		_pay(cost)
	report["cost"] = cost
	report["day"] = state.day
	if int(report.get("customers", 0)) >= 10:
		state.reputation += 1
	var history: Array = state.world_flags["business_history"]
	history.push_front(report)
	history.resize(mini(history.size(), 14))
	state.world_flags["business_daily_report"] = _empty_report()
	state.toast.emit("Warung tutup: %d pelanggan, omzet %s, biaya %s." % [int(report.customers), KLGameState.money(report.revenue), KLGameState.money(cost)])
