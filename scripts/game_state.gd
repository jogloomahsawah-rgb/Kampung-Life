extends Node
class_name KLGameState

# Satu-satunya sumber data pemain. Semua sistem membaca & menulis ke sini.
signal changed
signal toast(message: String)

const SAVE_PATH := "user://kampung_life_save.json"
const DAY_NAMES := ["Senin", "Selasa", "Rabu", "Kamis", "Jumat", "Sabtu", "Minggu"]

# Nama barang dari save versi lama.
const LEGACY_ITEMS := {
	"nasi_goreng": "Nasi Goreng", "air_mineral": "Air Mineral", "roti": "Roti",
	"benih_padi": "Benih Padi", "pupuk": "Pupuk", "kayu": "Kayu", "batu": "Batu"
}

var uid := ""
var email := ""
var id_token := ""
var refresh_token := ""
# Waktu simpan cloud terakhir yang cocok dengan permainan ini. Kosong = belum pernah.
var cloud_stamp := ""
var cloud_note := "" # hasil simpan cloud terakhir, untuk ditampilkan saja

var player_name := "Warga Baru"
var gender := "Laki-laki"
var cash := 250000
var bank := 0
var energy := 100
var hunger := 90
var thirst := 90
var health := 100
var mood := 75
var level := 1
var xp := 0
var reputation := 0
var day := 1
var hour := 7
var minute := 0
var job_id := "none"
var job_title := "Belum bekerja"
var home_id := "family_house"
var owned_properties: Array[String] = []
var vehicles: Array[String] = []
var inventory: Dictionary = {}
var businesses: Array[Dictionary] = []
var business_stock: Dictionary = {}
var world_flags: Dictionary = {}
var stats: Dictionary = {}
var position := Vector2.INF
var save_path := SAVE_PATH

func _init() -> void:
	reset()

func reset() -> void:
	player_name = "Warga Baru"
	gender = "Laki-laki"
	cash = 250000
	bank = 0
	energy = 100
	hunger = 90
	thirst = 90
	health = 100
	mood = 75
	level = 1
	xp = 0
	reputation = 0
	day = 1
	hour = 7
	minute = 0
	job_id = "none"
	job_title = "Belum bekerja"
	home_id = "family_house"
	owned_properties = []
	vehicles = []
	inventory = {"Nasi Goreng": 1, "Air Mineral": 2}
	businesses = []
	business_stock = {}
	world_flags = {}
	stats = {}
	position = Vector2.INF
	cloud_stamp = ""
	cloud_note = ""

func to_dict() -> Dictionary:
	var d := {
		"schemaVersion": 3, "playerName": player_name, "gender": gender,
		"cash": cash, "bank": bank, "energy": energy, "hunger": hunger,
		"thirst": thirst, "health": health, "level": level, "xp": xp,
		"reputation": reputation, "day": day, "hour": hour, "minute": minute,
		"mood": mood,
		"jobId": job_id, "jobTitle": job_title, "homeId": home_id,
		"ownedProperties": owned_properties, "vehicles": vehicles,
		"inventory": inventory, "businesses": businesses,
		"businessStock": business_stock, "worldFlags": world_flags,
		"stats": stats, "cloudStamp": cloud_stamp
	}
	if position.is_finite():
		d["position"] = [position.x, position.y]
	return d

func from_dict(d: Dictionary) -> void:
	reset()
	player_name = str(d.get("playerName", player_name))
	gender = str(d.get("gender", gender))
	cash = maxi(0, int(d.get("cash", cash)))
	bank = maxi(0, int(d.get("bank", bank)))
	energy = clampi(int(d.get("energy", energy)), 0, 100)
	hunger = clampi(int(d.get("hunger", hunger)), 0, 100)
	thirst = clampi(int(d.get("thirst", thirst)), 0, 100)
	health = clampi(int(d.get("health", health)), 1, 100)
	mood = clampi(int(d.get("mood", mood)), 0, 100)
	level = maxi(1, int(d.get("level", level)))
	xp = maxi(0, int(d.get("xp", xp)))
	reputation = maxi(0, int(d.get("reputation", reputation)))
	day = maxi(1, int(d.get("day", day)))
	hour = clampi(int(d.get("hour", hour)), 0, 23)
	minute = clampi(int(d.get("minute", minute)), 0, 59)
	job_id = str(d.get("jobId", job_id))
	job_title = str(d.get("jobTitle", job_title))
	home_id = str(d.get("homeId", home_id))
	cloud_stamp = str(d.get("cloudStamp", ""))
	for value in _array(d.get("ownedProperties")):
		owned_properties.append(str(value))
	for value in _array(d.get("vehicles")):
		vehicles.append(str(value))
	# JSON hanya mengenal Array biasa, jadi isi array bertipe satu per satu.
	for value in _array(d.get("businesses")):
		if value is Dictionary:
			businesses.append(value)
	inventory = {}
	var saved_items := _dict(d.get("inventory"))
	for key in saved_items:
		var item := str(LEGACY_ITEMS.get(key, key))
		add_item(item, int(saved_items[key]))
	var saved_stock := _dict(d.get("businessStock"))
	for key in saved_stock:
		business_stock[str(key)] = int(saved_stock[key])
	world_flags = _dict(d.get("worldFlags")).duplicate(true)
	var saved_stats := _dict(d.get("stats"))
	for key in saved_stats:
		stats[str(key)] = int(saved_stats[key])
	var pos := _array(d.get("position"))
	if pos.size() == 2:
		position = Vector2(float(pos[0]), float(pos[1]))
	changed.emit()

