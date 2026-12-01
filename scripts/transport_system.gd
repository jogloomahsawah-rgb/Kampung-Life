extends Node
class_name KLTransportSystem

var state: KLGameState
var player: CharacterBody2D
var destinations: Dictionary

const VEHICLES := {
	"bicycle": {"name":"Sepeda", "price":350000, "speed":1.0},
	"motorcycle": {"name":"Motor Bekas", "price":8500000, "speed":2.0},
	"car": {"name":"Mobil Keluarga", "price":65000000, "speed":3.0}
}

const FARES := {
	"Rumah": 0,
	"Pasar Desa": 2000,
	"Sawah Timur": 3000,
	"Warung Makan": 2000,
	"Bengkel Pak Darto": 4000,
	"Agen Ekspedisi": 4000,
	"Penggilingan": 3000,
	"Balai Desa": 2000
}

func setup(s: KLGameState, p: CharacterBody2D, map_points: Dictionary) -> void:
	state = s
	player = p
	destinations = map_points

func buy_vehicle(vehicle_id: String) -> String:
	if not VEHICLES.has(vehicle_id):
		return "Kendaraan tidak tersedia."
	if vehicle_id in state.vehicles:
		return "Kamu sudah memiliki kendaraan ini."

	var vehicle: Dictionary = VEHICLES[vehicle_id]
	if state.cash < vehicle.price:
		return "Uang belum cukup. Harga kendaraan Rp%d." % vehicle.price

	state.cash -= vehicle.price
	state.vehicles.append(vehicle_id)
	state.save_local()
	state.changed.emit()
	return "%s berhasil dibeli!" % vehicle.name

func travel_to(destination: String) -> String:
	if not destinations.has(destination):
		return "Tujuan tidak ditemukan."
	if not FARES.has(destination):
		return "Rute belum tersedia."

	var fare: int = FARES[destination]
	var travel_minutes := 5

	if "bicycle" in state.vehicles:
		travel_minutes = 3
	if "motorcycle" in state.vehicles:
		travel_minutes = 2
	if "car" in state.vehicles:
		travel_minutes = 1

	if state.cash < fare:
		return "Uang tidak cukup untuk ongkos perjalanan."

	state.cash -= fare
	player.position = Vector2(
		(destinations[destination].x - destinations[destination].y) * 36.0,
		(destinations[destination].x + destinations[destination].y) * 18.0
	)

	state.minute += travel_minutes
	if state.minute >= 60:
		state.hour += int(state.minute / 60)
		state.minute %= 60
	if state.hour >= 24:
		state.day += int(state.hour / 24)
		state.hour %= 24

	state.energy = maxi(0, state.energy - 1)
	state.save_local()
	state.changed.emit()

	return "Tiba di %s. Ongkos Rp%d, waktu perjalanan %d menit." % [destination, fare, travel_minutes]
