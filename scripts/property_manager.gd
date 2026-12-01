extends Node
class_name KLPropertyManager

const PROPERTIES := [
	{"id":"family_house","name":"Rumah keluarga","price":0,"kind":"home"},
	{"id":"village_house","name":"Rumah desa sederhana","price":45000000,"kind":"home"},
	{"id":"shop_lot","name":"Kios pasar","price":18000000,"kind":"business"},
	{"id":"rice_field","name":"Petak sawah","price":25000000,"kind":"land"},
	{"id":"town_house","name":"Rumah kota kecil","price":125000000,"kind":"home"}
]
const VEHICLES := [
	{"id":"bicycle","name":"Sepeda","price":750000},
	{"id":"scooter","name":"Motor bebek","price":12500000},
	{"id":"scooter_auto","name":"Skuter matik","price":18500000},
	{"id":"pickup","name":"Pickup bekas","price":68000000}
]

func buy_property(state: KLGameState, property_id: String) -> String:
	for item in PROPERTIES:
		if item.id == property_id:
			if state.owned_properties.has(property_id): return "Properti sudah dimiliki."
			if state.cash < int(item.price): return "Uang belum cukup."
			state.cash -= int(item.price)
			state.owned_properties.append(property_id)
			state.changed.emit()
			return "%s berhasil dibeli." % item.name
	return "Properti tidak ditemukan."

func buy_vehicle(state: KLGameState, vehicle_id: String) -> String:
	for item in VEHICLES:
		if item.id == vehicle_id:
			if state.vehicles.has(vehicle_id): return "Kendaraan sudah dimiliki."
			if state.cash < int(item.price): return "Uang belum cukup."
			state.cash -= int(item.price)
			state.vehicles.append(vehicle_id)
			state.changed.emit()
			return "%s masuk garasi." % item.name
	return "Kendaraan tidak ditemukan."
