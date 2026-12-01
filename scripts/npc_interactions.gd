extends Node
class_name KLNPCInteractions

var dialogue: KLDialogueSystem
var state: KLGameState

var residents := {
	"Warung Makan": {
		"name":"Bu Sari",
		"message":"Selamat datang! Mau makan atau mencari pekerjaan?"
	},
	"Pasar Desa": {
		"name":"Pak Joko",
		"message":"Barang kebutuhan sehari-hari tersedia di sini."
	},
	"Bengkel Pak Darto": {
		"name":"Pak Darto",
		"message":"Kendaraanmu perlu diperiksa? Bengkel siap membantu."
	},
	"Agen Ekspedisi": {
		"name":"Mbak Rina",
		"message":"Kami sedang mencari kurir untuk wilayah Sukamaju."
	},
	"Balai Desa": {
		"name":"Pak Lurah",
		"message":"Selamat datang di Desa Sukamaju. Rajin bekerja dan bantu warga."
	},
	"Penggilingan": {
		"name":"Pak Slamet",
		"message":"Hasil panen warga diolah di sini."
	}
}

func setup(player_state: KLGameState, dialogue_ui: KLDialogueSystem) -> void:
	state = player_state
	dialogue = dialogue_ui

func interact(location: String) -> void:
	if not residents.has(location):
		dialogue.show_dialogue("Warga Desa", "Suasana desa hari ini cukup ramai.")
		return

	var resident: Dictionary = residents[location]
	var options := ["TUTUP"]

	if location == "Pasar Desa":
		options = ["BELANJA", "TUTUP"]
	elif location == "Agen Ekspedisi":
		options = ["TANYA PEKERJAAN", "TUTUP"]

	dialogue.show_dialogue(resident.name, resident.message, options)
