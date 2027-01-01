extends Node3D
class_name KLVillagers

# Kehidupan warga: rumah, pekerjaan, jadwal harian, dan lalu lintas jalan desa.
const PEOPLE := [
	{"name": "Andi", "job": "Kurir", "home": 0, "work": "Agen Ekspedisi", "fun": "Lapangan", "shirt": "#3f7fb5", "pants": "#39424d", "female": false, "hat": false, "lines": ["Paket desa lagi banyak. Kurir makin dicari!", "Naik sepeda bikin antar paket jauh lebih cepat."]},
	{"name": "Bu Tini", "job": "Pedagang pasar", "home": 1, "work": "Pasar Desa", "fun": "Masjid", "shirt": "#c45f8a", "pants": "#6d4b7d", "female": true, "hat": false, "lines": ["Jangan lupa sarapan, Nak. Lapar bikin badan sakit.", "Sayur dari kebun sendiri paling segar."]},
	{"name": "Pak Karto", "job": "Petani", "home": 2, "work": "Sawah", "fun": "Embung", "shirt": "#7d9a55", "pants": "#5a4a38", "female": false, "hat": true, "lines": ["Padi yang disiram dan dipupuk hasilnya dua kali lipat.", "Kalau hujan, sawah tersiram sendiri. Rezeki!"]},
	{"name": "Mbak Dewi", "job": "Juru masak", "home": 0, "work": "Warung Makan", "fun": "Pasar Desa", "shirt": "#e08b3c", "pants": "#4b5d78", "female": true, "hat": false, "lines": ["Warung ramai saat jam makan siang dan sore.", "Stok jangan sampai kosong, pelanggan bisa kabur."]},
	{"name": "Joko", "job": "Montir", "home": 1, "work": "Bengkel", "fun": "Embung", "shirt": "#c9503f", "pants": "#2f3a4a", "female": false, "hat": false, "lines": ["Di embung ikannya besar-besar. Bawa umpan ya!", "Nabung di koperasi dapat bunga tiap hari, lho."]},
	{"name": "Bu Yati", "job": "Peternak", "home": 2, "work": "Kandang", "fun": "Pasar Desa", "shirt": "#4c9a8e", "pants": "#7a5a45", "female": true, "hat": false, "lines": ["Ayamku bertelur tiap tiga jam kalau rajin diberi pakan.", "Desa ini makin hidup sejak kamu datang."]},
	{"name": "Pak RT", "job": "Perangkat desa", "home": 0, "work": "Balai Desa", "fun": "Masjid", "shirt": "#8b7ab0", "pants": "#3d3d46", "female": false, "hat": false, "lines": ["Surat-surat bisa diurus di Balai Desa sampai sore.", "Kalau ada tawaran proyek, cek HP-mu tiap pagi."]},
	{"name": "Mas Bayu", "job": "Operator giling", "home": 1, "work": "Penggilingan", "fun": "Lapangan", "shirt": "#5b8c5a", "pants": "#4a4036", "female": false, "hat": false, "lines": ["Dua padi jadi satu beras. Jual beras lebih untung.", "Sore-sore enaknya main bola di lapangan."]},
	{"name": "Dik Sari", "job": "Pelajar", "home": 2, "work": "Sekolah", "fun": "Lapangan", "shirt": "#f2f2ee", "pants": "#b5473f", "female": true, "hat": false, "lines": ["Bu Guru Ani baik sekali!", "Nanti sore aku main di lapangan."]},
	{"name": "Pak Haji", "job": "Pengurus masjid", "home": 1, "work": "Masjid", "fun": "Balai Desa", "shirt": "#f0eee2", "pants": "#6b6f5a", "female": false, "hat": false, "lines": ["Rezeki dicari, hati juga dijaga.", "Istirahat sebentar di masjid, pikiran jadi tenang."]}
]
const SPEED := 1.5
# [jalan, jenis, posisi mulai 0..1, arah]; nomor jalan 2 ke atas milik Sukaraja, kota lain memakai KLMap.BUSY
const TRAFFIC := [[0, "car", 0.35, 1], [0, "motorcycle", 0.55, -1], [0, "angkot", 0.75, -1], [1, "car", 0.2, 1], [1, "bus", 0.75, -1], [1, "motorcycle", 0.45, 1], [1, "car", 0.5, -1],
	[11, "motorcycle", 0.4, 1], [11, "angkot", 0.7, -1], [12, "car", 0.3, 1], [13, "motorcycle", 0.6, -1], [2, "motorcycle", 0.6, 1], [2, "pickup", 0.3, -1], [16, "car", 0.5, 1]]
