extends Node3D
class_name KLInterior

# Ruang dalam bangunan. Tiap perabot punya titik berdiri, pose, durasi, dan hasil,
# sehingga karakter selalu berada di posisi yang masuk akal terhadap bendanya.
const ORIGIN := Vector3(0, 0, 300) # jauh dari desa, tidak ikut tergambar
const RADIUS := 0.26
const REACH := 0.95

# size = tapak padat, stand = titik berdiri, anchor = posisi saat pose, face = arah hadap terhadap benda (derajat)
const KINDS := {
	"bed": {"size": Vector2(1.3, 2.2), "stand": Vector2(1.05, 0.3), "anchor": Vector3(0, 0.62, 0.95), "face": 0, "pose": "sleep", "time": 1.8, "icon": "🛏", "label": "Berbaring", "action": "sleep"},
	"chair": {"size": Vector2(0.55, 0.55), "stand": Vector2(0.72, 0), "anchor": Vector3(0, 0, 0.02), "face": 0, "pose": "sit", "time": 1.6, "icon": "🪑", "label": "Duduk", "action": "sit"},
	"sofa": {"size": Vector2(2.0, 0.9), "stand": Vector2(0, 0.85), "anchor": Vector3(0.35, 0, 0.1), "face": 0, "pose": "sit", "time": 1.8, "icon": "🛋", "label": "Santai di sofa", "action": "relax"},
	"bench": {"size": Vector2(1.8, 0.55), "stand": Vector2(0, 0.7), "anchor": Vector3(0.3, 0, 0.02), "face": 0, "pose": "sit", "time": 1.6, "icon": "🪑", "label": "Duduk", "action": "sit"},
	"mat": {"size": Vector2.ZERO, "stand": Vector2(0, 0.3), "anchor": Vector3(0, 0, 0), "face": 180, "pose": "kneel", "time": 2.4, "icon": "🤲", "label": "Berdoa", "action": "pray"},
	"stove": {"size": Vector2(1.5, 0.65), "stand": Vector2(0, 0.72), "face": 180, "pose": "", "time": 0.0, "icon": "🍳", "label": "Memasak", "action": "cook"},
	"wardrobe": {"size": Vector2(1.3, 0.6), "stand": Vector2(0, 0.7), "face": 180, "pose": "work", "time": 0.7, "icon": "👕", "label": "Ganti pakaian", "action": "wardrobe"},
	"chest": {"size": Vector2(1.1, 0.6), "stand": Vector2(0, 0.7), "face": 180, "pose": "work", "time": 0.7, "icon": "📦", "label": "Buka lemari", "action": "storage"},
	"fridge": {"size": Vector2(0.8, 0.7), "stand": Vector2(0, 0.78), "face": 180, "pose": "work", "time": 0.7, "icon": "🧊", "label": "Buka kulkas", "action": "storage"},
	"tv": {"size": Vector2(1.4, 0.5), "stand": Vector2(0, 1.0), "face": 180, "pose": "idle", "time": 1.8, "icon": "📺", "label": "Nonton TV", "action": "tv"},
	"desk": {"size": Vector2(1.4, 0.7), "stand": Vector2(0, 0.76), "face": 180, "pose": "work", "time": 0.9, "icon": "📋", "label": "Urus rumah", "action": "manage"},
	"computer": {"size": Vector2(1.4, 0.7), "stand": Vector2(0, 0.76), "face": 180, "pose": "work", "time": 0.9, "icon": "💻", "label": "Pakai komputer", "action": "computer"},
	"books": {"size": Vector2(1.5, 0.45), "stand": Vector2(0, 0.68), "face": 180, "pose": "work", "time": 2.0, "icon": "📖", "label": "Baca buku", "action": "read"},
	"counter": {"size": Vector2(2.4, 0.7), "stand": Vector2(0, 0.8), "face": 180, "pose": "", "time": 0.0, "icon": "💬", "label": "Bicara", "action": "service"},
	"rack": {"size": Vector2(1.8, 0.5), "stand": Vector2(0, 0.7), "face": 180, "pose": "work", "time": 0.8, "icon": "📦", "label": "Atur rak", "action": "service"},
	"table": {"size": Vector2(1.2, 0.8)}, "machine": {"size": Vector2(1.8, 1.3)}, "plant": {"size": Vector2(0.5, 0.5)},
	"fan": {"size": Vector2(0.4, 0.4)}, "sacks": {"size": Vector2(1.3, 0.9)}, "board": {"size": Vector2(2.6, 0.12)}, "rug": {"size": Vector2.ZERO}
}

