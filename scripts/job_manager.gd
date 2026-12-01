extends Node
class_name KLJobManager

const JOBS := [
	{"id":"farmer","name":"Petani","salary":65000,"energy":18,"xp":25,"location":"Sawah Timur"},
	{"id":"courier","name":"Kurir paket","salary":85000,"energy":22,"xp":30,"location":"Agen Ekspedisi"},
	{"id":"shopkeeper","name":"Penjaga toko","salary":60000,"energy":14,"xp":22,"location":"Pasar Desa"},
	{"id":"mechanic","name":"Montir","salary":95000,"energy":25,"xp":35,"location":"Bengkel Pak Darto"},
	{"id":"restaurant","name":"Karyawan warung makan","salary":70000,"energy":18,"xp":26,"location":"Warung Makan"}
]

func get_jobs() -> Array:
	return JOBS.duplicate(true)

func apply_job(state: KLGameState, job_id: String) -> String:
	for job in JOBS:
		if job.id == job_id:
			state.job_id = job.id
			state.job_title = job.name
			state.reputation += 1
			state.changed.emit()
			return "Kamu diterima sebagai %s." % job.name
	return "Lowongan tidak ditemukan."

func work_shift(state: KLGameState) -> String:
	if state.job_id == "none": return "Cari lowongan dan lamar pekerjaan terlebih dahulu."
	for job in JOBS:
		if job.id == state.job_id:
			if state.energy < int(job.energy): return "Energi tidak cukup. Istirahat dahulu."
			state.energy -= int(job.energy)
			state.hunger = maxi(0, state.hunger - 7)
			state.thirst = maxi(0, state.thirst - 8)
			state.cash += int(job.salary)
			state.add_xp(int(job.xp))
			return "Shift selesai sebagai %s. Gaji Rp%s masuk." % [job.name, job.salary]
	return "Data pekerjaan tidak ditemukan."