const PACE := {"car": 7.0, "angkot": 6.0, "bus": 6.0, "pickup": 6.0, "motorcycle": 7.5, "bicycle": 3.6}
# Pejalan kaki kota: tidak punya nama dan tidak bisa disapa, hanya sesekali berceletuk.
const STROLLERS := 12
const CHATTER := ["Panas banget hari ini.", "Eh, angkotnya sudah lewat?", "Ngopi dulu, yuk!", "Diskon di mal, lho.", "Macet lagi...", "Bakso Pak Kumis enak!", "Awas, ada motor.", "Pulang kerja mampir pasar."]

var list: Array[Dictionary] = []
var player := Vector2.ZERO
var _cars: Array[Dictionary] = []
var _walkers: Array[Dictionary] = []
var _train: Node3D
var _train_at := 0.0
var _hour := -1

var lazy := false # pembuat dunia menjalankan steps() sendiri

func _ready() -> void:
	if not lazy:
		for step in steps():
			step.call()

func steps() -> Array[Callable]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 40
	var todo: Array[Callable] = []
	for i in PEOPLE.size():
		todo.append(_add_villager.bind(i))
	for i in TRAFFIC.size():
		todo.append(_add_car.bind(i))
	for i in STROLLERS:
		todo.append(_add_walker.bind(i, rng))
	todo.append(_build_train)
	return todo

func _add_villager(i: int) -> void:
	var data: Dictionary = PEOPLE[i]
	var actor := KLCharacter.new().build(Color(data.shirt), Color(data.pants), data.female, data.hat)
	if data.job == "Pelajar":
		actor.scale = Vector3.ONE * 0.78
	add_child(actor)
	list.append({"actor": actor, "data": data, "index": i, "goal": "", "at": "", "path": [], "sign": ""})

func _add_car(i: int) -> void:
	var t: Array = TRAFFIC[i]
	var node := KLCharacter.new().build(KLVillageBuilder.PAINTS[(i * 3) % 8], Color("#39424d"), false, false, {"top": 1})
	add_child(node)
	node.ride(t[1], KLVillageBuilder.PAINTS[(i * 5 + 1) % 8] if t[1] != "bus" else Color("#d9d6cc"))
	var road: int = t[0]
	if road > 1 and not KLMap.BUSY.is_empty():
		road = KLMap.BUSY[[11, 12, 13, 2, 16].find(road)]
	var path := KLMap.paths()[road]
	_cars.append({"node": node, "path": path, "length": KLMap._length(path), "s": KLMap._length(path) * float(t[2]), "way": float(t[3]), "kind": t[1], "road": road, "speed": 0.0})

func _add_walker(i: int, rng: RandomNumberGenerator) -> void:
	var female := i % 3 == 0
	var actor := KLCharacter.new().build(KLVillageBuilder.PAINTS[(i * 3 + 2) % 8].lightened(0.1), Color(["#334a6e", "#2c2d32", "#66503c"][i % 3]), female, false,
		{"top": i % 3, "style": 0 if i % 2 else (4 if female else 3), "extra": [0, 2, 0, 5, 3, 0][i % 6]})
	add_child(actor)
	var ids := _town_points()
	var at := KLMap.graph().get_point_position(ids[rng.randi() % ids.size()])
	var path := KLMap.walk(at, KLMap.graph().get_point_position(ids[rng.randi() % ids.size()]))
	var start: Vector2 = path[mini(1, path.size() - 1)]
	actor.position = Vector3(start.x, 0, start.y)
	_walkers.append({"actor": actor, "path": path, "pace": rng.randf_range(1.2, 1.7), "talk": rng.randf_range(4, 25)})

static func _town_points() -> Array:
	return Array(KLMap.graph().get_point_ids()).filter(func(id): return KLMap.inland(KLMap.graph().get_point_position(id)) > 8.0)

func _build_train() -> void:
	_train = Node3D.new()
	add_child(_train)
	for i in 4:
		var coach := Node3D.new()
		_train.add_child(coach)
		var kit := KLMeshKit.new()
		kit.box(Vector3(0, 11.2, 0), Vector3(2.8, 3.0, 13.4), Color("#d8dcdf"), Vector3.ZERO, "paint")
		kit.box(Vector3(0, 11.6, 0), Vector3(2.86, 1.0, 12.4), Color("#28323a"), Vector3.ZERO, "window")
		kit.box(Vector3(0, 10.5, 0), Vector3(2.87, 0.3, 13.42), Color("#1f7ac0"), Vector3.ZERO, "paint")
		kit.box(Vector3(0, 12.8, 0), Vector3(2.0, 0.3, 11.0), Color("#8b9196"))
		kit.commit(coach, 190.0)

