extends Node3D
class_name KLVillage3DView

# Tampilan dunia: kamera orang ketiga, langit dan cahaya siang-malam, cuaca, warga, dan objek milik pemain.
const KEEPERS := {
	"Warung Makan": ["#d46a4c", "#4a3a34", true], "Pasar Desa": ["#5d8f58", "#4b4038", false], "Balai Desa": ["#b59a5e", "#4b4f45", false],
	"Bengkel": ["#4c6f8f", "#2f3640", false], "Agen Ekspedisi": ["#e08b2c", "#3a4250", true], "Penggilingan": ["#a58a5c", "#5a4a38", false],
	"Kandang": ["#8c6f4a", "#4a4438", false], "Masjid": ["#f0eee2", "#3f6f5c", false], "Sekolah": ["#6a7fb5", "#3b3f55", true]
}

const INDOOR_OFFSET := Vector3(20, 27, 20)
const SEE := 190.0

var state: KLGameState
var farm: KLFarmSystem
var camera: Camera3D
var avatar: KLCharacter
var people: KLVillagers
var indoors := false
var running := false
var player_pos := Vector2.ZERO
var guide_target := Vector2.INF
var zoom := 1.0
var menu_mode := true
# Arah pandang kamera, dalam radian. 0 = melihat ke selatan (+z).
var yaw := PI
var pitch := -0.16

var _sun: DirectionalLight3D
var _env: Environment
var _sky: MeshInstance3D
var _dome: ShaderMaterial
var _rain: CPUParticles3D
var _dynamic := {}
var _signatures := {}
var _beacon: Node3D
var _distance: Label3D
var _time := 0.0
var _ground: ShaderMaterial
var _water: ShaderMaterial
var _grass: Array[MultiMesh] = []
var _rice: Array[MultiMeshInstance3D] = []
var _fireflies: CPUParticles3D
var _lamps: Array[OmniLight3D] = []
var _lamp_timer := 0.0
var _untouched := 9.0
var _reach := 4.4
var _mirror: SubViewport
var _mirror_camera: Camera3D
var _night := 0.0
var _quality := 1

# Dunia dibuat sepotong demi sepotong supaya menu langsung tampil dan layar tidak macet.
signal finished
static var sliced := true # tes mematikannya supaya dunia langsung jadi
var built := false
var rush := false # pemain sudah menunggu: kerjakan lebih banyak tiap gambar
var _steps: Array[Callable] = []
var _step := 0
var _map_a: Image
var _map_b: Image
var _signs_on := true

func _ready() -> void:
	_steps = plan()
	if not sliced:
		while not built:
			_advance_build(1000000)

## Urutan pembuatan dunia. Langkah yang mengembalikan true dipanggil lagi.
func plan() -> Array[Callable]:
	var kit := KLMeshKit.new()
	var list: Array[Callable] = [KLMap.prepare, KLMeshKit.load_layer, _prepare_city, _build_ground]
	for cx in range(-4, 4):
		for cz in range(-3, 3):
			list.append(_ground_chunk.bind(cx, cz))
	list.append(_ground_far)
	list.append(func() -> void: _insert(KLVillageBuilder.steps(kit)))
	list.append(func() -> bool: return kit.commit_some(self, SEE))
	list.append(_build_wires)
	list.append(_build_signs)
	list.append(func() -> void: _insert(_grass_steps()))
	list.append(func() -> void: _insert(_rice_steps()))
	list.append(_build_light)
	list.append(_build_mirror)
	list.append(func() -> void: _fireflies = _motes(26, 0.03, Color(1.0, 0.92, 0.45), 3.5))
	list.append(_build_keepers)
	list.append(func() -> void: _insert(people.steps()))
	list.append(_build_markers)
	list.append(func() -> void:
		_apply_daylight(9.0, false)
		apply_quality(KLSettings.quality))
	list.append(refresh_world)
	return list

func _insert(more: Array[Callable]) -> void:
	for i in more.size():
		_steps.insert(_step + 1 + i, more[i])

func progress() -> float:
	return 1.0 if built else clampf(float(_step) / maxf(_steps.size(), 260.0), 0.0, 1.0)

func _advance_build(budget: int) -> void:
	var from := Time.get_ticks_msec()
	while _step < _steps.size():
		var again: Variant = _steps[_step].call()
		if not (again is bool and again):
			_step += 1
		if Time.get_ticks_msec() - from >= budget:
			break
	if _step >= _steps.size():
		built = true
		_steps.clear()
		finished.emit()

func _prepare_city() -> void:
	KLMeshKit.set_city(KLMap.signs())

