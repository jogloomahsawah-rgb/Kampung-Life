extends Node3D
class_name KLVillage3DView

# Tampilan desa: kamera, cahaya siang-malam, cuaca, warga, dan objek milik pemain.
const CAMERA_OFFSET := Vector3(20, 27, 20)
const VILLAGERS := [
	{"name": "Andi", "shirt": "#3f7fb5", "pants": "#39424d", "female": false, "hat": false, "lines": ["Paket desa lagi banyak. Kurir makin dicari!", "Naik sepeda bikin antar paket jauh lebih cepat."]},
	{"name": "Bu Tini", "shirt": "#c45f8a", "pants": "#6d4b7d", "female": true, "hat": false, "lines": ["Jangan lupa sarapan, Nak. Lapar bikin badan sakit.", "Sayur dari kebun sendiri paling segar."]},
	{"name": "Pak Karto", "shirt": "#7d9a55", "pants": "#5a4a38", "female": false, "hat": true, "lines": ["Padi yang disiram dan dipupuk hasilnya dua kali lipat.", "Kalau hujan, sawah tersiram sendiri. Rezeki!"]},
	{"name": "Mbak Dewi", "shirt": "#e08b3c", "pants": "#4b5d78", "female": true, "hat": false, "lines": ["Warung ramai saat jam makan siang dan sore.", "Stok jangan sampai kosong, pelanggan bisa kabur."]},
	{"name": "Joko", "shirt": "#c9503f", "pants": "#2f3a4a", "female": false, "hat": false, "lines": ["Di embung ikannya besar-besar. Bawa umpan ya!", "Nabung di koperasi dapat bunga tiap hari, lho."]},
	{"name": "Bu Yati", "shirt": "#4c9a8e", "pants": "#7a5a45", "female": true, "hat": false, "lines": ["Ayamku bertelur tiap tiga jam kalau rajin diberi pakan.", "Desa ini makin hidup sejak kamu datang."]}
]
const KEEPERS := {
	"Warung Makan": ["#d46a4c", "#4a3a34", true], "Pasar Desa": ["#5d8f58", "#4b4038", false], "Balai Desa": ["#b59a5e", "#4b4f45", false],
	"Bengkel": ["#4c6f8f", "#2f3640", false], "Agen Ekspedisi": ["#e08b2c", "#3a4250", true], "Penggilingan": ["#a58a5c", "#5a4a38", false],
	"Kandang": ["#8c6f4a", "#4a4438", false], "Masjid": ["#f0eee2", "#3f6f5c", false], "Sekolah": ["#6a7fb5", "#3b3f55", true]
}

var state: KLGameState
var farm: KLFarmSystem
var camera: Camera3D
var avatar: KLCharacter
var villagers: Array[Dictionary] = []
var player_pos := Vector2.ZERO
var guide_target := Vector2.INF
var zoom := 1.0
var menu_mode := true

var _sun: DirectionalLight3D
var _env: Environment
var _rain: CPUParticles3D
var _dynamic := {}
var _signatures := {}
var _arrow: Node3D
var _beacon: Node3D
var _time := 0.0

func _ready() -> void:
	_build_ground()
	var kit := KLMeshKit.new()
	KLVillageBuilder.build_static(kit)
	kit.commit(self)
	_build_signs()
	_build_light()
	_build_people()
	_build_markers()
	_apply_daylight(9.0, false)
	refresh_world()

func _build_ground() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(260, 170)
	ground.mesh = plane
	ground.position.y = -0.03
	var noise := FastNoiseLite.new()
	noise.seed = 11
	noise.frequency = 0.02
	var ramp := Gradient.new()
	ramp.set_color(0, Color("#7fae54"))
	ramp.set_color(1, Color("#98c267"))
	var texture := NoiseTexture2D.new()
	texture.width = 256
	texture.height = 256
	texture.seamless = true
	texture.noise = noise
	texture.color_ramp = ramp
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.uv1_scale = Vector3(10, 6.5, 1)
	material.roughness = 1.0
	material.metallic_specular = 0.0
	ground.material_override = material
	add_child(ground)

