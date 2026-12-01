extends Node
class_name KLBusinessManager

const STARTER_COST := 5000000
const CUSTOMER_BASE := 3

func build_warung(state: KLGameState) -> String:
	for b in state.businesses:
		if b.get("type") == "warung": return "Kamu sudah memiliki warung."
	if state.cash < STARTER_COST: return "Modal membuka warung Rp5.000.000 belum cukup."
	state.cash -= STARTER_COST
	state.businesses.append({"id":"warung_%d" % Time.get_unix_time_from_system(),"type":"warung","name":"Warung Kampung","level":1,"open":true,"balance":0,"customers":0})
	state.business_stock["Beras"] = int(state.business_stock.get("Beras", 0)) + 10
	state.business_stock["Air Mineral"] = int(state.business_stock.get("Air Mineral", 0)) + 12
	state.business_stock["Sayur"] = int(state.business_stock.get("Sayur", 0)) + 8
	state.changed.emit()
	return "Warung Kampung berhasil dibangun! Isi stok awal sudah ditambahkan."

func run_business_day(state: KLGameState) -> String:
	if state.businesses.is_empty(): return "Bangun warung terlebih dahulu."
	var customers := CUSTOMER_BASE + randi_range(0, 5) + (2 if state.reputation > 10 else 0)
	var sold := 0
	var revenue := 0
	var stock_prices := {"Beras":18000,"Air Mineral":5000,"Sayur":9000}
	for product in stock_prices:
		var available := int(state.business_stock.get(product, 0))
		var quantity := mini(available, randi_range(1, 3))
		state.business_stock[product] = available - quantity
		sold += quantity
		revenue += quantity * int(stock_prices[product])
	var operating_cost := 12000 + customers * 1500
	var profit := maxi(0, revenue - operating_cost)
	state.cash += profit
	state.reputation += 1 if customers >= 5 else 0
	state.businesses[0]["customers"] = int(state.businesses[0].get("customers", 0)) + customers
	state.businesses[0]["balance"] = int(state.businesses[0].get("balance", 0)) + profit
	state.changed.emit()
	return "Warung melayani %d pelanggan, %d barang terjual. Omzet Rp%d, biaya Rp%d, laba Rp%d." % [customers, sold, revenue, operating_cost, profit]