## Kembali menjadi latar menu tanpa membangun ulang dunia.
func to_menu() -> void:
	menu_mode = true
	state = null
	farm = null
	indoors = false
	running = false
	guide_target = Vector2.INF
	if not built:
		return
	for node in _dynamic.values():
		node.queue_free()
	_dynamic.clear()
	_signatures.clear()
	if is_instance_valid(avatar):
		avatar.queue_free()
	avatar = null
	_beacon.hide()
	for villager in people.list:
		villager["sign"] = ""
	_apply_daylight(9.0, false)
	refresh_world()

# --- Tanah dan air -----------------------------------------------------------------

func _build_ground() -> void:
	_ground = ShaderMaterial.new()
	_ground.shader = load("res://shaders/ground.gdshader")
	_ground.set_shader_parameter("map_a", KLMap.ground("a"))
	_ground.set_shader_parameter("map_b", KLMap.ground("b"))
	_ground.set_shader_parameter("city_x", KLMap.CITY_X)
	_ground.set_shader_parameter("city_side", KLMap.CITY_SIDE)
	for entry in [["noise_map", "world/noise"], ["tex_asphalt", "world/asphalt"], ["tex_paving", "world/paving"], ["tex_grass", "world/grass"], ["tex_soil", "world/soil"]]:
		_ground.set_shader_parameter(entry[0], load("res://assets/%s.png" % entry[1]))
	_water = ShaderMaterial.new()
	_water.shader = load("res://shaders/water.gdshader")
	_water.set_shader_parameter("noise_map", load("res://assets/world/noise.png"))
	_water.set_shader_parameter("map_a", KLMap.ground("a"))
	_map_a = KLMap.ground("a").get_image()
	_map_b = KLMap.ground("b").get_image()

func _ground_chunk(cx: int, cz: int) -> void:
	var map := _map_a
	var chunk := 48
	var land := SurfaceTool.new()
	land.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pool := SurfaceTool.new()
	pool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_water := false
	for tx in 6:
		for tz in 6:
			var corner := Vector2(cx * chunk + tx * 8, cz * chunk + tz * 8)
			var wet := false
			for x in range(-1, 6):
				for z in range(-1, 6):
					wet = wet or _water_at(map, corner + Vector2(x, z) * 2.0) < 1.2
			if not wet:
				_tile(land, corner, 8.0, map, false)
				continue
			has_water = true
			_tile(pool, corner, 8.0, map, true)
			for x in 8:
				for z in 8:
					_tile(land, corner + Vector2(x, z), 1.0, map, false)
	_add_ground(land, _ground)
	if has_water:
		_add_ground(pool, _water)

func _ground_far() -> void:
	# Tanah jauh di luar peta, sampai tertutup kabut.
	var far := SurfaceTool.new()
	far.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part in [Rect2(-420, -420, 840, 276), Rect2(-420, 144, 840, 276), Rect2(-420, -144, 228, 288), Rect2(192, -144, 228, 288)]:
		for p in [part.position, Vector2(part.end.x, part.position.y), part.end, part.position, part.end, Vector2(part.position.x, part.end.y)]:
			far.set_normal(Vector3.UP)
			far.add_vertex(Vector3(p.x, -0.02, p.y))
	_add_ground(far, _ground)

func _add_ground(tool: SurfaceTool, material: Material) -> void:
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.layers = 2 # tidak ikut digambar kamera pantulan
	node.add_to_group("tanah")
	add_child(node)

func _water_at(map: Image, p: Vector2) -> float:
	var uv := (p / KLMap.AREA + Vector2(0.5, 0.5)) * Vector2(map.get_size())
	return (map.get_pixel(clampi(int(uv.x), 0, map.get_width() - 1), clampi(int(uv.y), 0, map.get_height() - 1)).b - 0.5) * 6.0

func _tile(tool: SurfaceTool, corner: Vector2, size: float, map: Image, water: bool) -> void:
	for step in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		var p: Vector2 = corner + step * size
		var y := KLMap.WATER_Y
		if not water:
			y = 0.0 if size > 1.0 else -smoothstep(0.55, -1.7, _water_at(map, p)) * 1.9
		tool.set_normal(Vector3.UP)
		tool.add_vertex(Vector3(p.x, y, p.y))

func _build_wires() -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = KLVillageBuilder.wires
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("#1a1b1d")
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