func _build_signs() -> void:
	for place in KLMap.PLACES:
		var data: Dictionary = KLMap.PLACES[place]
		var height := 7.4 if place == "Masjid" else (2.2 if place == "Embung" else 4.9)
		_sign("%s %s" % [data.icon, place], KLMap.to_world(data.at), height)
	_sign("🌾 Sawah", KLMap.plot_center(2), 2.4)

func _sign(text: String, at: Vector2, height: float) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = KLUi.font()
	label.font_size = 56
	label.pixel_size = 0.0105
	label.outline_size = 18
	label.outline_modulate = Color("#2c2219")
	label.modulate = Color("#fff3d4")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 3
	label.outline_render_priority = 2
	label.position = Vector3(at.x, height, at.y)
	add_child(label)

func _build_light() -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var world := WorldEnvironment.new()
	world.environment = _env
	add_child(world)
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-52, -28, 0)
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = 75.0
	_sun.shadow_opacity = 0.75
	add_child(_sun)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.far = 140.0
	add_child(camera)
	camera.make_current()
	_rain = CPUParticles3D.new()
	_rain.amount = 260
	_rain.lifetime = 0.7
	_rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain.emission_box_extents = Vector3(16, 0.5, 16)
	_rain.direction = Vector3(-0.12, -1, 0)
	_rain.spread = 1.0
	_rain.gravity = Vector3.ZERO
	_rain.initial_velocity_min = 20.0
	_rain.initial_velocity_max = 24.0
	var drop := BoxMesh.new()
	drop.size = Vector3(0.025, 0.55, 0.025)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.82, 0.9, 1.0, 0.5)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop.material = material
	_rain.mesh = drop
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rain.emitting = false
	_rain.visible = false
	add_child(_rain)

func _build_people() -> void:
	for place in KEEPERS:
		var look: Array = KEEPERS[place]
		var keeper := KLCharacter.new().build(Color(look[0]), Color(look[1]), look[2], place == "Kandang")
		add_child(keeper)
		var at := KLMap.entrance(place) + Vector2(1.35, -0.55)
		keeper.position = Vector3(at.x, 0, at.y)
		keeper.rotation.y = 0.5
	var nodes := KLMap.road_nodes()
	for i in VILLAGERS.size():
		var data: Dictionary = VILLAGERS[i]
		var actor := KLCharacter.new().build(Color(data.shirt), Color(data.pants), data.female, data.hat)
		add_child(actor)
		var node: Vector2i = nodes[(i * 7 + 3) % nodes.size()]
		var at := KLMap.node_position(node)
		actor.position = Vector3(at.x, 0, at.y)
		actor.moving = true
		villagers.append({"actor": actor, "data": data, "node": node, "last": node, "speed": 1.2 + i * 0.12})

func _build_markers() -> void:
	_arrow = Node3D.new()
	var kit := KLMeshKit.new()
	kit.add("cone", Vector3(0, 0, 1.35), Vector3(0.42, 0.85, 0.1), Color("#ffcf3f"), Vector3(90, 0, 0))
	kit.commit(_arrow)
	add_child(_arrow)
	_beacon = Node3D.new()
	kit = KLMeshKit.new()
	kit.add("cone", Vector3.ZERO, Vector3(0.45, 0.9, 0.45), Color("#ffcf3f"), Vector3(180, 0, 0))
	kit.commit(_beacon)
	add_child(_beacon)
	_arrow.hide()
	_beacon.hide()

func setup(s: KLGameState, f: KLFarmSystem) -> void:
	state = s
	farm = f
	menu_mode = false
	if is_instance_valid(avatar):
		avatar.queue_free()
	var female := s.gender == "Perempuan"
	avatar = KLCharacter.new().build(Color("#d8433b"), Color("#33507a"), female)
	avatar.set_caption(s.player_name, Color("#ffe27a"))
	add_child(avatar)
	_signatures.clear()
	refresh_world()
	place_player(player_pos, Vector2.ZERO, true)

