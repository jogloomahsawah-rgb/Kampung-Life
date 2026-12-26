extends Node
class_name KLQuestSystem

signal completed(title: String)

# Misi utama berurutan. "stat" dihitung dari KLGameState.stats, sisanya dari kondisi pemain.
# "at" adalah lokasi yang ditunjuk panah pemandu.
const MAIN := [
	{"title": "Sapa Pak Lurah", "text": "Datangi Balai Desa dan perkenalkan dirimu.", "stat": "talk_Balai Desa", "target": 1, "reward": 20000, "at": "Balai Desa"},
	{"title": "Cari Kerja", "text": "Lamar di Pasar Desa, atau lewat Menu lalu Cari kerja.", "stat": "apply", "target": 1, "reward": 15000, "at": "Pasar Desa"},
	{"title": "Shift Pertama", "text": "Selesaikan satu shift di tempat kerjamu.", "stat": "shift", "target": 1, "reward": 30000, "at": "job"},
	{"title": "Isi Perut", "text": "Buka Tas lalu makan sesuatu.", "stat": "eat", "target": 1, "reward": 15000, "at": "Warung Makan"},
	{"title": "Bantu Tetangga", "text": "Sapa warga yang bertanda seru dan selesaikan 1 permintaannya.", "stat": "side", "target": 1, "reward": 30000, "at": ""},
	{"title": "Istirahat", "text": "Tidur di rumah untuk memulihkan energi.", "stat": "sleep", "target": 1, "reward": 20000, "at": "Rumah"},
	{"title": "Belanja Benih", "text": "Beli 3 barang di Pasar Desa, termasuk Benih Padi.", "stat": "buy", "target": 3, "reward": 20000, "at": "Pasar Desa"},
	{"title": "Belajar Bertani", "text": "Tanam 3 benih padi di Sawah.", "stat": "plant", "target": 3, "reward": 30000, "at": "Sawah"},
	{"title": "Panen Raya", "text": "Panen 3 petak padi. Siram agar hasilnya banyak.", "stat": "harvest", "target": 3, "reward": 50000, "at": "Sawah"},
	{"title": "Jual Hasil Bumi", "text": "Jual 10 hasil panen di Pasar Desa.", "stat": "sell", "target": 10, "reward": 40000, "at": "Pasar Desa"},
	{"title": "Mulai Menabung", "text": "Punya tabungan Rp100.000 di koperasi Balai Desa.", "value": "bank", "target": 100000, "reward": 50000, "at": "Balai Desa"},
	{"title": "Kerja Lepas", "text": "Ambil proyek di Menu, Cari kerja, lalu selesaikan.", "stat": "project", "target": 1, "reward": 60000, "at": ""},
	{"title": "Roda Dua", "text": "Beli Sepeda di Bengkel.", "stat": "vehicle", "target": 1, "reward": 75000, "at": "Bengkel"},
	{"title": "Peternak Pemula", "text": "Beli seekor hewan di Kandang.", "stat": "animal", "target": 1, "reward": 75000, "at": "Kandang"},
	{"title": "Buka Usaha", "text": "Bangun warung di tanah kosongmu.", "stat": "warung", "target": 1, "reward": 250000, "at": "Warungku"},
	{"title": "Warung Laris", "text": "Layani 50 pelanggan di warungmu.", "stat": "customer", "target": 50, "reward": 300000, "at": "Warungku"},
	{"title": "Tangan Tukang", "text": "Dirikan satu bangunan lewat menu Bangun.", "stat": "construct", "target": 1, "reward": 150000, "at": ""},
	{"title": "Renovasi", "text": "Tingkatkan level rumahmu.", "stat": "home_upgrade", "target": 1, "reward": 250000, "at": "Rumah"},
	{"title": "Isi Rumah", "text": "Beli 2 perabot untuk rumahmu.", "stat": "furniture", "target": 2, "reward": 250000, "at": "Rumah"},
	{"title": "Usaha Naik Kelas", "text": "Capai warung level 3.", "stat": "warung_upgrade", "target": 2, "reward": 500000, "at": "Warungku"},
	{"title": "Rumah Sendiri", "text": "Beli rumah dengan uangmu sendiri.", "stat": "home", "target": 1, "reward": 1000000, "at": "Rumah"},
	{"title": "Juragan Sukamaju", "text": "Kumpulkan kekayaan Rp10.000.000 (tunai + tabungan).", "value": "wealth", "target": 10000000, "reward": 1000000, "at": ""}
]