# Rumpun rumput tiga dimensi, hanya di dekat pemain yang terlihat (dipotong per sel).
func _grass_steps() -> Array[Callable]:
	var blade := SurfaceTool.new()
	blade.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		var turn := Basis(Vector3.UP, i * 2.4)
		var root := turn * Vector3(0.03 + (i % 3) * 0.07, 0, 0.03)
		var height := 0.16 + (i % 4) * 0.05
		blade.add_vertex(root + turn * Vector3(-0.016, 0, 0))
		blade.add_vertex(root + turn * Vector3(0.016, 0, 0))
		blade.add_vertex(root + turn * Vector3(0.05, height, 0.06))
	var mesh := blade.commit()
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/grass.gdshader")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var list: Array[Callable] = []
	for cx in range(-6, 5):
		for cz in range(-4, 4):
			list.append(_grass_cell.bind(cx, cz, mesh, material, rng))
	return list

func _grass_cell(cx: int, cz: int, mesh: Mesh, material: Material, rng: RandomNumberGenerator) -> void:
	var a := _map_a
	var b := _map_b
	var spots: Array[Transform3D] = []
	for i in 620:
		var p := Vector2(cx + rng.randf(), cz + rng.randf()) * 24.0
		var uv := (p / KLMap.AREA + Vector2(0.5, 0.5)) * Vector2(a.get_size())
		if uv.x < 0 or uv.y < 0 or uv.x >= a.get_width() or uv.y >= a.get_height():
			continue
		var m := a.get_pixel(int(uv.x), int(uv.y))
		var n := b.get_pixel(int(uv.x), int(uv.y))
		if minf(m.r, minf(m.g, m.a)) > 0.56 and m.b > 0.64 and n.r > 0.53 and n.g > 0.56 and n.b > 0.6:
			spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.9)), Vector3(p.x, 0, p.y)))
	if spots.is_empty():
		return
	_scatter(mesh, material, spots, func(): return Color("#66803a").lerp(Color("#9fa855"), rng.randf()), 44.0, _grass)

func _scatter(mesh: Mesh, material: Material, spots: Array[Transform3D], color: Callable, fade: float, list: Array[MultiMesh]) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = mesh
	multi.instance_count = spots.size()
	# Titik tengah jadi pangkal simpul supaya jarak pandang dihitung dari sana.
	var center := Vector3.ZERO
	for spot in spots:
		center += spot.origin / spots.size()
	for i in spots.size():
		spots[i].origin -= center
		multi.set_instance_transform(i, spots[i])
		multi.set_instance_color(i, color.call())
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.position = center
	node.material_override = material
	node.visibility_range_end = fade
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	list.append(multi)
	return node

# Padi di sawah hias: hijau muda, sebagian mulai menguning.
func _rice_steps() -> Array[Callable]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var kit := KLMeshKit.new()
	for q in 2:
		kit.card(Vector3(0, 0.34, 0), Vector3(cos(q * 1.57), 0, sin(q * 1.57)) * 0.46, Vector3(0, 0.38, 0), 3, Color.WHITE, Vector3(0, 1, 0.25), 0.9)
	var holder := Node3D.new()
	kit.commit(holder)
	var mesh: Mesh = (holder.get_child(0) as MeshInstance3D).mesh
	holder.free()
	var list: Array[Callable] = []
	for f in KLMap.PADDIES.size():
		list.append(_rice_field.bind(f, mesh, rng))
	return list

func _rice_field(f: int, mesh: Mesh, rng: RandomNumberGenerator) -> void:
	var field: Dictionary = KLMap.PADDIES[f]
	var spots: Array[Transform3D] = []
	var x: float = -field.size.x * 0.5 + 0.5
	while x < field.size.x * 0.5 - 0.3:
		var z: float = -field.size.y * 0.5 + 0.5
		while z < field.size.y * 0.5 - 0.3:
			var p := KLMap.from_local(field, Vector2(x + rng.randf_range(-0.08, 0.08), z + rng.randf_range(-0.08, 0.08)))
			spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.85, 1.2)), Vector3(p.x, 0, p.y)))
			z += 0.62
		x += 0.62
	var tint := Color("#d6ea98").lerp(Color("#f6e08a"), [0.0, 0.7, 0.15, 0.4][f % 4])
	var unused: Array[MultiMesh] = []
	_rice.append(_scatter(mesh, KLMeshKit.leaf_material(), spots, func(): return tint * rng.randf_range(0.85, 1.1), 110.0, unused))