# items: [jenis, x, z, putaran]; guests: tempat warga berada [x, z, putaran, pose]
const ROOMS := {
	"Rumah": {"size": Vector2(9.0, 7.0), "floor": "#d9b27c", "wall": "#f0dfba", "items": [], "guests": []},
	"Warung Makan": {"size": Vector2(9.0, 7.0), "floor": "#d8b487", "wall": "#f2d3a8", "items": [
		["counter", -2.2, -2.2, 0], ["stove", 1.2, -3.1, 0], ["fridge", 3.2, -3.0, 0],
		["table", -2.4, 0.9, 0], ["chair", -2.4, 0.1, 0], ["chair", -2.4, 1.7, 180], ["table", 1.9, 0.6, 0], ["chair", 1.9, -0.2, 0], ["chair", 1.9, 1.4, 180], ["plant", 4.1, 3.0, 0]],
		"guests": [[-2.4, 1.7, 180, "sit"], [1.9, 1.4, 180, "sit"], [1.9, -0.2, 0, "sit"], [-2.4, 0.1, 0, "sit"], [3.6, 1.0, -90, ""]]},
	"Balai Desa": {"size": Vector2(9.0, 7.0), "floor": "#cfc4a8", "wall": "#f1ead2", "items": [
		["counter", -1.8, -1.9, 0], ["computer", 2.4, -2.9, 0], ["books", 4.2, -0.2, -90], ["bench", -3.0, 1.7, 0], ["bench", 1.0, 1.7, 0], ["plant", -4.1, 3.0, 0], ["rug", 0.0, 0.4, 0]],
		"guests": [[-2.7, 1.7, 0, "sit"], [1.3, 1.7, 0, "sit"], [3.4, 1.6, -90, ""]]},
	"Agen Ekspedisi": {"size": Vector2(8.0, 6.5), "floor": "#c6bfae", "wall": "#f3c98b", "items": [
		["counter", -1.2, -1.8, 0], ["sacks", 2.8, -2.5, 0], ["sacks", 2.9, -1.1, 0], ["bench", -2.2, 1.6, 0], ["board", 0.8, -3.15, 0]],
		"guests": [[-1.9, 1.6, 0, "sit"], [1.4, 0.6, -90, "work"]]},
	"Penggilingan": {"size": Vector2(9.0, 7.0), "floor": "#bfae8d", "wall": "#d9c39a", "items": [
		["machine", 2.6, -2.0, 0], ["counter", -2.0, -1.9, 0], ["sacks", 3.6, 0.6, 0], ["sacks", -3.6, 1.6, 0], ["bench", 0.0, 1.6, 0]],
		"guests": [[2.6, -0.8, 180, "work"], [0.3, 1.6, 0, "sit"]]},
	"Masjid": {"size": Vector2(9.0, 8.0), "floor": "#4f9a78", "wall": "#f4f1e4", "items": [
		["mat", -3.0, -1.2, 0], ["mat", -1.6, -1.2, 0], ["mat", 0.0, -1.2, 0], ["mat", 1.6, -1.2, 0], ["mat", -1.6, 0.6, 0], ["mat", 0.0, 0.6, 0],
		["counter", 2.9, 0.6, -90], ["books", -3.4, -3.6, 0]],
		"guests": [[-3.0, -1.2, 180, "kneel"], [1.6, -1.2, 180, "kneel"], [-1.6, 0.6, 180, "kneel"], [-3.2, 1.8, 90, ""]]},
	"Sekolah": {"size": Vector2(10.0, 7.5), "floor": "#d6b98d", "wall": "#dfe9ee", "items": [
		["board", -1.0, -3.6, 0], ["counter", 3.0, -1.9, 0], ["books", 4.7, 1.2, -90],
		["table", -3.4, -0.9, 0], ["chair", -3.4, -0.1, 180], ["table", -1.0, -0.9, 0], ["chair", -1.0, -0.1, 180], ["table", -3.4, 1.4, 0], ["chair", -3.4, 2.2, 180], ["table", -1.0, 1.4, 0], ["chair", -1.0, 2.2, 180]],
		"guests": [[-3.4, -0.1, 180, "sit"], [-1.0, 2.2, 180, "sit"], [-1.0, -2.6, 0, "work"]]},
	"Warungku": {"size": Vector2(9.0, 7.0), "floor": "#d3b78b", "wall": "#f6e3b4", "items": [
		["rack", -3.0, -3.1, 0], ["rack", -0.9, -3.1, 0], ["rack", 1.2, -3.1, 0], ["counter", 2.6, 0.4, 90], ["fridge", 3.7, -3.0, 0], ["sacks", -3.6, 1.9, 0]], "guests": []}
}

