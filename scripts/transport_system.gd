extends Node
class_name KLTransportSystem

const VEHICLES := {
	"bicycle": {"name": "Sepeda", "icon": "🚲", "price": 350000, "speed": 1.75, "burn": 0.0, "wear": 0.006, "tank": 0, "service": 15000},
	"motorcycle": {"name": "Motor Bekas", "icon": "🛵", "price": 4500000, "speed": 2.7, "burn": 0.03, "wear": 0.01, "tank": 40000, "service": 90000},
	"car": {"name": "Mobil Keluarga", "icon": "🚗", "price": 35000000, "speed": 3.2, "burn": 0.045, "wear": 0.01, "tank": 220000, "service": 450000}
}
const FARE := 5000

var state: KLGameState

func setup(s: KLGameState) -> void:
	state = s

func active() -> String:
	var id := str(state.world_flags.get("active_vehicle", ""))
	return id if id in state.vehicles and VEHICLES.has(id) else ""

func speed_multiplier() -> float:
	var id := active()
	if id.is_empty():
		return 1.0
	if level("fuel", id) <= 0.0:
		return 0.6 # didorong
	return float(VEHICLES[id].speed) * (0.7 if level("condition", id) < 20.0 else 1.0)

# key: "fuel" atau "condition", 0..100
func level(key: String, id: String) -> float:
	return float(state.world_flags.get(key, {}).get(id, 100.0))

func _set_level(key: String, id: String, value: float) -> void:
	if not state.world_flags.get(key) is Dictionary:
		state.world_flags[key] = {}
	state.world_flags[key][id] = clampf(value, 0.0, 100.0)

func travel(meters: float) -> void:
	var id := active()
	if id.is_empty() or meters <= 0.0:
		return
	var had := level("fuel", id)
	if float(VEHICLES[id].burn) > 0.0:
		_set_level("fuel", id, had - meters * float(VEHICLES[id].burn))
		if had > 0.0 and level("fuel", id) <= 0.0:
			state.toast.emit("!Bensin habis. Dorong ke Bengkel atau jalan kaki.")
	_set_level("condition", id, level("condition", id) - meters * float(VEHICLES[id].wear))

func care_cost(key: String, id: String) -> int:
	var full := int(VEHICLES[id].tank if key == "fuel" else VEHICLES[id].service)
	return int(ceil(full * (100.0 - level(key, id)) / 100.0 / 500.0)) * 500

func care(key: String, id: String) -> String:
	var cost := care_cost(key, id)
	if cost <= 0:
		return "!Belum perlu."
	if state.cash < cost:
		return "!Uang kurang. Butuh %s." % KLGameState.money(cost)
	state.cash -= cost
	_set_level(key, id, 100.0)
	return "%s %s." % [VEHICLES[id].name, "terisi penuh" if key == "fuel" else "selesai diservis"]

func buy(id: String) -> String:
	if not VEHICLES.has(id):
		return "!Kendaraan tidak tersedia."
	if id in state.vehicles:
		return "!Kamu sudah punya kendaraan ini."
	if state.cash < int(VEHICLES[id].price):
		return "!Uang kurang. Butuh %s." % KLGameState.money(VEHICLES[id].price)
	state.cash -= int(VEHICLES[id].price)
	state.vehicles.append(id)
	state.world_flags["active_vehicle"] = id
	state.record("vehicle")
	return "%s jadi milikmu! Jalanmu lebih cepat." % VEHICLES[id].name

func ride(id: String) -> String:
	if not id.is_empty() and not id in state.vehicles:
		return "!Kamu belum punya kendaraan ini."
	state.world_flags["active_vehicle"] = id
	return "Jalan kaki." if id.is_empty() else "Naik %s." % VEHICLES[id].name

func pay_fare() -> String:
	if state.cash < FARE:
		return "!Uang kurang untuk ongkos ojek."
	state.cash -= FARE
	state.record("ojek")
	return ""
