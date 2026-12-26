extends Node
class_name KLQuestSystem

signal completed(title: String)

# Misi utama berurutan. "stat" dihitung dari KLGameState.stats, sisanya dari kondisi pemain.
# "at" adalah lokasi yang ditunjuk panah pemandu.
const MAIN := [
	{"title": "Sapa Pak Lurah", "text": "Datangi Balai Desa dan perkenalkan dirimu.", "stat": "talk_Balai Desa", "target": 1, "reward": 20000, "at": "Balai Desa"},
	{"title": "Cari Kerja", "text": "Lamar pekerjaan di Pasar Desa.", "stat": "apply", "target": 1, "reward": 15000, "at": "Pasar Desa"},
	{"title": "Shift Pertama", "text": "Selesaikan satu shift di tempat kerjamu.", "stat": "shift", "target": 1, "reward": 30000, "at": "job"},
	{"title": "Isi Perut", "text": "Buka Tas lalu makan sesuatu.", "stat": "eat", "target": 1, "reward": 15000, "at": "Warung Makan"},
	{"title": "Istirahat", "text": "Tidur di rumah untuk memulihkan energi.", "stat": "sleep", "target": 1, "reward": 20000, "at": "Rumah"},
	{"title": "Belanja Benih", "text": "Beli 3 barang di Pasar Desa, termasuk Benih Padi.", "stat": "buy", "target": 3, "reward": 20000, "at": "Pasar Desa"},
	{"title": "Belajar Bertani", "text": "Tanam 3 benih padi di Sawah.", "stat": "plant", "target": 3, "reward": 30000, "at": "Sawah"},
	{"title": "Panen Raya", "text": "Panen 3 petak padi. Siram agar hasilnya banyak.", "stat": "harvest", "target": 3, "reward": 50000, "at": "Sawah"},
	{"title": "Jual Hasil Bumi", "text": "Jual 10 hasil panen di Pasar Desa.", "stat": "sell", "target": 10, "reward": 40000, "at": "Pasar Desa"},
	{"title": "Mulai Menabung", "text": "Punya tabungan Rp100.000 di koperasi Balai Desa.", "value": "bank", "target": 100000, "reward": 50000, "at": "Balai Desa"},
	{"title": "Roda Dua", "text": "Beli Sepeda di Bengkel.", "stat": "vehicle", "target": 1, "reward": 75000, "at": "Bengkel"},
	{"title": "Peternak Pemula", "text": "Beli seekor hewan di Kandang.", "stat": "animal", "target": 1, "reward": 75000, "at": "Kandang"},
	{"title": "Buka Usaha", "text": "Bangun warung di tanah kosongmu.", "stat": "warung", "target": 1, "reward": 250000, "at": "Warungku"},
	{"title": "Warung Laris", "text": "Layani 50 pelanggan di warungmu.", "stat": "customer", "target": 50, "reward": 300000, "at": "Warungku"},
	{"title": "Tangan Tukang", "text": "Dirikan satu bangunan lewat menu Bangun.", "stat": "construct", "target": 1, "reward": 150000, "at": ""},
	{"title": "Renovasi", "text": "Tingkatkan level rumahmu.", "stat": "home_upgrade", "target": 1, "reward": 250000, "at": "Rumah"},
	{"title": "Usaha Naik Kelas", "text": "Capai warung level 3.", "stat": "warung_upgrade", "target": 2, "reward": 500000, "at": "Warungku"},
	{"title": "Juragan Sukamaju", "text": "Kumpulkan kekayaan Rp10.000.000 (tunai + tabungan).", "value": "wealth", "target": 10000000, "reward": 1000000, "at": ""}
]

const DAILY_POOL := [
	{"title": "Kerja satu shift", "stat": "shift", "target": 1, "reward": 20000},
	{"title": "Siram 3 tanaman", "stat": "water", "target": 3, "reward": 15000},
	{"title": "Jual 8 barang", "stat": "sell", "target": 8, "reward": 20000},
	{"title": "Ngobrol dengan 3 warga", "stat": "talk", "target": 3, "reward": 15000},
	{"title": "Pancing 2 ikan", "stat": "fish", "target": 2, "reward": 20000},
	{"title": "Panen 2 petak", "stat": "harvest", "target": 2, "reward": 20000}
]

var state: KLGameState

func setup(s: KLGameState) -> void:
	state = s
	if state.world_flags.get("daily") == null or int(state.world_flags["daily"].get("day", 0)) != state.day:
		on_new_day()

func on_new_day() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = state.day * 7919
	var picks := []
	while picks.size() < 3:
		var index := rng.randi_range(0, DAILY_POOL.size() - 1)
		if not index in picks:
			picks.append(index)
	var tasks := []
	for index in picks:
		tasks.append({"id": index, "base": state.stat(DAILY_POOL[index].stat), "done": false})
	state.world_flags["daily"] = {"day": state.day, "tasks": tasks}

func main_index() -> int:
	return int(state.world_flags.get("main_quest", 0))

func current() -> Dictionary:
	return MAIN[main_index()] if main_index() < MAIN.size() else {}

func progress(quest: Dictionary) -> int:
	var value := 0
	match quest.get("value", ""):
		"bank": value = state.bank
		"wealth": value = state.cash + state.bank
		_: value = state.stat(quest.stat)
	return mini(value, quest.target)

func target_location() -> String:
	var at := str(current().get("at", ""))
	if at == "job":
		return str(KLCareerSystem.JOBS.get(state.job_id, {}).get("location", "Pasar Desa"))
	return at

func dailies() -> Array:
	var result := []
	for task in state.world_flags["daily"].tasks:
		var data: Dictionary = DAILY_POOL[int(task.id)]
		result.append({"title": data.title, "reward": data.reward, "target": data.target, "done": task.done,
			"progress": data.target if task.done else clampi(state.stat(data.stat) - int(task.base), 0, data.target)})
	return result

# Dipanggil setelah setiap aksi; hadiah diberikan otomatis.
func check() -> void:
	while not current().is_empty() and progress(current()) >= int(current().target):
		var quest := current()
		state.world_flags["main_quest"] = main_index() + 1
		state.cash += int(quest.reward)
		state.add_xp(30)
		completed.emit("Misi selesai: %s (+%s)" % [quest.title, KLGameState.money(quest.reward)])
	for task in state.world_flags["daily"].tasks:
		var data: Dictionary = DAILY_POOL[int(task.id)]
		if not task.done and state.stat(data.stat) - int(task.base) >= int(data.target):
			task.done = true
			state.cash += int(data.reward)
			state.add_xp(15)
			completed.emit("Tugas harian: %s (+%s)" % [data.title, KLGameState.money(data.reward)])