var place := ""
var size := Vector2.ZERO
var spots: Array[Dictionary] = []
var blocks: Array[Rect2] = []
var _kit: KLMeshKit
var _guests: Array[Dictionary] = []
var _customers: Array[Dictionary] = []
var _next_customer := 4.0
var _business: KLBusinessSystem

static func enterable(where: String) -> bool:
	return ROOMS.has(where)

static func items_for(where: String, state: KLGameState) -> Array:
	if where != "Rumah":
		return ROOMS[where].items
	# Rumah: perabot yang dibeli benar-benar muncul.
	var owned: Array = state.world_flags.get("furniture", []) if state != null else []
	var items := [["bed", -3.6, -2.1, 0], ["wardrobe", -1.7, -3.1, 0], ["chest", -0.2, -3.1, 0], ["stove", 1.6, -3.1, 0],
		["table", 2.6, -0.6, 0], ["chair", 2.6, -1.4, 0], ["chair", 2.6, 0.2, 180], ["desk", -4.05, 1.3, 90]]
	if "fridge" in owned: items.append(["fridge", 3.3, -3.0, 0])
	if "sofa" in owned: items.append(["sofa", -0.7, 1.9, 180])
	if "tv" in owned: items.append(["tv", -0.7, -0.6, 0])
	if "fan" in owned: items.append(["fan", -2.4, -0.5, 0])
	if owned.size() >= 2: items.append(["rug", -0.7, 0.8, 0])
	return items

func build(where: String, state: KLGameState, business: KLBusinessSystem) -> void:
	place = where
	position = ORIGIN
	_business = business
	var room: Dictionary = ROOMS[where]
	size = room.size
	_kit = KLMeshKit.new()
	_shell(Color(room.floor), Color(room.wall))
	for item in items_for(where, state):
		_place(item[0], Vector2(item[1], item[2]), float(item[3]), state)
	_kit.commit(self)
	spots.append({"stand": door(), "icon": "🚪", "label": "Keluar", "action": "exit", "pose": "", "time": 0.0})
	if KLVillage3DView.KEEPERS.has(where):
		var look: Array = KLVillage3DView.KEEPERS[where]
		for item in room.items:
			if item[0] == "counter":
				var keeper := KLCharacter.new().build(Color(look[0]), Color(look[1]), look[2])
				var at := Vector2(item[1], item[2]) + _turn(Vector2(0, -0.75), item[3])
				keeper.position = Vector3(at.x, 0, at.y)
				keeper.rotation.y = deg_to_rad(item[3])
				add_child(keeper)

func door() -> Vector2:
	return Vector2(0.4, size.y * 0.5 - 0.35)

static func _turn(p: Vector2, degrees: float) -> Vector2:
	return p.rotated(-deg_to_rad(degrees))

func _place(kind: String, at: Vector2, degrees: float, state: KLGameState) -> void:
	var data: Dictionary = KINDS[kind]
	var foot: Vector2 = data.size
	if absf(sin(deg_to_rad(degrees))) > 0.5:
		foot = Vector2(foot.y, foot.x)
	if foot != Vector2.ZERO:
		blocks.append(Rect2(at - foot * 0.5, foot))
	_draw_item(kind, at, degrees, state)
	if not data.has("action"):
		return
	var spot := data.duplicate()
	spot.kind = kind
	spot.stand = at + _turn(data.stand, degrees)
	spot.yaw = deg_to_rad(degrees + float(data.face))
	if data.has("anchor"):
		var a: Vector3 = data.anchor
		var flat := at + _turn(Vector2(a.x, a.z), degrees)
		spot.anchor = Vector3(flat.x, a.y, flat.y)
	else:
		spot.anchor = Vector3(spot.stand.x, 0, spot.stand.y)
	if kind == "counter":
		if place == "Warungku":
			spot.icon = "💰"
			spot.label = "Buka pembukuan"
		else:
			spot.label = "Bicara dengan %s" % KLMenuPanel.KEEPERS[place][0]
	elif kind == "chair" and place == "Warung Makan":
		spot.label = "Duduk & makan"
		spot.action = "eat"
	elif kind in ["stove", "fridge"] and place != "Rumah":
		return
	spots.append(spot)