# Misi khusus tiap pekerjaan, berurutan. "good" = shift dengan hasil minimal 75%.
const JOB_QUESTS := {
	"herder": [
		{"title": "Kenalan dengan Ayam", "text": "Selesaikan 1 shift di kandang.", "stat": "shift_herder", "target": 1, "reward": 25000},
		{"title": "Takaran Pas", "text": "Raih hasil bagus dalam 3 shift.", "stat": "good_herder", "target": 3, "reward": 78000},
		{"title": "Kandang Bersih", "text": "Selesaikan 8 shift di kandang.", "stat": "shift_herder", "target": 8, "reward": 155000},
		{"title": "Sahabat Ternak", "text": "Raih 12 shift dengan hasil bagus.", "stat": "good_herder", "target": 12, "reward": 350000}],
	"caretaker": [
		{"title": "Halaman Bersih", "text": "Selesaikan 1 shift di masjid.", "stat": "shift_caretaker", "target": 1, "reward": 25000},
		{"title": "Rapi Setiap Hari", "text": "Raih hasil bagus dalam 3 shift.", "stat": "good_caretaker", "target": 3, "reward": 75000},
		{"title": "Menjelang Hari Raya", "text": "Selesaikan 8 shift di masjid.", "stat": "shift_caretaker", "target": 8, "reward": 150000},
		{"title": "Dipercaya Jamaah", "text": "Raih 12 shift dengan hasil bagus.", "stat": "good_caretaker", "target": 12, "reward": 340000}],
	"miller": [
		{"title": "Suara Mesin", "text": "Selesaikan 1 shift di penggilingan.", "stat": "shift_miller", "target": 1, "reward": 30000},
		{"title": "Beras Pulen", "text": "Raih hasil bagus dalam 3 shift.", "stat": "good_miller", "target": 3, "reward": 95000},
		{"title": "Panen Raya Desa", "text": "Selesaikan 8 shift di penggilingan.", "stat": "shift_miller", "target": 8, "reward": 200000},
		{"title": "Ahli Giling", "text": "Raih 12 shift dengan hasil bagus.", "stat": "good_miller", "target": 12, "reward": 450000}],
	"shopkeeper": [
		{"title": "Hari Pertama di Toko", "text": "Selesaikan 1 shift jaga toko.", "stat": "shift_shopkeeper", "target": 1, "reward": 25000},
		{"title": "Hafal Isi Rak", "text": "Layani pembeli tanpa banyak salah dalam 3 shift.", "stat": "good_shopkeeper", "target": 3, "reward": 75000},
		{"title": "Musim Ramai", "text": "Selesaikan 8 shift jaga toko.", "stat": "shift_shopkeeper", "target": 8, "reward": 150000},
		{"title": "Kepercayaan Pak Joko", "text": "Raih 12 shift dengan hasil bagus.", "stat": "good_shopkeeper", "target": 12, "reward": 350000}],
	"farmer": [
		{"title": "Tangan Berlumpur", "text": "Selesaikan 1 shift di sawah.", "stat": "shift_farmer", "target": 1, "reward": 25000},
		{"title": "Cangkul yang Pas", "text": "Raih hasil bagus dalam 3 shift.", "stat": "good_farmer", "target": 3, "reward": 80000},
		{"title": "Musim Tanam", "text": "Selesaikan 8 shift di sawah.", "stat": "shift_farmer", "target": 8, "reward": 160000},
		{"title": "Mandor Sawah", "text": "Raih 12 shift dengan hasil bagus.", "stat": "good_farmer", "target": 12, "reward": 360000}],
	"restaurant": [
		{"title": "Celemek Baru", "text": "Selesaikan 1 shift sebagai pelayan.", "stat": "shift_restaurant", "target": 1, "reward": 25000},
		{"title": "Hafal Pesanan", "text": "Antar pesanan dengan benar dalam 3 shift.", "stat": "good_restaurant", "target": 3, "reward": 80000},
		{"title": "Jam Makan Siang", "text": "Selesaikan 8 shift sebagai pelayan.", "stat": "shift_restaurant", "target": 8, "reward": 175000},
		{"title": "Pelayan Teladan", "text": "Raih 12 shift dengan hasil bagus.", "stat": "good_restaurant", "target": 12, "reward": 400000}],
	"courier": [
		{"title": "Antaran Pertama", "text": "Selesaikan 1 rute antar paket.", "stat": "shift_courier", "target": 1, "reward": 30000},
		{"title": "Tepat Waktu", "text": "Selesaikan 3 rute dengan cepat.", "stat": "good_courier", "target": 3, "reward": 100000},
		{"title": "Hafal Jalan Desa", "text": "Selesaikan 8 rute.", "stat": "shift_courier", "target": 8, "reward": 220000},
		{"title": "Kurir Kilat", "text": "Raih 12 rute cepat.", "stat": "good_courier", "target": 12, "reward": 500000}],
	"mechanic": [
		{"title": "Kunci Inggris", "text": "Selesaikan 1 shift di bengkel.", "stat": "shift_mechanic", "target": 1, "reward": 35000},
		{"title": "Baut Presisi", "text": "Raih hasil bagus dalam 3 shift.", "stat": "good_mechanic", "target": 3, "reward": 120000},
		{"title": "Servis Besar", "text": "Selesaikan 8 shift di bengkel.", "stat": "shift_mechanic", "target": 8, "reward": 260000},
		{"title": "Montir Andalan", "text": "Raih 12 shift dengan hasil bagus.", "stat": "good_mechanic", "target": 12, "reward": 600000}],
	"teacher": [
		{"title": "Papan Tulis", "text": "Selesaikan 1 shift mengajar.", "stat": "shift_teacher", "target": 1, "reward": 40000},
		{"title": "Guru Favorit", "text": "Jawab murid dengan benar dalam 3 shift.", "stat": "good_teacher", "target": 3, "reward": 140000},
		{"title": "Persiapan Ujian", "text": "Selesaikan 8 shift mengajar.", "stat": "shift_teacher", "target": 8, "reward": 300000},
		{"title": "Pahlawan Tanpa Tanda Jasa", "text": "Raih 12 shift dengan hasil bagus.", "stat": "good_teacher", "target": 12, "reward": 700000}],
	"clerk": [
		{"title": "Meja Pelayanan", "text": "Selesaikan 1 shift di Balai Desa.", "stat": "shift_clerk", "target": 1, "reward": 50000},
		{"title": "Surat Tidak Tertukar", "text": "Pilih surat dengan benar dalam 3 shift.", "stat": "good_clerk", "target": 3, "reward": 160000},
		{"title": "Antrean Panjang", "text": "Selesaikan 8 shift di Balai Desa.", "stat": "shift_clerk", "target": 8, "reward": 350000},
		{"title": "Tangan Kanan Pak Lurah", "text": "Raih 12 shift dengan hasil bagus.", "stat": "good_clerk", "target": 12, "reward": 800000}]
}