func apply_quality(quality: int) -> void:
	_quality = quality
	for multi in _grass:
		multi.visible_instance_count = int(multi.instance_count * [0.0, 0.6, 1.0][quality])
	_env.glow_enabled = quality > 0
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if quality == 2 else DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = [28.0, 46.0, 95.0][quality]
	for i in _lamps.size():
		_lamps[i].set_meta("on", i < [2, 4, 6][quality])
	_mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS if quality == 2 else SubViewport.UPDATE_DISABLED
	_ground.set_shader_parameter("mirror_on", 1.0 if quality == 2 else 0.0)
	for node in get_tree().get_nodes_in_group("leaves"):
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if quality > 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# Kamera kembar di bawah tanah: hasilnya dipakai sebagai pantulan genangan.
func _build_mirror() -> void:
	_mirror = SubViewport.new()
	_mirror.size = Vector2i(480, 270)
	_mirror.positional_shadow_atlas_size = 0
	_mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_mirror)
	_mirror_camera = Camera3D.new()
	_mirror_camera.cull_mask = 1
	_mirror.add_child(_mirror_camera)
	_ground.set_shader_parameter("mirror", _mirror.get_texture())

func _motes(amount: int, size: float, color: Color, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = size
	mesh.height = size * 2.0
	mesh.radial_segments = 6
	mesh.rings = 3
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	mesh.material = material
	p.mesh = mesh
	p.amount = amount
	p.lifetime = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(12, 1.2, 12)
	p.direction = Vector3(1, 0.3, 0)
	p.spread = 180.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.8
	var pulse := Curve.new()
	pulse.add_point(Vector2(0, 0))
	pulse.add_point(Vector2(0.3, 1))
	pulse.add_point(Vector2(0.55, 0.4))
	pulse.add_point(Vector2(0.75, 1))
	pulse.add_point(Vector2(1, 0))
	p.scale_amount_curve = pulse
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p

func _build_signs() -> void:
	for place in KLMap.PLACES:
		var data: Dictionary = KLMap.PLACES[place]
		var door := KLMap.entrance(place)
		_sign("%s %s" % [data.icon, KLKota.place(place)], door - KLMap.facing(data.yaw) * 0.6, 3.1)
	_sign("🌾 Sawah", KLMap.plot_center(2), 1.9)
	# Tulisan gapura batas desa, terbaca dari dua arah.
	var gate: Array = KLMap._along(KLMap.paths()[0], KLMap.gate())
	for side in [-1.0, 1.0]:
		var text := Label3D.new()
		text.text = "SELAMAT JALAN" if side > 0.0 else KLKota.village_title(KLMap.city_id)
		text.font = KLUi.title_font()
		text.font_size = 72
		text.pixel_size = 0.0098
		text.modulate = Color("#7d2c1c")
		text.outline_size = 0
		text.double_sided = false
		text.visibility_range_end = 90.0
		text.pixel_size *= minf(1.0, 15.0 / text.text.length())
		text.position = Vector3(gate[0].x + gate[1].x * 0.25 * side, 5.6, gate[0].y + gate[1].y * 0.25 * side)
		text.rotation.y = atan2(gate[1].x * side, gate[1].y * side)
		add_child(text)

func show_signs(on: bool) -> void:
	_signs_on = on
	get_tree().set_group("signs", "visible", on)

func _sign(text: String, at: Vector2, height: float) -> void:
	var label := Label3D.new()
	label.text = text
	label.add_to_group("signs")
	label.visible = _signs_on
	label.font = KLUi.font()
	label.font_size = 44
	label.pixel_size = 0.0042
	label.outline_size = 14
	label.outline_modulate = Color(0.05, 0.06, 0.08, 0.85)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 3
	label.outline_render_priority = 2
	label.visibility_range_begin = 4.0
	label.visibility_range_end = 26.0
	label.position = Vector3(at.x, height, at.y)
	add_child(label)

func _build_light() -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_AGX
	_env.tonemap_white = 5.0
	_env.tonemap_exposure = 1.25
	_env.adjustment_enabled = true
	_env.glow_intensity = 0.55
	_env.glow_bloom = 0.03
	_env.glow_hdr_threshold = 1.0
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.fog_enabled = true
	_env.fog_sun_scatter = 0.1
	var world := WorldEnvironment.new()
	world.environment = _env
	add_child(world)
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.directional_shadow_blend_splits = true
	_sun.directional_shadow_split_1 = 0.2
	_sun.shadow_opacity = 0.92
	_sun.shadow_blur = 1.2
	_sun.shadow_normal_bias = 1.2
	add_child(_sun)
	camera = Camera3D.new()
	camera.near = 0.12
	camera.far = 460.0
	add_child(camera)
	camera.make_current()
	_dome = ShaderMaterial.new()
	_dome.shader = load("res://shaders/sky.gdshader")
	_dome.set_shader_parameter("noise_map", load("res://assets/world/noise.png"))
	_dome.render_priority = -100
	var scene: Dictionary = {"gunung": [1.3, 0.9, 0.0], "laut": [0.8, 1.0, 1.0], "gedung": [0.7, 1.7, 0.0]}
	var far: Array = scene.get(KLKota.data().alam, [1.0, 1.0, 0.0])
	_dome.set_shader_parameter("side", KLMap.CITY_SIDE)
	_dome.set_shader_parameter("peaks", far[0])
	_dome.set_shader_parameter("towers", far[1])
	_dome.set_shader_parameter("sea", far[2])
	var sphere := SphereMesh.new()
	sphere.radius = 400.0
	sphere.height = 800.0
	sphere.radial_segments = 32
	sphere.rings = 16
	_sky = MeshInstance3D.new()
	_sky.mesh = sphere
	_sky.material_override = _dome
	_sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sky)
	for i in 6:
		var lamp := OmniLight3D.new()
		lamp.omni_range = 16.0
		lamp.omni_attenuation = 1.1
		lamp.light_specular = 1.0
		lamp.visible = false
		add_child(lamp)
		_lamps.append(lamp)
	_rain = CPUParticles3D.new()
	_rain.amount = 420
	_rain.lifetime = 0.6
	_rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain.emission_box_extents = Vector3(9, 0.5, 9)
	_rain.direction = Vector3(-0.12, -1, 0)
	_rain.spread = 1.0
	_rain.gravity = Vector3.ZERO
	_rain.initial_velocity_min = 14.0
	_rain.initial_velocity_max = 17.0
	var drop := BoxMesh.new()
	drop.size = Vector3(0.008, 0.42, 0.008)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.82, 0.88, 0.95, 0.38)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop.material = material
	_rain.mesh = drop
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rain.emitting = false
	_rain.visible = false
	add_child(_rain)

