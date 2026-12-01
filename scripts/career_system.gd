extends Node
class_name KLCareerSystem

signal career_updated

var state: KLGameState
var jobs := [
	{"id":"farmer","title":"Petani Sawah","location":"Sawah Timur","salary":65000,"energy":18,"description":"Mengelola sawah dan membantu panen"},
	{"id":"courier","title":"Kurir Paket","location":"Agen Ekspedisi","salary":85000,"energy":22,"description":"Mengantar paket ke pelanggan"},
	{"id":"shopkeeper","title":"Penjaga Toko","location":"Pasar Desa","salary":60000,"energy":14,"description":"Melayani pembeli di pasar"},
	{"id":"mechanic","title":"Montir Bengkel","location":"Bengkel Pak Darto","salary":95000,"energy":25,"description":"Memperbaiki kendaraan warga"},
	{"id":"restaurant","title":"Karyawan Warung","location":"Warung Makan","salary":70000,"energy":18,"description":"Membantu operasional warung"}
]

func setup(player_state: KLGameState) -> void:
	state = player_state

func get_jobs_at(location: String) -> Array:
	var result := []
	for job in jobs:
		if job.location == location:
			result.append(job)
	return result

func apply(job_id: String) -> String:
	for job in jobs:
		if job.id == job_id:
			if state.job_id == job_id:
				return "Kamu sudah bekerja di posisi ini."
			state.job_id = job.id
			state.job_title = job.title
			state.reputation += 1
			state.save_local()
			state.changed.emit()
			career_updated.emit()
			return "Selamat! Kamu diterima sebagai %s." % job.title
	return "Lowongan pekerjaan tidak ditemukan."

func work_shift() -> String:
	if state.job_id == "none":
		return "Kamu belum memiliki pekerjaan."

	for job in jobs:
		if job.id == state.job_id:
			if state.energy < job.energy:
				return "Energi tidak cukup untuk bekerja. Istirahat dahulu."

			state.energy -= job.energy
			state.hunger = maxi(0, state.hunger - 7)
			state.thirst = maxi(0, state.thirst - 8)
			state.cash += job.salary
			state.add_xp(30)
			state.world_flags["total_shifts"] = int(state.world_flags.get("total_shifts", 0)) + 1
			state.save_local()
			state.changed.emit()

			var quests = get_node_or_null("../QuestSystem")
			if quests:
				quests.progress("work_once")

			return "Shift selesai! Gaji Rp%d berhasil diterima." % job.salary

	return "Data pekerjaan tidak tersedia."