# Misi wirausaha, berurutan dan terpisah dari pekerjaan.
const BUSINESS_QUESTS := [
	{"title": "Modal Nekat", "text": "Buka satu usaha di Menu, Usaha.", "stat": "venture", "target": 1, "reward": 100000},
	{"title": "Rajin Mengurus", "text": "Urus usahamu 5 kali.", "stat": "tend", "target": 5, "reward": 150000},
	{"title": "Laba Sejuta", "text": "Kumpulkan laba usaha Rp1.000.000.", "stat": "venture_income", "target": 1000000, "reward": 300000},
	{"title": "Naik Kelas", "text": "Naikkan level usaha 2 kali.", "stat": "venture_upgrade", "target": 2, "reward": 500000},
	{"title": "Pengusaha Desa", "text": "Punya 3 usaha.", "stat": "venture", "target": 3, "reward": 1000000},
	{"title": "Raja Usaha Sukamaju", "text": "Punya semua 6 usaha.", "stat": "venture", "target": 6, "reward": 10000000}
]

# Misi sampingan: sapa warga untuk menerimanya. "items" diserahkan, "stat" dihitung sejak diterima.
const SIDE := {
	"Andi": [
		{"title": "Bekal Kurir", "text": "Seharian antar paket, belum sempat makan. Bawakan Nasi Goreng dan Air Mineral, ya?", "items": {"Nasi Goreng": 1, "Air Mineral": 1}, "reward": 45000},
		{"title": "Pagar Rumah Andi", "text": "Pagar rumahku roboh. Ada 4 Kayu?", "items": {"Kayu": 4}, "reward": 90000},
		{"title": "Giliran Kerja", "text": "Ayo sama-sama rajin! Selesaikan 3 shift, nanti kutraktir.", "stat": "shift", "target": 3, "reward": 120000}],
	"Bu Tini": [
		{"title": "Sayur Sop", "text": "Ibu mau masak sop, sayurnya kurang 3. Bisa belikan?", "items": {"Sayur": 3}, "reward": 45000},
		{"title": "Kue Arisan", "text": "Besok arisan. Ibu butuh 6 Telur dan 2 Susu untuk kue.", "items": {"Telur": 6, "Susu": 2}, "reward": 110000},
		{"title": "Beras Hajatan", "text": "Anak Ibu mau syukuran. Tolong 10 Beras, ya.", "items": {"Beras": 10}, "reward": 230000}],
	"Pak Karto": [
		{"title": "Benih Pinjaman", "text": "Benih Bapak habis dimakan burung. Boleh minta 5?", "items": {"Benih Padi": 5}, "reward": 40000},
		{"title": "Gotong Royong Sawah", "text": "Rawat sawahmu: siram 5 petak, biar airnya merata.", "stat": "water", "target": 5, "reward": 70000},
		{"title": "Lumbung Desa", "text": "Lumbung desa menipis. Sumbang 20 Padi, desa pasti berterima kasih.", "items": {"Padi": 20}, "reward": 180000}],
	"Mbak Dewi": [
		{"title": "Sarapan Darurat", "text": "Kesiangan! Bawakan aku 2 Roti, dong.", "items": {"Roti": 2}, "reward": 35000},
		{"title": "Belajar Jualan", "text": "Coba jual 10 barang di pasar. Itu latihan sebelum buka usaha.", "stat": "sell", "target": 10, "reward": 80000},
		{"title": "Renovasi Kios", "text": "Kiosku mau diperbaiki. Butuh 3 Semen dan 5 Batu.", "items": {"Semen": 3, "Batu": 5}, "reward": 170000}],
	"Joko": [
		{"title": "Umpan Habis", "text": "Lagi asyik mancing, umpannya habis. Punya 5?", "items": {"Umpan": 5}, "reward": 35000},
		{"title": "Lomba Mancing", "text": "Taruhan, yuk! Pancing 3 ikan kalau bisa.", "stat": "fish", "target": 3, "reward": 90000},
		{"title": "Ikan Bakar Bareng", "text": "Malam ini bakar ikan. Bawa 4 Ikan, ya!", "items": {"Ikan": 4}, "reward": 130000}],
	"Bu Yati": [
		{"title": "Ayam Kelaparan", "text": "Pakan ayam Ibu habis. Titip 5 Pakan Ayam, Nak.", "items": {"Pakan Ayam": 5}, "reward": 40000},
		{"title": "Kenalan Baru", "text": "Jangan di rumah terus. Sapa warga 4 kali di hari-hari ini.", "stat": "talk", "target": 4, "reward": 60000},
		{"title": "Susu untuk Posyandu", "text": "Anak-anak posyandu butuh 5 Susu. Bisa bantu?", "items": {"Susu": 5}, "reward": 140000}]
}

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
	for key in ["job_quests", "side", "friends"]:
		if not state.world_flags.get(key) is Dictionary:
			state.world_flags[key] = {}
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
		"wealth": value = state.cash + state.bank + (int(state.businesses[0].get("balance", 0)) if not state.businesses.is_empty() else 0)
		_: value = state.stat(quest.stat)
	return mini(value, quest.target)