func _build_keepers() -> void:
	for place in KEEPERS:
		if KLInterior.enterable(place):
			continue # penjaganya ada di dalam
		var look: Array = KEEPERS[place]
		var keeper := KLCharacter.new().build(Color(look[0]), Color(look[1]), look[2], place == "Kandang")
		add_child(keeper)
		var data: Dictionary = KLMap.PLACES[place]
		var at := KLMap.entrance(place) + KLMap.facing(data.yaw + 90.0) * 1.6 - KLMap.facing(data.yaw) * 0.4
		keeper.position = Vector3(at.x, KLMap.height(at), at.y)
		keeper.rotation.y = deg_to_rad(data.yaw) - 0.4
	people = KLVillagers.new()
	people.lazy = true
	add_child(people)

# Penanda tujuan: berlian kuning melayang dengan jarak di bawahnya.
func _build_markers() -> void:
	_beacon = Node3D.new()
	var gem := MeshInstance3D.new()
	var shape := SphereMesh.new()
	shape.radius = 0.34
	shape.height = 1.0
	shape.radial_segments = 4
	shape.rings = 1
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("#ffc91f")
	material.no_depth_test = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.render_priority = 6
	material.disable_fog = true
	shape.material = material
	gem.mesh = shape
	gem.name = "Gem"
	gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beacon.add_child(gem)
	_distance = Label3D.new()
	_distance.font = KLUi.font()
	_distance.font_size = 44
	_distance.pixel_size = 0.0075
	_distance.outline_size = 14
	_distance.outline_modulate = Color(0.05, 0.06, 0.08, 0.9)
	_distance.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_distance.no_depth_test = true
	_distance.render_priority = 7
	_distance.outline_render_priority = 6
	_distance.position.y = -0.95
	_beacon.add_child(_distance)
	add_child(_beacon)
	_beacon.hide()

func setup(s: KLGameState, f: KLFarmSystem) -> void:
	state = s
	farm = f
	menu_mode = false
	dress()
	_signatures.clear()
	refresh_world()
	place_player(player_pos, Vector2.ZERO, true)
	look_open()

# Bangun ulang karakter pemain sesuai penampilan yang tersimpan.
func dress() -> void:
	var at := avatar.transform if is_instance_valid(avatar) else Transform3D.IDENTITY
	if is_instance_valid(avatar):
		avatar.queue_free()
	avatar = KLCharacter.new().build_look(state.world_flags.get("look", {}), state.gender == "Perempuan")
	avatar.transform = at
	add_child(avatar)

func place_player(at: Vector2, motion: Vector2, snap := false) -> void:
	player_pos = at
	var y := 0.0 if indoors else KLMap.height(at)
	avatar.position = Vector3(at.x, y if snap else lerpf(avatar.position.y, y, 0.3), at.y)
	avatar.moving = motion != Vector2.ZERO
	avatar.running = running
	if avatar.moving:
		avatar.rotation.y = lerp_angle(avatar.rotation.y, atan2(motion.x, motion.y), 0.2)
	if snap:
		avatar._last = Vector3.INF
		_update_camera(1.0)