func walkable(p: Vector2) -> bool:
	if absf(p.x) > size.x * 0.5 - RADIUS or absf(p.y) > size.y * 0.5 - RADIUS:
		return false
	for block in blocks:
		if block.grow(RADIUS).has_point(p):
			return false
	return true

func slide(from: Vector2, motion: Vector2) -> Vector2:
	for step in [motion, Vector2(motion.x, 0), Vector2(0, motion.y)]:
		if step != Vector2.ZERO and walkable(from + step):
			return from + step
	return from

func nearest(p: Vector2) -> Dictionary:
	var best := {}
	var distance := REACH
	for spot in spots:
		var d := p.distance_to(spot.stand)
		if d < distance and not _taken(spot):
			distance = d
			best = spot
	return best

# Kursi atau sajadah yang sedang dipakai warga tidak bisa dipakai bersama.
func _taken(spot: Dictionary) -> bool:
	if not spot.get("pose", "") in ["sit", "kneel"]:
		return false
	for guest in _guests:
		if guest.actor.position.distance_to(spot.anchor) < 0.5:
			return true
	return false

func spot_for(action: String) -> Dictionary:
	for spot in spots:
		if spot.action == action:
			return spot
	return {}

# Warga yang menurut jadwalnya sedang berada di bangunan ini ikut terlihat dan bisa disapa.
func show_guests(people: Array) -> void:
	var names := people.map(func(p): return p.data.name)
	if _guests.map(func(g): return g.name) == names:
		for i in _guests.size():
			_guests[i].actor.set_caption(("%s %s" % [people[i].get("sign", ""), names[i]]).strip_edges())
		return
	for guest in _guests:
		guest.actor.queue_free()
		spots.erase(guest.spot)
	_guests.clear()
	var places: Array = ROOMS[place].guests
	for i in mini(people.size(), places.size()):
		var data: Dictionary = people[i].data
		var at := Vector2(places[i][0], places[i][1])
		var actor := KLCharacter.new().build(Color(data.shirt), Color(data.pants), data.female, data.hat)
		add_child(actor)
		actor.position = Vector3(at.x, 0, at.y)
		actor.rotation.y = deg_to_rad(places[i][2])
		actor.set_pose(places[i][3])
		actor.set_caption(data.name)
		var stand := at
		for radius in [0.8, 1.1, 1.4]:
			for step in 8:
				var p: Vector2 = at + Vector2.from_angle(step * PI / 4.0 + 0.3) * radius
				if stand == at and walkable(p):
					stand = p
		var spot := {"stand": stand, "icon": "💬", "label": "Sapa " + data.name, "action": "talk", "who": data.name, "pose": "", "time": 0.0}
		# Didahulukan daripada kursi yang sedang ia duduki.
		spots.push_front(spot)
		_guests.append({"name": data.name, "actor": actor, "spot": spot})

# --- Pelanggan di warung sendiri: datang, pilih barang, bayar di kasir, pulang ------

func _process(delta: float) -> void:
	if place != "Warungku" or _business == null:
		return
	_next_customer -= delta
	if _next_customer <= 0.0:
		# Rata-rata sama dengan hitungan per jam, dengan sedikit bonus karena pemain menjaga sendiri.
		_next_customer = 60.0 / (3.3 * _business.customer_multiplier()) * randf_range(0.7, 1.3)
		if _customers.size() < 3 and _business.can_sell():
			_spawn_customer()
	for customer in _customers.duplicate():
		_step_customer(customer, delta)

func _spawn_customer() -> void:
	var data: Dictionary = KLVillagers.PEOPLE.pick_random()
	var actor := KLCharacter.new().build(Color(data.shirt), Color(data.pants), data.female, data.hat)
	add_child(actor)
	actor.position = Vector3(door().x, 0, door().y)
	var rack: float = [-3.0, -0.9, 1.2].pick_random()
	_customers.append({"actor": actor, "wait": 0.0, "step": 0,
		"path": [Vector2(rack, 0.6), Vector2(rack, -2.35), Vector2(rack, 0.4), Vector2(1.75, 0.4), Vector2(0.6, 1.6), door()]})

