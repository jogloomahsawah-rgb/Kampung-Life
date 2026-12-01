extends Node
class_name KLGameState

signal changed
signal toast(message: String)

const SAVE_PATH := "user://kampung_life_save.json"

var uid := ""
var email := ""
var id_token := ""
var refresh_token := ""
var player_name := "Warga Baru"
var gender := "Laki-laki"
var cash := 250000
var bank := 0
var energy := 100
var hunger := 90
var thirst := 90
var health := 100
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
var inventory: Dictionary = {"Beras": 2, "Air Mineral": 3, "Pupuk": 0, "Sayur": 0}
var businesses: Array[Dictionary] = []
var business_stock: Dictionary = {}
var world_flags: Dictionary = {}
var last_saved_unix := 0

func to_dict() -> Dictionary:
	return {
		"schemaVersion": 2, "playerName": player_name, "gender": gender,
		"cash": cash, "bank": bank, "energy": energy, "hunger": hunger,
		"thirst": thirst, "health": health, "level": level, "xp": xp,
		"reputation": reputation, "day": day, "hour": hour, "minute": minute,
		"jobId": job_id, "jobTitle": job_title, "homeId": home_id,
		"ownedProperties": owned_properties, "vehicles": vehicles,
		"inventory": inventory, "businesses": businesses,
		"businessStock": business_stock, "worldFlags": world_flags
	}

func from_dict(d: Dictionary) -> void:
	player_name = str(d.get("playerName", player_name))
	gender = str(d.get("gender", gender))
	cash = int(d.get("cash", cash)); bank = int(d.get("bank", bank))
	energy = int(d.get("energy", energy)); hunger = int(d.get("hunger", hunger))
	thirst = int(d.get("thirst", thirst)); health = int(d.get("health", health))
	level = int(d.get("level", level)); xp = int(d.get("xp", xp))
	reputation = int(d.get("reputation", reputation))
	day = int(d.get("day", day)); hour = int(d.get("hour", hour)); minute = int(d.get("minute", minute))
	job_id = str(d.get("jobId", job_id)); job_title = str(d.get("jobTitle", job_title))
	home_id = str(d.get("homeId", home_id))
	owned_properties.assign(d.get("ownedProperties", []))
	vehicles.assign(d.get("vehicles", []))
	inventory = d.get("inventory", inventory)
	businesses = d.get("businesses", businesses)
	business_stock = d.get("businessStock", business_stock)
	world_flags = d.get("worldFlags", world_flags)
	changed.emit()

func save_local() -> bool:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(to_dict()))
	f.close()
	last_saved_unix = int(Time.get_unix_time_from_system())
	return true

func load_local() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		from_dict(parsed)
		return true
	return false

func add_cash(amount: int) -> void:
	cash = maxi(0, cash + amount)
	changed.emit()

func add_xp(amount: int) -> void:
	xp += amount
	while xp >= level * 100:
		xp -= level * 100
		level += 1
		reputation += 2
		toast.emit("Naik level! Sekarang level %d." % level)
	changed.emit()
