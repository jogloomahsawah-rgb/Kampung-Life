extends Node
class_name KLTransportSystem

const VEHICLES := {
	"bicycle": {"name": "Sepeda", "icon": "🚲", "price": 350000, "speed": 1.45},
	"motorcycle": {"name": "Motor Bekas", "icon": "🛵", "price": 4500000, "speed": 1.9},
	"car": {"name": "Mobil Keluarga", "icon": "🚗", "price": 35000000, "speed": 2.3}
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
	return float(VEHICLES[id].speed) if not id.is_empty() else 1.0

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