func player_pos_3d() -> Vector3:
	return Vector3(player_pos.x, 1.2, player_pos.y)

# --- Kamera ------------------------------------------------------------------------

# Geser layar atau tetikus untuk melihat sekeliling.
func orbit(delta: Vector2) -> void:
	if indoors:
		return
	yaw = wrapf(yaw - delta.x, -PI, PI)
	pitch = clampf(pitch - delta.y, -1.05, 0.32)
	_untouched = 0.0

# Setelah pindah tempat: hadapkan kamera ke arah yang paling lapang.
func look_open() -> void:
	var best := yaw
	var free := -1.0
	for i in 16:
		var angle := i * TAU / 16.0
		var way := Vector2(sin(angle), cos(angle))
		var front := 0.0
		while front < 26.0 and KLMap.box_distance(player_pos + way * front) > 0.3:
			front += 1.0
		var back := 0.0
		while back < 5.0 and KLMap.box_distance(player_pos - way * back) > 0.4:
			back += 0.5
		var score := front + back * 5.0
		if score > free:
			free = score
			best = angle
	yaw = best
	pitch = -0.16
	avatar.rotation.y = yaw
	_update_camera(1.0)

func forward() -> Vector2:
	return Vector2(-1, -1).normalized() if indoors else Vector2(sin(yaw), cos(yaw))

func _update_camera(weight: float) -> void:
	var size := get_viewport().get_visible_rect().size
	var tall := size.x < size.y
	if indoors: # rumah boneka: seluruh ruangan terlihat, condong ke pemain
		camera.near = 5.0
		camera.fov = rad_to_deg(2.0 * atan((8.6 if not tall else 14.0) * zoom * 0.5 / INDOOR_OFFSET.length()))
		var focus := (avatar.position + Vector3(0, 0.8, 0)).lerp(KLInterior.ORIGIN + Vector3(0, 0.6, 0), 0.6)
		camera.position = camera.position.lerp(focus + INDOOR_OFFSET, weight)
		camera.basis = Basis.looking_at(-INDOOR_OFFSET, Vector3.UP)
		return
	camera.near = 0.12
	camera.fov = 70.0 if tall else 56.0
	var riding := not avatar.riding.is_empty()
	var focus := avatar.position + Vector3(0, 1.45 if not riding else 1.6, 0)
	var way := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	var shoulder := Vector3(-cos(yaw), 0, sin(yaw)) * (0.42 if not tall else 0.15)
	focus += shoulder
	# Mundurkan kamera sampai jarak wajar, tapi jangan menembus tembok.
	var wanted := ((4.1 if not tall else 4.8) + (2.0 if riding else 0.0)) * zoom
	var clear := 0.6
	while clear < wanted:
		var p := focus - way * (clear + 0.3)
		if p.y < 9.0 and KLMap.box_distance(Vector2(p.x, p.z)) < 0.22:
			break
		clear += 0.2
	_reach = minf(clear, lerpf(_reach, minf(clear, wanted), weight))
	camera.position = focus - way * _reach
	camera.position.y = maxf(camera.position.y, 0.35)
	camera.basis = Basis.looking_at(way, Vector3.UP)
	_rain.position = camera.position + Vector3(way.x, 0, way.z) * 4.0 + Vector3(0, 6, 0)

# Tanda di atas kepala warga: ! ada permintaan, ? permintaan siap diserahkan.
func mark_villagers(quests: KLQuestSystem) -> void:
	for villager in people.list:
		var who: String = villager.data.name
		var sign := ""
		if quests.side_ready(who):
			sign = "❓"
		elif not quests.side_quest(who).is_empty() and not quests.side_accepted(who):
			sign = "❗"
		villager["sign"] = sign

func nearest_villager(at: Vector2) -> Dictionary:
	return people.nearest(at)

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
	_rebuild("home", [home, home_level], "Rumah", func(k): KLVillageBuilder.player_home(k, home, home_level))
	_rebuild("warung", warung, "Warungku", func(k): KLVillageBuilder.player_warung(k, warung))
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
	_rebuild("animals", animals.size(), "Kandang", func(k):
		for i in mini(animals.size(), 14):
			KLVillageBuilder.animal(k, animals[i].kind, Vector3(-3.6 + (i % 5) * 1.6, 0.08, 3.4 - (i / 5) * 1.3)))
	var constructions: Array = state.world_flags.get("constructions", [])
	_rebuild("constructions", str(constructions), Vector2.ZERO, func(k):
		for building in constructions:
			k.place(Vector2(building.wx, building.wz), float(building.get("yaw", 0.0)))
			KLVillageBuilder.construction(k, building.recipe))

