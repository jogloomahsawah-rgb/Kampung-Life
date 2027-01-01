extends Node
class_name KLCareerSystem

const OPEN_HOUR := 6
const CLOSE_HOUR := 18
const RAISE_EVERY := 4
const MAX_RAISE := 5
const GOOD_SCORE := 0.75
const RANKS := ["Magang", "Junior", "Tetap", "Senior", "Kepala", "Manajer"]

# kind: "timing" = ketepatan, "route" = mendatangi beberapa titik, lainnya = KLChoiceGame.
const JOBS := {
	"shopkeeper": {"title": "Penjaga Toko", "icon": "🛒", "location": "Pasar Desa", "salary": 60000, "energy": 14, "level": 1, "kind": "store", "task": "Ingat belanjaan pembeli, lalu ambilkan"},
	"farmer": {"title": "Buruh Tani", "icon": "🌾", "location": "Sawah", "salary": 65000, "energy": 16, "level": 1, "kind": "timing", "task": "Cangkul tanah tepat waktu"},
	"restaurant": {"title": "Pelayan Restoran", "icon": "🍽", "location": "Warung Makan", "salary": 70000, "energy": 16, "level": 1, "kind": "waiter", "task": "Ingat pesanan tamu, lalu antar"},
	"herder": {"title": "Perawat Ternak", "icon": "🐔", "location": "Kandang", "salary": 62000, "energy": 15, "level": 1, "kind": "timing", "task": "Tuang pakan dengan pas"},
	"caretaker": {"title": "Marbot Masjid", "icon": "🕌", "location": "Masjid", "salary": 58000, "energy": 11, "level": 1, "kind": "timing", "task": "Sapu halaman dengan rapi"},
	"miller": {"title": "Operator Giling", "icon": "🍚", "location": "Penggilingan", "salary": 85000, "energy": 18, "level": 2, "kind": "timing", "task": "Matikan mesin saat beras pas"},
	"courier": {"title": "Kurir Paket", "icon": "📦", "location": "Agen Ekspedisi", "salary": 95000, "energy": 20, "level": 2, "kind": "route", "task": "Antar 3 paket ke alamat"},
	"mechanic": {"title": "Montir", "icon": "🔧", "location": "Bengkel", "salary": 110000, "energy": 24, "level": 3, "kind": "timing", "task": "Kencangkan baut dengan pas"},
	"teacher": {"title": "Guru Les", "icon": "🎓", "location": "Sekolah", "salary": 125000, "energy": 18, "level": 4, "kind": "teacher", "task": "Jawab pertanyaan murid"},
	"clerk": {"title": "Staf Desa", "icon": "🏛", "location": "Balai Desa", "salary": 150000, "energy": 20, "level": 5, "kind": "clerk", "task": "Pilih surat yang dibutuhkan warga"}
}

var state: KLGameState

func setup(s: KLGameState) -> void:
	state = s
	if not JOBS.has(state.job_id):
		state.job_id = "none"
		state.job_title = "Belum bekerja"

func job_at(location: String) -> String:
	for id in JOBS:
		if JOBS[id].location == location:
			return id
	return ""

func raise_level(job_id: String) -> int:
	return mini(MAX_RAISE, state.stat("shift_" + job_id) / RAISE_EVERY)

func salary(job_id: String) -> int:
	return KLKota.wage(int(JOBS[job_id].salary * (1.0 + raise_level(job_id) * 0.1)))

# Suasana hati memengaruhi hasil kerja: 0.9 saat murung sampai 1.1 saat bahagia.
func mood_factor() -> float:
	return 0.9 + state.mood * 0.002

func rank(job_id: String) -> String:
	return RANKS[raise_level(job_id)]

func apply(job_id: String) -> String:
	if not JOBS.has(job_id):
		return "!Lowongan tidak ditemukan."
	var job: Dictionary = JOBS[job_id]
	if state.job_id == job_id:
		return "!Kamu sudah bekerja di sini."
	if state.level < int(job.level):
		return "!Butuh level %d untuk posisi ini." % job.level
	state.job_id = job_id
	state.job_title = job.title
	state.record("apply")
	return "Diterima sebagai %s!" % job.title

func resign() -> String:
	if state.job_id == "none":
		return "!Kamu belum punya pekerjaan."
	var old := state.job_title
	state.job_id = "none"
	state.job_title = "Belum bekerja"
	return "Kamu berhenti sebagai %s. Pengalamanmu tetap tercatat." % old

# Kosong berarti shift boleh dimulai.
func shift_problem() -> String:
	if not JOBS.has(state.job_id):
		return "!Kamu belum punya pekerjaan."
	if state.hour < OPEN_HOUR or state.hour >= CLOSE_HOUR:
		return "!Jam kerja pukul %02d.00–%02d.00." % [OPEN_HOUR, CLOSE_HOUR]
	if state.energy < int(JOBS[state.job_id].energy):
		return "!Energi tidak cukup. Tidur dulu di rumah."
	return ""

# score 0..1: hasil kerja memengaruhi upah.
func finish_shift(score: float) -> String:
	var id := state.job_id
	var pay := int(round(salary(id) * (0.6 + 0.5 * clampf(score, 0.0, 1.0)) * mood_factor() / 500.0)) * 500
	var before := raise_level(id)
	state.use_energy(int(JOBS[id].energy))
	state.cash += pay
	state.record("shift")
	state.record("shift_" + id)
	state.record("earned", pay)
	if score >= GOOD_SCORE:
		state.record("good_" + id)
	if score >= 0.99:
		state.reputation += 1
	state.add_xp(25 + int(20 * score))
	var message := "Shift selesai! Upah %s." % KLGameState.money(pay)
	if raise_level(id) > before:
		message += " Naik jabatan jadi %s, upah pokok %s!" % [rank(id), KLGameState.money(salary(id))]
	return message
