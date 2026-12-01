extends Node
class_name KLNPCManager

var residents: Array[Dictionary] = [
	{"id":"budi","name":"Pak Budi","role":"Penggilingan padi","routine":["Rumah","Penggilingan","Pasar"],"dialogue":"Kalau butuh beras grosir, mampir ke penggilingan saya."},
	{"id":"sari","name":"Bu Sari","role":"Petani sayur","routine":["Rumah","Sawah Timur","Pasar"],"dialogue":"Sayuran segar baru panen pagi ini."},
	{"id":"darto","name":"Pak Darto","role":"Montir","routine":["Rumah","Bengkel","Bengkel"],"dialogue":"Motor mogok? Bengkel buka sampai sore."},
	{"id":"rini","name":"Mbak Rini","role":"Pemilik warung makan","routine":["Rumah","Warung Makan","Warung Makan"],"dialogue":"Warung ramai saat jam makan siang."},
	{"id":"andi","name":"Andi","role":"Kurir","routine":["Agen Ekspedisi","Jalan Desa","Pasar"],"dialogue":"Paket desa hari ini lumayan banyak."}
]

func get_residents() -> Array:
	return residents.duplicate(true)

func location_at_time(npc: Dictionary, hour: int) -> String:
	var routine: Array = npc.get("routine", [])
	if routine.is_empty(): return "Jalan Desa"
	var slot := 0 if hour < 7 else (1 if hour < 12 else (2 if hour < 18 else 0))
	return str(routine[mini(slot, routine.size() - 1)])