func _rebuild(key: String, signature: Variant, at: Variant, draw: Callable) -> void:
	if _signatures.has(key) and _signatures[key] == signature:
		return
	_signatures[key] = signature
	if _dynamic.has(key):
		_dynamic[key].queue_free()
	var node := Node3D.new()
	_dynamic[key] = node
	add_child(node)
	var kit := KLMeshKit.new()
	if at is String:
		kit.place(KLMap.PLACES[at].at, KLMap.PLACES[at].yaw)
	else:
		kit.place(at)
	draw.call(kit)
	kit.commit(node)

# --- Per frame -------------------------------------------------------------

func _process(delta: float) -> void:
	if not built:
		_advance_build(50 if rush else 14)
		return
	_time += delta
	people.advance(delta, state.hour + state.minute / 60.0 if state != null and not menu_mode else 9.0, Vector2.INF if menu_mode or indoors else player_pos)
	if menu_mode:
		_menu_camera()
	else:
		_untouched += delta
		# Kamera pelan-pelan kembali ke belakang pemain saat berjalan.
		if avatar.moving and _untouched > 1.1 and not indoors:
			var gap := wrapf(avatar.rotation.y - yaw, -PI, PI)
			if absf(gap) < 2.3:
				yaw += gap * minf(1.0, delta * (1.1 if avatar.riding.is_empty() else 2.2))
			pitch = lerpf(pitch, -0.16, minf(1.0, delta * 0.8))
		_update_camera(clampf(delta * 7.0, 0.0, 1.0))
		_update_guide()
		_apply_daylight(state.hour + state.minute / 60.0, farm.is_raining())
	_sky.position = camera.position
	if _sky.visible == indoors:
		_sky.visible = not indoors
		for node in get_tree().get_nodes_in_group("tanah"):
			node.visible = not indoors
	_lamp_timer -= delta
	if _lamp_timer <= 0.0:
		_lamp_timer = 0.4
		_move_lamps()
	if _mirror.render_target_update_mode != SubViewport.UPDATE_DISABLED:
		var t := camera.global_transform
		var flip := Basis(Vector3(1, 0, 0), Vector3(0, -1, 0), Vector3(0, 0, 1))
		_mirror_camera.global_transform = Transform3D(flip * t.basis * flip, Vector3(t.origin.x, -t.origin.y, t.origin.z))
		_mirror_camera.fov = camera.fov
		_mirror_camera.near = maxf(0.12, t.origin.y * 0.5)
		_mirror_camera.far = 120.0
		var screen := get_viewport().get_visible_rect().size
		var small := Vector2i(screen * (420.0 / maxf(screen.x, screen.y)))
		if _mirror.size != small:
			_mirror.size = small

# Latar menu utama: kamera menyusuri jalan kota lalu desa.
func _menu_camera() -> void:
	# Menyusuri tepi jalan, lebih tinggi dari bus supaya kendaraan tidak menembus kamera.
	var city := fmod(_time, 60.0) < 30.0
	var path := KLMap.paths()[1 if city else 0]
	var length := KLMap._length(path)
	var t := fmod(_time, 30.0) / 30.0
	var s := lerpf(0.30, 0.62, t) * length
	var here: Array = KLMap._along(path, s)
	var there: Array = KLMap._along(path, minf(length, s + 16.0))
	var side: Vector2 = here[1].orthogonal() * (-7.0 if city else -3.4)
	camera.fov = 58.0
	camera.near = 0.12
	camera.position = Vector3(here[0].x + side.x, 4.2, here[0].y + side.y)
	camera.look_at(Vector3(there[0].x + side.x * 1.15, 3.9, there[0].y + side.y * 1.15))

# Enam lampu sungguhan dipindah ke sumber cahaya terdekat; sisanya cukup menyala di shader.
func _move_lamps() -> void:
	var on := _night > 0.15 and not indoors
	var eye := camera.position + (-camera.basis.z) * 7.0
	var list := KLVillageBuilder.lights.duplicate() if on else []
	list.sort_custom(func(a, b): return a.at.distance_squared_to(eye) < b.at.distance_squared_to(eye))
	var used := 0
	var chosen: Array[Vector3] = []
	for entry in list:
		if used >= _lamps.size() or not _lamps[used].get_meta("on", true):
			break
		if chosen.any(func(p): return p.distance_to(entry.at) < 4.5):
			continue
		chosen.append(entry.at)
		_lamps[used].position = entry.at
		_lamps[used].light_color = entry.color
		_lamps[used].light_energy = 7.0 * _night
		used += 1
	for i in _lamps.size():
		_lamps[i].visible = i < used