func place_player(at: Vector2, motion: Vector2, snap := false) -> void:
	player_pos = at
	var on_bridge := KLMap.on_bridge(at) and KLMap.river_distance(at) < 1.9
	avatar.position = Vector3(at.x, 0.12 if on_bridge else 0.03, at.y)
	avatar.moving = motion != Vector2.ZERO
	if avatar.moving:
		avatar.rotation.y = lerp_angle(avatar.rotation.y, atan2(motion.x, motion.y), 0.25)
	if snap:
		_update_camera(1.0)

func nearest_villager(at: Vector2) -> Dictionary:
	for villager in villagers:
		var p: Vector3 = villager.actor.position
		if villager.actor.visible and at.distance_to(Vector2(p.x, p.z)) < 1.9:
			return villager
	return {}

# --- Objek milik pemain: hanya dibangun ulang bila berubah ------------------

func refresh_world() -> void:
	var home := "family_house"
	var home_level := 1
	var warung := 0
	if state != null:
		home = state.home_id
		home_level = int(state.world_flags.get("house_levels", {}).get(home, 1))
		if not state.businesses.is_empty():
			warung = int(state.businesses[0].get("level", 1))
	_rebuild("home", [home, home_level], KLMap.to_world(KLMap.PLACES["Rumah"].at), func(k): KLVillageBuilder.player_home(k, home, home_level))
	_rebuild("warung", warung, KLMap.to_world(KLMap.PLACES["Warungku"].at), func(k): KLVillageBuilder.player_warung(k, warung))
	if state == null or farm == null:
		return
	for i in KLFarmSystem.PLOTS.size():
		var id: String = KLFarmSystem.PLOTS[i]
		var planted := not farm.crop(id).is_empty()
		var stage := floorf(farm.growth(id) * 8.0) / 8.0
		var watered := bool(farm.crop(id).get("watered", false))
		_rebuild(id, [planted, stage, watered], KLMap.plot_center(i), func(k):
			if planted:
				KLVillageBuilder.crop(k, stage, watered))
	var animals: Array = state.world_flags.get("livestock", [])
	_rebuild("animals", animals.size(), KLMap.to_world(KLMap.PLACES["Kandang"].at), func(k):
		for i in mini(animals.size(), 14):
			KLVillageBuilder.animal(k, animals[i].kind, Vector3(-2.7 + (i % 5) * 1.3, 0.08, 1.7 - (i / 5) * 0.9)))
	var constructions: Array = state.world_flags.get("constructions", [])
	_rebuild("constructions", str(constructions), Vector2.ZERO, func(k):
		for building in constructions:
			k.origin = Vector3(building.wx, 0, building.wz)
			KLVillageBuilder.construction(k, building.recipe))

func _rebuild(key: String, signature: Variant, at: Vector2, draw: Callable) -> void:
	if _signatures.has(key) and _signatures[key] == signature:
		return
	_signatures[key] = signature
	if _dynamic.has(key):
		_dynamic[key].queue_free()
	var node := Node3D.new()
	_dynamic[key] = node
	add_child(node)
	var kit := KLMeshKit.new()
	kit.origin = Vector3(at.x, 0, at.y)
	draw.call(kit)
	kit.commit(node)

# --- Per frame -------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	_move_villagers(delta)
	if menu_mode:
		var angle := _time * 0.05
		var focus := Vector3(cos(angle) * 22 - 6, 0, sin(angle) * 5)
		camera.size = 24.0
		camera.position = focus + CAMERA_OFFSET
		camera.look_at(focus)
		return
	_update_camera(clampf(delta * 6.0, 0.0, 1.0))
	_update_guide()
	_apply_daylight(state.hour + state.minute / 60.0, farm.is_raining())