func target_location() -> String:
	var at := str(current().get("at", ""))
	if at == "job":
		return str(KLCareerSystem.JOBS.get(state.job_id, {}).get("location", "Pasar Desa"))
	return at

func job_index() -> int:
	return int(state.world_flags["job_quests"].get(state.job_id, 0))

func job_quest() -> Dictionary:
	var list: Array = JOB_QUESTS.get(state.job_id, [])
	return list[job_index()] if job_index() < list.size() else {}

func business_index() -> int:
	return int(state.world_flags.get("business_quest", 0))

func business_quest() -> Dictionary:
	return BUSINESS_QUESTS[business_index()] if business_index() < BUSINESS_QUESTS.size() else {}

# --- Misi sampingan ------------------------------------------------------------

func side_index(who: String) -> int:
	return int(state.world_flags["side"].get(who, {}).get("index", 0))

func side_quest(who: String) -> Dictionary:
	var list: Array = SIDE.get(who, [])
	return list[side_index(who)] if side_index(who) < list.size() else {}

func side_accepted(who: String) -> bool:
	return bool(state.world_flags["side"].get(who, {}).get("accepted", false))

# [sudah, target]
func side_progress(who: String) -> Array:
	var quest := side_quest(who)
	if quest.has("items"):
		var have := 0
		var total := 0
		for item in quest.items:
			have += mini(state.item_count(item), quest.items[item])
			total += int(quest.items[item])
		return [have, total]
	var base := int(state.world_flags["side"].get(who, {}).get("base", 0))
	return [clampi(state.stat(quest.stat) - base, 0, quest.target), int(quest.target)]