# --- Jadwal ----------------------------------------------------------------------

static func goal_at(index: int, hour: float) -> String:
	var data: Dictionary = PEOPLE[index]
	var h := hour - (index % 4) * 0.25 # tidak semua orang bergerak bersamaan
	if h < 6.5 or h >= 20.5:
		return "home"
	if h < 12.0:
		return data.work
	if h < 13.0:
		return "Warung Makan" if index % 3 != 1 else data.work
	if h < 16.0:
		return data.work
	if h < 18.5:
		return data.fun
	return "Masjid" if index % 3 == 1 else ("Warung Makan" if index % 3 == 0 else "home")

static func activity(index: int, hour: float) -> String:
	var goal := goal_at(index, hour)
	if goal == "home":
		return "Tidur di rumah" if hour >= 21 or hour < 5 else "Di rumah"
	if goal == PEOPLE[index].work and hour < 16.25:
		return "Bekerja di %s" % goal
	return "Makan di Warung Makan" if goal == "Warung Makan" else "Santai di %s" % goal

static func spot(goal: String, index: int) -> Vector2:
	var side := Vector2(-1.5 + (index % 5) * 0.75, (index % 2) * 0.55)
	match goal:
		"home": return KLMap.door(KLMap.HOMES[PEOPLE[index].home])
		"Lapangan": return KLMap.from_local(KLMap.FIELD, side * Vector2(3.0, 4.0))
		"Sawah": return KLMap.entrance(goal) + Vector2(side.x, 0.3)
	var data: Dictionary = KLMap.PLACES[goal]
	var forward := KLMap.facing(data.yaw)
	return KLMap.entrance(goal) + Vector2(forward.y, -forward.x) * side.x + forward * side.y * 0.6

static func route(from: Vector2, to: Vector2, _from_place := true) -> Array:
	return KLMap.walk(from, to)

func occupants(place: String) -> Array:
	return list.filter(func(v): return v.at == place)

func find(who: String) -> Dictionary:
	for v in list:
		if v.data.name == who:
			return v
	return {}

func nearest(at: Vector2) -> Dictionary:
	for v in list:
		var p: Vector3 = v.actor.position
		if v.actor.visible and at.distance_to(Vector2(p.x, p.z)) < 1.9:
			return v
	return {}

# Setelah waktu meloncat (tidur, kerja), semua orang langsung berada di tempat seharusnya.
func snap(hour: float) -> void:
	for v in list:
		v.goal = goal_at(v.index, hour)
		v.path = []
		var p := spot(v.goal, v.index)
		v.actor.position = Vector3(p.x, KLMap.height(p), p.y)
		_arrive(v)

func _arrive(v: Dictionary) -> void:
	v.at = v.goal
	var inside: bool = v.goal == "home" or KLInterior.enterable(v.goal)
	v.actor.visible = not inside
	v.actor.moving = false
	v.actor.set_pose("work" if v.goal in ["Sawah", "Kandang", "Bengkel"] else "")

func advance(delta: float, hour: float, at: Vector2) -> void:
	player = at
	var whole := int(hour)
	if _hour == -1 or posmod(whole - _hour, 24) > 1:
		snap(hour)
	_hour = whole
	for v in list:
		_step(v, delta, hour)
	for car in _cars:
		_drive(car, delta)
	for walker in _walkers:
		_stroll(walker, delta)
	_run_train(delta)

