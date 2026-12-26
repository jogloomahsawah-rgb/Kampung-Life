extends Node
class_name KLLivestockSystem

const ANIMALS := {
	"chicken": {"name": "Ayam", "icon": "🐔", "price": 75000, "feed": "Pakan Ayam", "product": "Telur", "minutes": 180, "yield": 3},
	"cow": {"name": "Sapi", "icon": "🐄", "price": 2500000, "feed": "Pakan Sapi", "product": "Susu", "minutes": 360, "yield": 6}
}
const BASE_CAPACITY := 4
const PEN_CAPACITY := 8

var state: KLGameState

func setup(s: KLGameState) -> void:
	state = s
	if not state.world_flags.get("livestock") is Array:
		state.world_flags["livestock"] = []

func animals() -> Array:
	return state.world_flags["livestock"]

func capacity() -> int:
	return BASE_CAPACITY + PEN_CAPACITY * KLConstructionSystem.count_built(state, "kandang")

func buy_animal(kind: String) -> String:
	if not ANIMALS.has(kind):
		return "!Jenis hewan tidak tersedia."
	var data: Dictionary = ANIMALS[kind]
	if animals().size() >= capacity():
		return "!Kandang penuh (%d). Bangun Kandang Ternak dulu." % capacity()
	if state.cash < int(data.price):
		return "!Uang kurang. Butuh %s." % KLGameState.money(data.price)
	state.cash -= int(data.price)
	animals().append({"kind": kind, "fed": false, "fed_at": 0})
	state.record("animal")
	return "%s baru masuk kandang!" % data.name

func ready_count() -> int:
	var total := 0
	for animal in animals():
		if _is_ready(animal):
			total += 1
	return total

func hungry_count() -> int:
	var total := 0
	for animal in animals():
		if not animal.get("fed", false):
			total += 1
	return total

func _is_ready(animal: Dictionary) -> bool:
	var data: Dictionary = ANIMALS.get(animal.get("kind", ""), {})
	return not data.is_empty() and bool(animal.get("fed", false)) \
		and state.total_minutes() - int(animal.get("fed_at", 0)) >= int(data.minutes)

func feed_all() -> String:
	var fed := 0
	var missing := ""
	for animal in animals():
		if animal.get("fed", false) or not ANIMALS.has(animal.get("kind", "")):
			continue
		var feed: String = ANIMALS[animal.kind].feed
		if state.item_count(feed) < 1:
			missing = feed
			continue
		state.add_item(feed, -1)
		animal["fed"] = true
		animal["fed_at"] = state.total_minutes()
		fed += 1
	if fed > 0:
		state.record("feed", fed)
		return "%d hewan diberi pakan." % fed
	return "!%s habis. Beli di Pasar Desa." % missing if not missing.is_empty() else "!Semua hewan sudah makan."

func collect() -> String:
	var produced := {}
	for animal in animals():
		if not _is_ready(animal):
			continue
		var data: Dictionary = ANIMALS[animal.kind]
		produced[data.product] = int(produced.get(data.product, 0)) + int(data.yield)
		animal["fed"] = false
	if produced.is_empty():
		return "!Belum ada hasil. Beri pakan lalu tunggu."
	var parts: Array[String] = []
	for product in produced:
		state.add_item(product, produced[product])
		parts.append("%d %s" % [produced[product], product])
	state.record("collect")
	state.add_xp(10)
	return "Hasil ternak: " + ", ".join(parts) + "."
