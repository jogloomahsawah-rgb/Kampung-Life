extends Node
class_name KLBusinessCustomerSystem

const PRODUCTS := {
	"Beras": 18000,
	"Air Mineral": 5000,
	"Sayur": 9000,
	"Telur": 3500,
	"Susu": 12000
}

var state: KLGameState

func setup(s: KLGameState) -> void:
	state = s
	if not state.world_flags.has("business_history"):
		state.world_flags["business_history"] = []
	if not state.world_flags.has("business_daily_report"):
		state.world_flags["business_daily_report"] = _empty_report()
	if not state.world_flags.has("business_last_hour"):
		state.world_flags["business_last_hour"] = _absolute_hour()

func _absolute_hour() -> int:
	return state.day * 24 + state.hour

func _empty_report() -> Dictionary:
	return {
		"day": state.day,
		"customers": 0,
		"items_sold": 0,
		"revenue": 0,
		"operating_cost": 0,
		"profit": 0
	}

func update_time() -> void:
	var current := _absolute_hour()
	var last := int(state.world_flags.get("business_last_hour", current))
	if current <= last:
		return

	for hour_stamp in range(last + 1, current + 1):
		var hour := posmod(hour_stamp, 24)
		var day_number := int(floor(float(hour_stamp) / 24.0))
		if hour >= 7 and hour <= 21:
			_process_customer_hour(hour)
		if hour == 22:
			_close_business_day(day_number)

	state.world_flags["business_last_hour"] = current
	state.save_local()

func _process_customer_hour(hour: int) -> void:
	if state.businesses.is_empty():
		return

	var business: Dictionary = state.businesses[0]
	if not bool(business.get("open", true)):
		return

	var customers := randi_range(0, 2)
	if hour >= 11 and hour <= 13:
		customers += randi_range(1, 3)
	elif hour >= 17 and hour <= 19:
		customers += randi_range(1, 2)

	var report: Dictionary = state.world_flags.get("business_daily_report", _empty_report())

	for i in range(customers):
		var available: Array[String] = []
		for product in PRODUCTS:
			if int(state.business_stock.get(product, 0)) > 0:
				available.append(product)

		if available.is_empty():
			break

		var chosen: String = available[randi_range(0, available.size() - 1)]
		var quantity := mini(int(state.business_stock.get(chosen, 0)), randi_range(1, 2))
		var revenue := int(PRODUCTS[chosen]) * quantity

		state.business_stock[chosen] = int(state.business_stock[chosen]) - quantity
		state.cash += revenue
		report["customers"] = int(report.get("customers", 0)) + 1
		report["items_sold"] = int(report.get("items_sold", 0)) + quantity
		report["revenue"] = int(report.get("revenue", 0)) + revenue

	state.world_flags["business_daily_report"] = report
	if not state.businesses.is_empty():
		state.businesses[0]["customers"] = int(state.businesses[0].get("customers", 0)) + customers

	if customers > 0:
		state.changed.emit()

func _close_business_day(day_number: int) -> void:
	if state.businesses.is_empty():
		return

	var report: Dictionary = state.world_flags.get("business_daily_report", _empty_report())
	var customers := int(report.get("customers", 0))
	var revenue := int(report.get("revenue", 0))
	var operating_cost := 10000 + customers * 1000
	var profit := revenue - operating_cost

	state.cash -= operating_cost
	state.reputation += 1 if customers >= 8 and profit > 0 else 0

	report["day"] = day_number
	report["operating_cost"] = operating_cost
	report["profit"] = profit
	state.world_flags["business_daily_report"] = report

	var history: Array = state.world_flags.get("business_history", [])
	history.push_front(report.duplicate(true))
	while history.size() > 14:
		history.pop_back()
	state.world_flags["business_history"] = history
	state.world_flags["business_daily_report"] = _empty_report()

	state.businesses[0]["balance"] = int(state.businesses[0].get("balance", 0)) + profit
	state.changed.emit()

func get_report_text() -> String:
	if state.businesses.is_empty():
		return "Kamu belum memiliki warung.\nBangun Warung Kampung terlebih dahulu."

	var report: Dictionary = state.world_flags.get("business_daily_report", _empty_report())
	var history: Array = state.world_flags.get("business_history", [])
	var stock_text := ""

	for product in PRODUCTS:
		stock_text += "%s: %d\n" % [product, int(state.business_stock.get(product, 0))]

	var text := "WARUNG KAMPUNG\n"
	text += "Pelanggan hari ini: %d\n" % int(report.get("customers", 0))
	text += "Barang terjual: %d\n" % int(report.get("items_sold", 0))
	text += "Omzet sementara: Rp%d\n" % int(report.get("revenue", 0))
	text += "Biaya operasional: Rp%d\n" % int(report.get("operating_cost", 0))
	text += "Laba sementara: Rp%d\n\n" % (int(report.get("revenue", 0)) - int(report.get("operating_cost", 0)))
	text += "STOK TERSEDIA\n" + stock_text

	if not history.is_empty():
		var previous: Dictionary = history[0]
		text += "\nLAPORAN HARI SEBELUMNYA\n"
		text += "Hari %d • %d pelanggan\n" % [int(previous.get("day", 0)), int(previous.get("customers", 0))]
		text += "Omzet Rp%d • Laba Rp%d" % [int(previous.get("revenue", 0)), int(previous.get("profit", 0))]

	return text