func _step(v: Dictionary, delta: float, hour: float) -> void:
	var actor: KLCharacter = v.actor
	var here := Vector2(actor.position.x, actor.position.z)
	var close: bool = actor.visible and player.distance_to(here) < 1.9
	actor.set_caption(("%s %s" % [v.sign, v.data.name]).strip_edges() if close else v.sign)
	var goal := goal_at(v.index, hour)
	if goal != v.goal:
		v.path = route(here, spot(goal, v.index), v.at != "")
		v.goal = goal
		v.at = ""
		actor.visible = true
		actor.set_pose("")
	if close:
		actor.moving = false
		actor.rotation.y = lerp_angle(actor.rotation.y, atan2(player.x - here.x, player.y - here.y), 0.15)
		return
	if v.path.is_empty():
		return
	var way: Vector2 = v.path[0] - here
	if way.length() < 0.12:
		v.path.pop_front()
		if v.path.is_empty():
			_arrive(v)
		return
	actor.moving = true
	var move := way.limit_length((SPEED + v.index * 0.05) * delta)
	actor.position += Vector3(move.x, 0, move.y)
	actor.position.y = lerpf(actor.position.y, KLMap.height(here), 0.2)
	actor.rotation.y = lerp_angle(actor.rotation.y, atan2(way.x, way.y), 0.15)

# Lajur kiri, mengerem untuk pemain dan kendaraan di depannya, berbalik jauh di luar peta.
func _drive(car: Dictionary, delta: float) -> void:
	var node: KLCharacter = car.node
	var here: Array = KLMap._along(car.path, car.s)
	var heading: Vector2 = here[1] * car.way
	var half: float = KLMap.ROADS[car.road].w * 0.5
	var lane := (4.0 if half > 7.5 else half * 0.46) + (0.9 if car.kind == "motorcycle" else 0.0)
	var at: Vector2 = here[0] - heading.orthogonal() * lane
	var goal: float = PACE[car.kind]
	if player.is_finite():
		var gap := player - at
		if gap.dot(heading) > -0.5 and gap.dot(heading) < 8.0 and absf(gap.dot(heading.orthogonal())) < 1.7:
			goal = 0.0
	for other in _cars:
		if other != car and other.has("at"):
			var gap: Vector2 = other.at - at
			if gap.dot(heading) > 0.5 and gap.dot(heading) < 7.5 and absf(gap.dot(heading.orthogonal())) < 1.5 and other.heading.dot(heading) > 0.3:
				goal = 0.0
	car.speed = move_toward(car.speed, goal, delta * (14.0 if goal == 0.0 else 4.0))
	car.s += car.way * car.speed * delta
	if car.s < 2.0 or car.s > car.length - 2.0:
		car.way = -car.way
		car.s = clampf(car.s, 2.5, car.length - 2.5)
	car.at = at
	car.heading = heading
	node.moving = car.speed > 0.2
	node.position = Vector3(at.x, 0.12 if KLMap.river_distance(at) < KLMap.RIVER_HALF + 2.0 else 0.0, at.y)
	node.rotation.y = lerp_angle(node.rotation.y, atan2(heading.x, heading.y), 0.12)

func _stroll(walker: Dictionary, delta: float) -> void:
	var actor: KLCharacter = walker.actor
	var here := Vector2(actor.position.x, actor.position.z)
	walker.talk -= delta
	if walker.talk < 0.0:
		var speaking: bool = walker.talk > -3.5
		actor.set_caption(CHATTER[int(walker.pace * 100.0) % CHATTER.size()] if speaking else "")
		if not speaking:
			walker.talk = randf_range(14, 40)
	if walker.path.is_empty():
		var ids := _town_points()
		walker.path = KLMap.walk(here, KLMap.graph().get_point_position(ids.pick_random()))
	var way: Vector2 = walker.path[0] - here
	if way.length() < 0.2:
		walker.path.pop_front()
		return
	actor.moving = not (player.is_finite() and player.distance_to(here + way.normalized() * 0.7) < 0.75)
	if not actor.moving:
		return
	var move := way.limit_length(walker.pace * delta)
	actor.position += Vector3(move.x, 0, move.y)
	actor.position.y = lerpf(actor.position.y, KLMap.height(here), 0.2)
	actor.rotation.y = lerp_angle(actor.rotation.y, atan2(way.x, way.y), 0.1)

func _run_train(delta: float) -> void:
	var path := KLMap.rail()
	if path.is_empty():
		return
	var length := KLMap._length(path)
	_train_at = fmod(_train_at + delta * 13.0, length + 260.0)
	for i in _train.get_child_count():
		var coach: Node3D = _train.get_child(i)
		var s := _train_at - i * 13.8
		coach.visible = s > (26.0 if KLMap.city_id == KLKota.AWAL else 7.0) and s < length
		if coach.visible:
			var here: Array = KLMap._along(path, s)
			coach.position = Vector3(here[0].x, 0, here[0].y) + Vector3(here[1].y, 0, -here[1].x) * -2.0
			coach.rotation.y = atan2(here[1].x, here[1].y)