func _update_guide() -> void:
	var active := guide_target.is_finite()
	_beacon.visible = active
	if not active:
		return
	var gap := guide_target.distance_to(player_pos)
	var gem: Node3D = _beacon.get_node("Gem")
	gem.rotation.y = _time * 2.0
	if indoors:
		_beacon.scale = Vector3.ONE * 0.6
		_beacon.position = Vector3(guide_target.x, 1.9 + sin(_time * 4.0) * 0.1, guide_target.y)
		_distance.visible = false
		return
	# Tujuan jauh ditarik mendekat ke kamera supaya ukurannya tetap terbaca.
	var target := Vector3(guide_target.x, 2.5 + sin(_time * 3.0) * 0.12, guide_target.y)
	var way := target - camera.position
	var near := minf(way.length(), 16.0)
	_beacon.position = camera.position + way.normalized() * near
	_beacon.scale = Vector3.ONE * clampf(near / 11.0, 0.35, 1.45)
	_distance.visible = gap > 2.5
	_distance.text = "%d m" % roundi(gap)

func _apply_daylight(time: float, raining: bool) -> void:
	if indoors: # lampu ruangan menyala
		time = 12.0
		raining = false
	# 0 = malam, 1 = siang, dengan semburat jingga saat fajar dan senja.
	var day := smoothstep(5.0, 6.9, time) * (1.0 - smoothstep(17.4, 19.0, time))
	var dusk := clampf(maxf(1.0 - absf(time - 6.0) / 1.2, 1.0 - absf(time - 17.9) / 1.3), 0.0, 1.0)
	_night = 1.0 - day
	var dull := 1.0 if raining else 0.0
	# Matahari terbit di timur; malam hari bulan mengambil alih.
	var arc := clampf((time - 5.6) / 12.8, 0.04, 0.96) if day > 0.05 else 0.35
	var height := maxf(0.17, sin(arc * PI))
	var toward := Vector3(cos(arc * PI), height * 1.15, 0.55).normalized()
	_sun.basis = Basis.looking_at(-toward, Vector3.UP)
	_sun.light_energy = lerpf(0.35, 1.5, day) * lerpf(1.0, 0.28, dull)
	_sun.light_color = Color("#8fa8e8").lerp(Color("#fff0d8"), day).lerp(Color("#ffa866"), dusk * 0.75)
	var horizon := Color("#121a2c").lerp(Color("#c3d7e6"), day).lerp(Color("#f7a368"), dusk * 0.8).lerp(Color("#8d979f") * lerpf(0.18, 1.0, day), dull * 0.85)
	var top := Color("#070b18").lerp(Color("#2f6fb8"), day).lerp(Color("#5a5f9c"), dusk * 0.6).lerp(Color("#6d7780") * lerpf(0.12, 1.0, day), dull * 0.85)
	_env.ambient_light_color = Color("#5a6da8").lerp(Color("#c4d6ea"), day).lerp(Color("#d8a890"), dusk * 0.35)
	_env.ambient_light_energy = lerpf(1.5, 1.0, day)
	_env.adjustment_saturation = 0.92
	_env.adjustment_contrast = 1.04
	_env.fog_enabled = not indoors
	_env.fog_light_color = horizon
	_env.fog_light_energy = 1.0
	_env.fog_density = lerpf(0.0070, 0.0040, day) * lerpf(1.0, 1.9, dull)
	_env.background_color = Color("#1b1714") if indoors else horizon
	if indoors:
		_sun.basis = Basis.from_euler(Vector3(deg_to_rad(-52), deg_to_rad(-28), 0))
		_sun.light_energy = 1.0
		_sun.light_color = Color("#fff0dc")
	_dome.set_shader_parameter("top", top)
	_dome.set_shader_parameter("horizon", horizon)
	_dome.set_shader_parameter("sun_dir", toward)
	_dome.set_shader_parameter("sun_color", _sun.light_color)
	_dome.set_shader_parameter("night", _night)
	_dome.set_shader_parameter("cloudy", dull)
	KLMeshKit.set_night(_night, dull)
	KLMeshKit.world_material().set_shader_parameter("sky_color", horizon.lerp(top, 0.4))
	_ground.set_shader_parameter("sky_color", horizon.lerp(top, 0.25))
	_ground.set_shader_parameter("rain", dull)
	_water.set_shader_parameter("sky_color", horizon.lerp(top, 0.35))
	_fireflies.position = player_pos_3d()
	_fireflies.visible = _night > 0.6 and not raining and not indoors and not KLMap.in_city(player_pos)
	if _rain.emitting != raining:
		_rain.emitting = raining
		_rain.visible = raining
