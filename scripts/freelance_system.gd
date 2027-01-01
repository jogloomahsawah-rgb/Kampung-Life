extends Node
class_name KLFreelanceSystem

# Kerja lepas per proyek: tawaran berganti tiap hari, dikerjakan beberapa sesi,
# dibayar saat selesai. Lewat tenggat berarti batal dan reputasi turun.
const MAX_ACTIVE := 2
const OFFERS := 4
const MINUTES := 120
const ENERGY := 14
const PROJECTS := {
	"fence": {"title": "Cat Pagar Sekolah", "icon": "🏫", "client": "Bu Guru Ani", "at": "Sekolah", "kind": "timing", "task": "Sapukan cat dengan rata", "sessions": 2, "pay": 150000, "days": 3, "level": 1},
	"storage": {"title": "Rapikan Gudang Pasar", "icon": "📦", "client": "Pak Joko", "at": "Pasar Desa", "kind": "store", "task": "Ambilkan barang sesuai daftar", "sessions": 2, "pay": 140000, "days": 3, "level": 1},
	"pond": {"title": "Bersihkan Embung", "icon": "🎣", "client": "Pak Lurah", "at": "Embung", "kind": "timing", "task": "Angkat sampah tepat waktu", "sessions": 2, "pay": 160000, "days": 3, "level": 1},
	"invites": {"title": "Sebar Undangan Hajatan", "icon": "🎁", "client": "Bu Tini", "at": "Agen Ekspedisi", "kind": "route", "task": "Antar undangan ke 3 alamat", "sessions": 1, "pay": 110000, "days": 2, "level": 1},
	"catering": {"title": "Katering Rapat Desa", "icon": "🍛", "client": "Pak Lurah", "at": "Balai Desa", "kind": "waiter", "task": "Ingat pesanan peserta rapat", "sessions": 2, "pay": 200000, "days": 3, "level": 2},
	"roof": {"title": "Perbaiki Atap Masjid", "icon": "🕌", "client": "Ustadz Hasan", "at": "Masjid", "kind": "timing", "task": "Paku genteng dengan pas", "sessions": 3, "pay": 300000, "days": 4, "level": 2},
	"tutoring": {"title": "Les Privat Ujian", "icon": "🎓", "client": "Bu Guru Ani", "at": "Sekolah", "kind": "teacher", "task": "Bantu murid berlatih soal", "sessions": 3, "pay": 340000, "days": 4, "level": 3},
	"kitchen": {"title": "Dapur Hajatan", "icon": "🍜", "client": "Bu Sari", "at": "Warung Makan", "kind": "waiter", "task": "Siapkan pesanan tamu hajatan", "sessions": 3, "pay": 320000, "days": 4, "level": 3},
	"motorbike": {"title": "Servis Motor Ekspedisi", "icon": "🔧", "client": "Mbak Rina", "at": "Agen Ekspedisi", "kind": "timing", "task": "Setel mesin dengan pas", "sessions": 3, "pay": 360000, "days": 4, "level": 3},
	"census": {"title": "Pendataan Warga", "icon": "📋", "client": "Pak Lurah", "at": "Balai Desa", "kind": "clerk", "task": "Cocokkan surat dengan kebutuhan", "sessions": 3, "pay": 420000, "days": 4, "level": 4},
	"barn": {"title": "Bangun Kandang Baru", "icon": "🔨", "client": "Pak Budi", "at": "Kandang", "kind": "timing", "task": "Pasang rangka dengan pas", "sessions": 4, "pay": 600000, "days": 5, "level": 4}
}

var state: KLGameState

func setup(s: KLGameState) -> void:
	state = s
	if not state.world_flags.get("projects") is Array:
		state.world_flags["projects"] = []
	if not state.world_flags.get("offers") is Array:
		_refresh_offers()

func active() -> Array:
	return state.world_flags["projects"]

func offers() -> Array:
	return state.world_flags["offers"]

func find(id: String) -> Dictionary:
	for project in active():
		if project.id == id:
			return project
	return {}

func at_place(place: String) -> Array:
	return active().filter(func(project): return PROJECTS[project.id].at == place)

func days_left(project: Dictionary) -> int:
	return int(project.due) - state.day

func accept(id: String) -> String:
	if not id in offers():
		return "!Tawaran ini sudah tidak ada."
	if active().size() >= MAX_ACTIVE:
		return "!Selesaikan dulu proyekmu. Maksimal %d sekaligus." % MAX_ACTIVE
	var data: Dictionary = PROJECTS[id]
	if state.level < int(data.level):
		return "!Butuh level %d untuk proyek ini." % data.level
	offers().erase(id)
	active().append({"id": id, "done": 0, "score": 0.0, "due": state.day + int(data.days)})
	return "Proyek diterima! Kerjakan di %s." % data.at

func problem() -> String:
	if state.hour < 6 or state.hour >= 20:
		return "!Proyek dikerjakan pukul 06.00–20.00."
	if state.energy < ENERGY:
		return "!Energi tidak cukup. Istirahat dulu."
	return ""

func finish_session(id: String, score: float) -> String:
	var project := find(id)
	if project.is_empty():
		return "!Proyek ini sudah berakhir."
	var data: Dictionary = PROJECTS[id]
	state.use_energy(ENERGY)
	state.add_xp(15)
	project.done = int(project.done) + 1
	project.score = float(project.score) + clampf(score, 0.0, 1.0)
	if int(project.done) < int(data.sessions):
		return "Sesi %d/%d selesai." % [project.done, data.sessions]
	var quality := float(project.score) / int(data.sessions)
	var pay := int(round(KLKota.wage(int(data.pay)) * (0.6 + 0.5 * quality) / 1000.0)) * 1000
	active().erase(project)
	state.cash += pay
	state.reputation += 2 if quality >= 0.75 else 1
	state.add_xp(30)
	state.record("project")
	state.record("earned", pay)
	return "Proyek %s beres! %s membayar %s." % [data.title, data.client, KLGameState.money(pay)]

func on_new_day() -> void:
	for project in active().duplicate():
		if days_left(project) < 0:
			active().erase(project)
			state.reputation = maxi(0, state.reputation - 2)
			state.toast.emit("!Proyek %s lewat tenggat. Reputasi −2." % PROJECTS[project.id].title)
	_refresh_offers()

func _refresh_offers() -> void:
	var easy := []
	var others := []
	for id in PROJECTS:
		if not find(id).is_empty():
			continue
		(easy if state.level >= int(PROJECTS[id].level) else others).append(id)
	easy.shuffle()
	others.shuffle()
	# Sebagian besar bisa langsung diambil, satu lagi jadi incaran.
	state.world_flags["offers"] = (easy.slice(0, OFFERS - 1) + others + easy.slice(OFFERS - 1)).slice(0, OFFERS)
