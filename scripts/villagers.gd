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
# [z jalan, x awal, x akhir, jenis, posisi mulai 0..1]
const TRAFFIC := [[47.5, -100.0, 246.0, "car", 0.1], [47.5, -100.0, 246.0, "motorcycle", 0.6], [-5.5, -100.0, 80.0, "motorcycle", 0.3], [-21.0, -100.0, 246.0, "bicycle", 0.8]]

var list: Array[Dictionary] = []
var player := Vector2.ZERO
var _cars: Array[Dictionary] = []
var _hour := -1

func _ready() -> void:
	for i in PEOPLE.size():
		var data: Dictionary = PEOPLE[i]
		var actor := KLCharacter.new().build(Color(data.shirt), Color(data.pants), data.female, data.hat)
		if data.job == "Pelajar":
			actor.scale = Vector3.ONE * 0.78
		add_child(actor)
		list.append({"actor": actor, "data": data, "index": i, "goal": "", "at": "", "path": [], "sign": ""})
	for i in TRAFFIC.size():
		var t: Array = TRAFFIC[i]
		var node := KLCharacter.new().build([Color("#e08b3c"), Color("#3f7fb5"), Color("#c45f8a"), Color("#4c9a8e")][i], Color("#39424d"))
		add_child(node)
		node.ride(t[3])
		node.moving = true
		_cars.append({"node": node, "x": lerpf(t[1], t[2], t[4]), "way": 1.0 if i % 2 == 0 else -1.0, "data": t})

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
	var side := Vector2(-1.3 + (index % 5) * 0.65, (index % 2) * 0.5)
	match goal:
		"home": return KLMap.to_world(KLMap.NEIGHBOURS[PEOPLE[index].home]) + Vector2(0, 2.7)
		"Lapangan": return KLMap.to_world(KLMap.FIELD) + side * 1.6
	return KLMap.entrance(goal) + side

# Setiap tujuan punya jalan setapak lurus ke jalan di selatannya.
static func _gate(p: Vector2) -> Vector2:
	return Vector2(p.x, KLMap.to_world(Vector2(0, -21.0 if p.y < 0 else 47.5)).y)

static func _nearest_node(p: Vector2) -> Vector2i:
	var best := Vector2i.ZERO
	var distance := INF
	for node in KLMap.road_nodes():
		var d := p.distance_squared_to(KLMap.node_position(node))
		if d < distance:
			distance = d
			best = node
	return best

static func route(from: Vector2, to: Vector2, from_place: bool) -> Array:
	var a := _gate(from) if from_place else KLMap.node_position(_nearest_node(from))
	var b := _gate(to)
	var result := [a]
	if not is_equal_approx(a.y, b.y):
		var start := _nearest_node(a)
		var goal := _nearest_node(b)
		var came := {start: start}
		var queue: Array[Vector2i] = [start]
		while not queue.is_empty() and not came.has(goal):
			var node: Vector2i = queue.pop_front()
			for next in KLMap.next_nodes(node):
				if not came.has(next):
					came[next] = node
					queue.append(next)
		var steps := []
		var node := goal
		while came.has(node) and node != start:
			steps.push_front(KLMap.node_position(node))
			node = came[node]
		result.append(KLMap.node_position(start))
		result.append_array(steps)
	result.append(b)
	result.append(to)
	return result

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
		v.actor.position = Vector3(p.x, 0.03, p.y)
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
	actor.position.y = 0.12 if KLMap.river_distance(here) < 1.9 else 0.03
	actor.rotation.y = lerp_angle(actor.rotation.y, atan2(way.x, way.y), 0.15)

func _drive(car: Dictionary, delta: float) -> void:
	var t: Array = car.data
	var node: KLCharacter = car.node
	var at := KLMap.to_world(Vector2(car.x, t[0])) + Vector2(0, 0.42 * car.way)
	var ahead: float = (player.x - at.x) * float(car.way)
	# Berhenti memberi jalan kalau pemain ada di depan.
	node.moving = not (absf(player.y - at.y) < 1.3 and ahead > -0.5 and ahead < 3.0)
	if node.moving:
		car.x += delta * car.way * (3.0 if t[3] == "bicycle" else 5.0) / KLMap.SCALE
		if car.x > t[2] or car.x < t[1]:
			car.way = -car.way
			car.x = clampf(car.x, t[1], t[2])
	node.position = Vector3(at.x, 0.03, at.y)
	node.rotation.y = lerp_angle(node.rotation.y, PI * 0.5 * car.way, 0.12)