func _step_customer(customer: Dictionary, delta: float) -> void:
	var actor: KLCharacter = customer.actor
	if customer.wait > 0.0:
		customer.wait -= delta
		if customer.wait <= 0.0:
			actor.set_pose("")
		return
	var goal: Vector2 = customer.path[customer.step]
	var way := goal - Vector2(actor.position.x, actor.position.z)
	if way.length() > 0.08:
		var move := way.limit_length(2.0 * delta)
		actor.moving = true
		actor.position += Vector3(move.x, 0, move.y)
		actor.rotation.y = lerp_angle(actor.rotation.y, atan2(way.x, way.y), 0.2)
		return
	actor.moving = false
	if customer.step == 1:
		actor.rotation.y = PI
		actor.set_pose("work")
		customer.wait = 1.4
	elif customer.step == 3:
		actor.rotation.y = PI * 0.5
		actor.set_pose("work")
		customer.wait = 1.0
		var paid := _business.serve_one()
		if paid > 0:
			actor.set_caption("+" + KLGameState.money(paid), KLUi.GOLD)
			KLSfx.play("coin")
	customer.step += 1
	if customer.step >= customer.path.size():
		_customers.erase(customer)
		actor.queue_free()

# --- Bentuk ----------------------------------------------------------------------

func _shell(floor_color: Color, wall: Color) -> void:
	var w := size.x
	var d := size.y
	_kit.box(Vector3(0, -0.12, 0), Vector3(w + 0.3, 0.24, d + 0.3), floor_color.lightened(0.25), Vector3.ZERO, "wood" if place != "Masjid" else "wall")
	for wall_part in [[Vector3(0, 1.3, -d * 0.5 - 0.1), Vector3(w + 0.4, 2.6, 0.2)], [Vector3(-w * 0.5 - 0.1, 1.3, 0), Vector3(0.2, 2.6, d + 0.2)]]:
		_kit.box(wall_part[0], wall_part[1], wall, Vector3.ZERO, "wall")
	_kit.box(Vector3(0, 0.1, -d * 0.5 + 0.02), Vector3(w, 0.2, 0.05), KLVillageBuilder.WOOD)
	_kit.box(Vector3(-w * 0.5 + 0.02, 0.1, 0), Vector3(0.05, 0.2, d), KLVillageBuilder.WOOD)
	# Dinding depan hanya pembatas rendah agar isi ruangan terlihat; ada celah untuk pintu.
	_kit.box(Vector3(w * 0.5 + 0.08, 0.1, 0), Vector3(0.16, 0.35, d + 0.3), wall.darkened(0.1))
	var gap := door().x
	_kit.box(Vector3((-w * 0.5 + gap - 0.7) * 0.5, 0.1, d * 0.5 + 0.08), Vector3(gap - 0.7 + w * 0.5, 0.35, 0.16), wall.darkened(0.1))
	_kit.box(Vector3((w * 0.5 + gap + 0.7) * 0.5, 0.1, d * 0.5 + 0.08), Vector3(w * 0.5 - gap - 0.7, 0.35, 0.16), wall.darkened(0.1))
	_kit.box(Vector3(gap, 0.02, d * 0.5 - 0.35), Vector3(1.3, 0.03, 0.6), Color("#b5472f"))
	for x in [-w * 0.27, w * 0.27]:
		KLVillageBuilder.window(_kit, Vector3(x, 1.75, -d * 0.5 + 0.02))