func _array(value: Variant) -> Array:
	return value if value is Array else []

func _dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}

func has_save() -> bool:
	return FileAccess.file_exists(save_path) or FileAccess.file_exists(save_path + ".bak")

func save_local() -> bool:
	# Tulis ke file sementara dulu; save lama yang masih sehat menjadi cadangan.
	var draft := save_path + ".new"
	var f := FileAccess.open(draft, FileAccess.WRITE)
	if f == null:
		return false
	var stored := f.store_string(JSON.stringify(to_dict()))
	f.close()
	if not stored:
		return false
	if not _read(save_path).is_empty():
		DirAccess.rename_absolute(save_path, save_path + ".bak")
	return DirAccess.rename_absolute(draft, save_path) == OK

func read_local() -> Dictionary:
	var data := _read(save_path)
	return data if not data.is_empty() else _read(save_path + ".bak")

func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	return _dict(parsed)

func load_local() -> bool:
	var data := read_local()
	if data.is_empty():
		return false
	from_dict(data)
	return true

# --- Cadangan permainan sebelumnya ------------------------------------------
# Terpisah dari ".bak", karena ".bak" ikut tertimpa pada simpan otomatis berikutnya.

func read_archive() -> Dictionary:
	return _read(save_path + ".lama")

# Dipanggil sebelum permainan di perangkat diganti. false = cadangan gagal ditulis.
func archive_save() -> bool:
	return not will_archive() or _write(save_path + ".lama", read_local())

# Permainan yang baru dimulai tidak boleh menggusur cadangan yang lebih berharga.
func will_archive() -> bool:
	var data := read_local()
	return not data.is_empty() and (int(data.get("day", 1)) > 1 or read_archive().is_empty())

# Menukar permainan sekarang dengan cadangan, jadi keduanya tetap ada.
func restore_archive() -> bool:
	var old := read_archive()
	if old.is_empty():
		return false
	var current := read_local()
	from_dict(old)
	if not save_local():
		return false
	if current.is_empty():
		DirAccess.remove_absolute(save_path + ".lama")
		return true
	return _write(save_path + ".lama", current)

func _write(path: String, data: Dictionary) -> bool:
	var f := FileAccess.open(path + ".new", FileAccess.WRITE)
	if f == null:
		return false
	var stored := f.store_string(JSON.stringify(data))
	f.close()
	return stored and DirAccess.rename_absolute(path + ".new", path) == OK

# --- Ingat login ---------------------------------------------------------------
# Di berkas sendiri, supaya tanda login tidak pernah ikut terunggah bersama save.

func save_login() -> void:
	_write(save_path + ".login", {"uid": uid, "email": email, "refreshToken": refresh_token})

func load_login() -> void:
	var data := _read(save_path + ".login")
	if str(data.get("uid", "")).is_empty() or str(data.get("refreshToken", "")).is_empty():
		return
	uid = str(data.uid)
	email = str(data.get("email", ""))
	refresh_token = str(data.refreshToken)

func forget_login() -> void:
	uid = ""
	email = ""
	id_token = ""
	refresh_token = ""
	cloud_note = ""
	if FileAccess.file_exists(save_path + ".login"):
		DirAccess.remove_absolute(save_path + ".login")

# --- Pembantu -------------------------------------------------------------

func total_minutes() -> int:
	return day * 1440 + hour * 60 + minute

func day_name() -> String:
	return DAY_NAMES[(day - 1) % 7]

func item_count(item: String) -> int:
	return int(inventory.get(item, 0))

func add_item(item: String, amount: int) -> void:
	var total := item_count(item) + amount
	if total > 0:
		inventory[item] = total
	else:
		inventory.erase(item)

func use_energy(amount: int) -> void:
	energy = clampi(energy - amount, 0, 100)

func cheer(amount: int) -> void:
	mood = clampi(mood + amount, 0, 100)

func record(stat: String, amount: int = 1) -> void:
	stats[stat] = int(stats.get(stat, 0)) + amount

func stat(id: String) -> int:
	return int(stats.get(id, 0))

func xp_needed() -> int:
	return level * 100

func add_xp(amount: int) -> void:
	xp += amount
	while xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		reputation += 2
		toast.emit("Naik level! Sekarang level %d." % level)

static func money(value: int) -> String:
	var digits := str(absi(value))
	var out := ""
	while digits.length() > 3:
		out = "." + digits.right(3) + out
		digits = digits.left(digits.length() - 3)
	return ("-Rp" if value < 0 else "Rp") + digits + out

## Kota yang ditinggali di simpanan perangkat, untuk latar menu utama.
func saved_city() -> String:
	return str(_dict(read_local().get("worldFlags")).get("kota", KLKota.AWAL))