func side_ready(who: String) -> bool:
	if side_quest(who).is_empty() or not side_accepted(who):
		return false
	var value := side_progress(who)
	return value[0] >= value[1]

func accept_side(who: String) -> String:
	var quest := side_quest(who)
	if quest.is_empty() or side_accepted(who):
		return "!Tidak ada permintaan baru."
	state.world_flags["side"][who] = {"index": side_index(who), "accepted": true, "base": state.stat(quest.get("stat", ""))}
	return "Misi sampingan diterima: %s" % quest.title

func finish_side(who: String) -> String:
	if not side_ready(who):
		return "!Permintaannya belum terpenuhi."
	var quest := side_quest(who)
	for item in quest.get("items", {}):
		state.add_item(item, -int(quest.items[item]))
	state.world_flags["side"][who] = {"index": side_index(who) + 1, "accepted": false, "base": 0}
	state.cash += int(quest.reward)
	state.add_xp(30)
	state.reputation += 2
	state.record("side")
	befriend(who, 15)
	return "%s berterima kasih! +%s, reputasi +2." % [who, KLGameState.money(quest.reward)]

func friendship(who: String) -> int:
	return int(state.world_flags["friends"].get(who, 0))

func befriend(who: String, points: int) -> void:
	state.world_flags["friends"][who] = mini(100, friendship(who) + points)

func friend_title(who: String) -> String:
	var points := friendship(who)
	return "Sahabat" if points >= 75 else ("Teman dekat" if points >= 40 else ("Teman" if points >= 15 else ("Kenalan" if points > 0 else "Orang baru")))

func gift(who: String, item: String) -> String:
	var key := "gift_" + who
	if int(state.world_flags.get(key, 0)) == state.day:
		return "!Hari ini sudah memberi hadiah."
	if state.item_count(item) < 1:
		return "!%s habis." % item
	state.add_item(item, -1)
	state.world_flags[key] = state.day
	befriend(who, 8)
	return "%s senang menerima %s. Pertemanan +8." % [who, item]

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
	while not job_quest().is_empty() and progress(job_quest()) >= int(job_quest().target):
		var quest := job_quest()
		state.world_flags["job_quests"][state.job_id] = job_index() + 1
		state.cash += int(quest.reward)
		state.reputation += 1
		state.add_xp(35)
		completed.emit("Misi kerja: %s (+%s)" % [quest.title, KLGameState.money(quest.reward)])
	while not business_quest().is_empty() and progress(business_quest()) >= int(business_quest().target):
		var quest := business_quest()
		state.world_flags["business_quest"] = business_index() + 1
		state.cash += int(quest.reward)
		state.reputation += 2
		state.add_xp(40)
		completed.emit("Misi usaha: %s (+%s)" % [quest.title, KLGameState.money(quest.reward)])
	for task in state.world_flags["daily"].tasks:
		var data: Dictionary = DAILY_POOL[int(task.id)]
		if not task.done and state.stat(data.stat) - int(task.base) >= int(data.target):
			task.done = true
			state.cash += int(data.reward)
			state.add_xp(15)
			completed.emit("Tugas harian: %s (+%s)" % [data.title, KLGameState.money(data.reward)])