func _update_camera(weight: float) -> void:
	var viewport := get_viewport().get_visible_rect().size
	camera.size = (13.5 if viewport.x > viewport.y else 19.0) * zoom
	var focus := avatar.position + Vector3(0, 0.8, 0)
	var wanted := focus + CAMERA_OFFSET
	camera.position = camera.position.lerp(wanted, weight)
	camera.basis = Basis.looking_at(-CAMERA_OFFSET, Vector3.UP)
	_rain.position = focus + Vector3(0, 13, 0)

func _update_guide() -> void:
	var active := guide_target.is_finite()
	var to := guide_target - player_pos
	_arrow.visible = active and to.length() > 2.5
	_beacon.visible = active
	if not active:
		return
	_arrow.position = avatar.position + Vector3(0, 0.12, 0)
	_arrow.rotation.y = atan2(to.x, to.y)
	_beacon.position = Vector3(guide_target.x, 2.7 + sin(_time * 4.0) * 0.25, guide_target.y)
	_beacon.rotation.y = _time * 2.0

func _move_villagers(delta: float) -> void:
	var asleep := state != null and (state.hour >= 21 or state.hour < 5)
	for villager in villagers:
		var actor: KLCharacter = villager.actor
		actor.visible = not asleep
		if asleep:
			continue
		var close := not menu_mode and player_pos.distance_to(Vector2(actor.position.x, actor.position.z)) < 1.9
		actor.moving = not close
		if close:
			actor.set_caption(villager.data.name)
			actor.rotation.y = lerp_angle(actor.rotation.y, atan2(player_pos.x - actor.position.x, player_pos.y - actor.position.z), 0.15)
			continue
		var goal := KLMap.node_position(villager.node) + Vector2(0.35, 0.3)
		var step := goal - Vector2(actor.position.x, actor.position.z)
		if step.length() < 0.2:
			var options := KLMap.next_nodes(villager.node)
			if options.size() > 1:
				options.erase(villager.last)
			villager.last = villager.node
			villager.node = options.pick_random()
			continue
		var move: Vector2 = step.normalized() * float(villager.speed) * delta
		actor.position += Vector3(move.x, 0, move.y)
		actor.position.y = 0.12 if KLMap.river_distance(Vector2(actor.position.x, actor.position.z)) < 1.9 else 0.03
		actor.rotation.y = lerp_angle(actor.rotation.y, atan2(move.x, move.y), 0.15)

func _apply_daylight(time: float, raining: bool) -> void:
	# 0 = malam, 1 = siang, dengan semburat jingga saat fajar dan senja.
	var day := smoothstep(5.0, 7.0, time) * (1.0 - smoothstep(17.3, 19.3, time))
	var dusk := maxf(1.0 - absf(time - 6.0) / 1.3, 1.0 - absf(time - 18.0) / 1.4)
	dusk = clampf(dusk, 0.0, 1.0)
	var gloom := 0.72 if raining else 1.0
	_sun.light_energy = lerpf(0.2, 0.62, day) * gloom
	_sun.light_color = Color("#9db4ff").lerp(Color("#fff3dc"), day).lerp(Color("#ff9d5c"), dusk * 0.6)
	_env.ambient_light_color = Color("#6d80c0").lerp(Color("#dfe8ee"), day).lerp(Color("#e8a98a"), dusk * 0.4)
	_env.ambient_light_energy = lerpf(0.4, 0.44, day) * (0.9 if raining else 1.0)
	_env.background_color = Color("#1f2a3a").lerp(Color("#84b05a"), day)
	KLMeshKit.material("glow").emission_energy_multiplier = (1.0 - day) * 2.5
	KLMeshKit.material("window").emission_energy_multiplier = (1.0 - day) * 0.9
	if _rain.emitting != raining:
		_rain.emitting = raining
		_rain.visible = raining