func _draw_item(kind: String, at: Vector2, degrees: float, state: KLGameState) -> void:
	var k := _kit
	var wood := Color("#a9764a")
	var dark := Color("#6f4a30")
	var b := Basis(Vector3.UP, deg_to_rad(degrees))
	var rot := Vector3(0, degrees, 0)
	var part := func(p: Vector3, s: Vector3, c: Color, on := "solid") -> void:
		k.box(Vector3(at.x, 0, at.y) + b * p, s, c, rot, on)
	var ball := func(p: Vector3, r: float, c: Color) -> void:
		k.ball(Vector3(at.x, 0, at.y) + b * p, r, c)
	match kind:
		"bed":
			var soft: bool = state != null and "bed" in state.world_flags.get("furniture", [])
			part.call(Vector3(0, 0.2, 0), Vector3(1.3, 0.3, 2.2), wood, "wood")
			part.call(Vector3(0, 0.44, 0), Vector3(1.2, 0.24 if soft else 0.14, 2.1), Color("#fdf6e6"))
			part.call(Vector3(0, 0.5, 0.45), Vector3(1.24, 0.18, 1.15), Color("#4f83b5") if soft else Color("#b9674e"))
			part.call(Vector3(0, 0.6, -0.8), Vector3(0.8, 0.14, 0.4), Color.WHITE)
			part.call(Vector3(0, 0.55, -1.07), Vector3(1.3, 1.0, 0.08), dark, "wood")
		"chair":
			part.call(Vector3(0, 0.44, 0), Vector3(0.5, 0.07, 0.5), wood)
			part.call(Vector3(0, 0.78, -0.23), Vector3(0.5, 0.62, 0.06), wood)
			for x in [-0.2, 0.2]:
				for z in [-0.2, 0.2]:
					part.call(Vector3(x, 0.21, z), Vector3(0.06, 0.42, 0.06), dark)
		"sofa", "bench":
			var w := 2.0 if kind == "sofa" else 1.8
			var c := Color("#3f8f86") if kind == "sofa" else wood
			part.call(Vector3(0, 0.3, 0), Vector3(w, 0.3 if kind == "sofa" else 0.1, 0.8 if kind == "sofa" else 0.5), c)
			part.call(Vector3(0, 0.42, 0.05), Vector3(w - 0.3, 0.1, 0.6 if kind == "sofa" else 0.4), c.lightened(0.12))
			part.call(Vector3(0, 0.66, -0.36 if kind == "sofa" else -0.24), Vector3(w, 0.6, 0.18 if kind == "sofa" else 0.06), c)
			for x in [-w * 0.5 + 0.1, w * 0.5 - 0.1]:
				part.call(Vector3(x, 0.32, 0), Vector3(0.2 if kind == "sofa" else 0.07, 0.6, 0.8 if kind == "sofa" else 0.45), c.darkened(0.12))
		"table", "desk", "computer":
			var w := 1.2 if kind == "table" else 1.4
			part.call(Vector3(0, 0.74, 0), Vector3(w, 0.07, 0.75), wood, "wood")
			for x in [-w * 0.5 + 0.08, w * 0.5 - 0.08]:
				for z in [-0.3, 0.3]:
					part.call(Vector3(x, 0.36, z), Vector3(0.08, 0.72, 0.08), dark)
			if kind == "computer":
				part.call(Vector3(0, 1.08, -0.15), Vector3(0.7, 0.45, 0.06), Color("#22282e"))
				part.call(Vector3(0, 1.08, -0.115), Vector3(0.62, 0.37, 0.02), Color("#6fb7d8"), "window")
				part.call(Vector3(0, 0.8, 0.16), Vector3(0.5, 0.03, 0.17), Color("#e4e4de"))
			elif kind == "desk":
				part.call(Vector3(-0.3, 0.79, 0), Vector3(0.34, 0.03, 0.44), Color.WHITE)
				ball.call(Vector3(0.45, 0.86, -0.1), 0.1, Color("#e98b3f"))
			else:
				ball.call(Vector3(0.1, 0.84, 0), 0.1, Color("#e8573f"))
				ball.call(Vector3(-0.1, 0.84, 0.07), 0.1, Color("#f2b13a"))
		"stove":
			part.call(Vector3(0, 0.42, 0), Vector3(1.5, 0.84, 0.62), Color("#e9dcc0"))
			part.call(Vector3(0, 0.87, 0), Vector3(1.54, 0.06, 0.66), Color("#8b8f94"))
			for x in [-0.4, 0.4]:
				k.pole(Vector3(at.x, 0, at.y) + b * Vector3(x, 0.97, 0), 0.21, 0.16, Color("#3a3d42"))
			part.call(Vector3(0, 1.85, -0.12), Vector3(1.5, 0.5, 0.35), wood, "wood")
		"wardrobe", "chest":
			var h := 2.0 if kind == "wardrobe" else 1.15
			var w := 1.3 if kind == "wardrobe" else 1.1
			part.call(Vector3(0, h * 0.5, 0), Vector3(w, h, 0.58), wood if kind == "wardrobe" else Color("#8f9f6a"), "wood")
			part.call(Vector3(0, h * 0.5, 0.3), Vector3(0.03, h - 0.15, 0.03), dark)
			for x in [-0.12, 0.12]:
				ball.call(Vector3(x, h * 0.5, 0.33), 0.04, Color("#e0c060"))
		"fridge":
			part.call(Vector3(0, 0.95, 0), Vector3(0.78, 1.9, 0.66), Color("#dfe9ec"))
			part.call(Vector3(0, 1.25, 0.34), Vector3(0.76, 0.03, 0.03), Color("#9fb0b5"))
			part.call(Vector3(-0.28, 1.0, 0.37), Vector3(0.05, 0.36, 0.05), Color("#8a979c"))
		"tv":
			part.call(Vector3(0, 0.25, 0), Vector3(1.4, 0.5, 0.45), dark, "wood")
			part.call(Vector3(0, 0.95, 0), Vector3(1.25, 0.75, 0.08), Color("#1d2125"))
			part.call(Vector3(0, 0.95, 0.045), Vector3(1.15, 0.65, 0.02), Color("#7cc0dc"), "window")
		"books", "rack":
			var w := 1.5 if kind == "books" else 1.8
			part.call(Vector3(0, 0.95, -0.17), Vector3(w, 1.9, 0.06), dark, "wood")
			for y in [0.15, 0.65, 1.15, 1.65]:
				part.call(Vector3(0, y, 0), Vector3(w, 0.05, 0.42), wood)
				for i in int(w / 0.2):
					var c: Color = [Color("#c94d3b"), Color("#4f83b5"), Color("#f2b13a"), Color("#5f9c4c"), Color("#efe3c8")][(i + int(y * 4)) % 5]
					part.call(Vector3(-w * 0.5 + 0.14 + i * 0.2, y + 0.17, 0.02), Vector3(0.1 if kind == "books" else 0.15, 0.3, 0.26), c)
		"counter":
			part.call(Vector3(0, 0.48, 0), Vector3(2.4, 0.96, 0.6), wood, "wood")
			part.call(Vector3(0, 1.0, 0), Vector3(2.5, 0.08, 0.72), Color("#f1e4c6"))
			if place in ["Masjid", "Sekolah"]:
				part.call(Vector3(0, 1.06, 0), Vector3(0.4, 0.05, 0.3), Color("#4f83b5"))
				return
			part.call(Vector3(-0.8, 1.18, 0), Vector3(0.4, 0.3, 0.32), Color("#3b4650"))
			part.call(Vector3(-0.8, 1.36, -0.05), Vector3(0.34, 0.16, 0.05), Color("#8fd4a0"), "window")
		"mat", "rug":
			var s := Vector3(0.8, 0.03, 1.3) if kind == "mat" else Vector3(3.0, 0.02, 1.8)
			part.call(Vector3(0, 0.015, 0), s, Color("#b5473f"))
			part.call(Vector3(0, 0.03, 0), s * Vector3(0.8, 1, 0.85), Color("#e7c98a"))
		"machine":
			part.call(Vector3(0, 0.6, 0), Vector3(1.7, 1.2, 1.1), Color("#4f7f9a"))
			k.add("cone", Vector3(at.x, 1.6, at.y), Vector3(0.7, 0.9, 0.7), Color("#8fa9b5"), Vector3(180, 0, 0))
			part.call(Vector3(0.95, 0.5, 0.2), Vector3(0.4, 0.15, 0.4), Color("#c5ccd0"))
		"sacks":
			for i in 5:
				k.add("sphere", Vector3(at.x - 0.4 + (i % 3) * 0.4, 0.25 + (i / 3) * 0.36, at.y + (i % 2) * 0.25 - 0.1), Vector3(0.3, 0.26, 0.24), Color("#e3d3ab"))
		"plant":
			k.pole(Vector3(at.x, 0.2, at.y), 0.2, 0.4, Color("#b5674a"))
			for i in 5:
				k.add("blob", Vector3(at.x + cos(i * 1.3) * 0.18, 0.7 + (i % 2) * 0.22, at.y + sin(i * 1.3) * 0.18), Vector3(0.2, 0.28, 0.2), [Color("#4f8a3c"), Color("#6ba34a"), Color("#3f7434")][i % 3], Vector3.ZERO, "leaf")
		"fan":
			k.pole(Vector3(at.x, 0.5, at.y), 0.04, 1.0, Color("#8a979c"))
			k.pole(Vector3(at.x, 1.15, at.y), 0.28, 0.1, Color("#cfe0e6"), Vector3(90, 0, 0))
		"board":
			part.call(Vector3(0, 1.45, 0), Vector3(2.6, 1.15, 0.08), wood)
			part.call(Vector3(0, 1.45, 0.05), Vector3(2.4, 0.98, 0.03), Color("#2f5d4a"))
