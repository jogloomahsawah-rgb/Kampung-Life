extends RefCounted
class_name KLMeshKit

# Menggabungkan ribuan bentuk menjadi sedikit mesh: satu bahan untuk semua benda padat, dipotong per sel
# supaya yang di luar pandangan tidak digambar. Data tiap titik:
#   COLOR = warna, UV = meter (atau koordinat papan.png), UV2 = (lapis tekstur, sifat bahan)
const CHUNK := 36.0
const LAYERS := ["plaster", "concrete", "tile", "zinc", "wood", "bark", "fabric", "paving"]
const NONE := -1.0
# Sifat bahan (UV2.y), dibaca world.gdshader.
const FX := {"solid": 0.0, "glow": 1.0, "window": 2.0, "paint": 3.0, "shiny": 4.0, "red": 5.0, "white": 6.0, "sign": 7.0, "neon": 8.0}
# Jenis permukaan -> [lapis, sifat]
const KINDS := {"solid": [NONE, 0.0], "roof": [2.0, 0.0], "wall": [0.0, 0.0], "wood": [4.0, 0.0], "leaf": [NONE, 0.0], "actor": [6.0, 0.0], "glow": [NONE, 1.0], "window": [NONE, 2.0],
	"concrete": [1.0, 0.0], "zinc": [3.0, 0.0], "bark": [5.0, 0.0], "fabric": [6.0, 0.0], "paving": [7.0, 0.0], "paint": [NONE, 3.0], "shiny": [NONE, 4.0], "sign": [NONE, 7.0], "neon": [NONE, 8.0]}

static var _shapes := {}
static var _models := {}
static var _world: ShaderMaterial
static var _leaves: ShaderMaterial

# Permukaan bawaan untuk bentuk yang tidak menyebutkannya sendiri.
var surface := "solid"
# Letak dan putaran bangunan yang sedang digambar.
var origin := Vector3.ZERO:
	set(value):
		origin = value
		frame = Transform3D(Basis.IDENTITY, value)
var frame := Transform3D.IDENTITY
var _batches := {}

func place(at: Vector2, yaw := 0.0, y := 0.0) -> void:
	frame = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), Vector3(at.x, y, at.y))

static var _images: Array[Image] = []

## Memuat satu lapis tekstur; true berarti masih ada sisanya.
static func load_layer() -> bool:
	if _world != null:
		return false
	if _images.size() < LAYERS.size():
		var image := (load("res://assets/world/%s.png" % LAYERS[_images.size()]) as Texture2D).get_image()
		if image.is_compressed():
			image.decompress()
		image.convert(Image.FORMAT_RGBA8)
		image.generate_mipmaps()
		_images.append(image)
		return true
	var layers := Texture2DArray.new()
	layers.create_from_images(_images)
	_images.clear()
	_world = ShaderMaterial.new()
	_world.shader = load("res://shaders/world.gdshader")
	_world.set_shader_parameter("layers", layers)
	_world.set_shader_parameter("atlas", load("res://assets/world/papan.png"))
	return false

static func world_material() -> ShaderMaterial:
	while load_layer():
		pass
	return _world

## Papan nama kota yang sedang ditempati; null memakai papan Sukaraja.
static func set_city(signs: Texture2D) -> void:
	world_material().set_shader_parameter("city_signs", signs)
	world_material().set_shader_parameter("city_on", signs != null)

static func leaf_material() -> ShaderMaterial:
	if _leaves == null:
		_leaves = ShaderMaterial.new()
		_leaves.shader = load("res://shaders/leaves.gdshader")
		_leaves.set_shader_parameter("cards", load("res://assets/world/daun.png"))
	return _leaves

static func set_night(night: float, wet: float) -> void:
	world_material().set_shader_parameter("night", night)
	world_material().set_shader_parameter("wet", wet)

static func shape(kind: String) -> Array:
	if not _shapes.has(kind):
		var mesh: PrimitiveMesh
		match kind:
			"bead", "blob":
				mesh = SphereMesh.new()
				mesh.radius = 1.0
				mesh.height = 2.0
				mesh.radial_segments = 11 if kind == "blob" else 7
				mesh.rings = 6 if kind == "blob" else 3
			"sphere":
				mesh = SphereMesh.new()
				mesh.radius = 1.0
				mesh.height = 2.0
				mesh.radial_segments = 16
				mesh.rings = 9
			"capsule":
				mesh = CapsuleMesh.new()
				mesh.radius = 0.5
				mesh.height = 2.0
				mesh.radial_segments = 12
				mesh.rings = 4
			"cylinder", "cone":
				mesh = CylinderMesh.new()
				mesh.top_radius = 0.0 if kind == "cone" else 1.0
				mesh.bottom_radius = 1.0
				mesh.height = 1.0
				mesh.radial_segments = 12
				mesh.rings = 0
			"prism":
				mesh = PrismMesh.new()
				mesh.size = Vector3.ONE
			_:
				mesh = BoxMesh.new()
				mesh.size = Vector3.ONE
		_shapes[kind] = mesh.get_mesh_arrays()
	return _shapes[kind]

func _batch(at: Vector3, group := "world") -> Dictionary:
	var key := Vector3i(floori(at.x / CHUNK), 0 if group == "world" else 1, floori(at.z / CHUNK))
	if not _batches.has(key):
		_batches[key] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "u": PackedVector2Array(), "w": PackedVector2Array(), "i": PackedInt32Array(), "group": group}
	return _batches[key]

func add(kind: String, at: Vector3, size: Vector3, color: Color, rot := Vector3.ZERO, on := "") -> void:
	var skin: Array = KINDS[surface if on.is_empty() else on]
	var arrays := shape(kind)
	var turn := Basis.from_euler(rot * (PI / 180.0))
	var where := frame * Transform3D(turn * Basis.from_scale(size), at)
	var normals := Transform3D(frame.basis * turn * Basis.from_scale(Vector3.ONE / size), Vector3.ZERO)
	var batch := _batch(where.origin)
	var base: int = batch.v.size()
	var source: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var source_normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	batch.v.append_array(where * source)
	batch.n.append_array(normals * source_normals)
	var count := source.size()
	var colors := PackedColorArray()
	colors.resize(count)
	colors.fill(color)
	batch.c.append_array(colors)
	var extra := PackedVector2Array()
	extra.resize(count)
	extra.fill(Vector2(skin[0], skin[1]))
	batch.w.append_array(extra)
	var uv := PackedVector2Array()
	uv.resize(count)
	if skin[0] >= 0.0:
		# Proyeksi datar menurut sisi benda, dalam meter; geser sedikit agar pola tidak kembar.
		var shift := Vector2(at.x * 0.37 + at.y, at.z * 0.61 + at.y * 0.3)
		for i in count:
			var p := source[i] * size
			var n := source_normals[i].abs()
			if n.y > n.x and n.y >= n.z:
				uv[i] = Vector2(p.x, p.z) + shift
			elif n.x > n.z:
				uv[i] = Vector2(p.z, -p.y) + shift
			else:
				uv[i] = Vector2(p.x, -p.y) + shift
			if skin[0] == 5.0 or (skin[0] == 4.0 and size.y > size.x and size.y > size.z):
				uv[i] = Vector2(p.y, p.x + p.z) if skin[0] == 4.0 else Vector2((p.x + p.z), p.y)
	batch.u.append_array(uv)
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX].duplicate()
	for i in indices.size():
		indices[i] += base
	batch.i.append_array(indices)

func box(at: Vector3, size: Vector3, color: Color, rot := Vector3.ZERO, on := "") -> void:
	add("box", at, size, color, rot, on)

func ball(at: Vector3, radius: float, color: Color, on := "") -> void:
	add("sphere" if radius > 0.2 else "bead", at, Vector3.ONE * radius, color, Vector3.ZERO, on)

func pole(at: Vector3, radius: float, height: float, color: Color, rot := Vector3.ZERO, on := "") -> void:
	add("cylinder", at, Vector3(radius, height, radius), color, rot, on)

# Batang antara dua titik.
func rod(a: Vector3, b: Vector3, radius: float, color: Color, on := "", sides := "cylinder") -> void:
	var d := b - a
	var keep := frame
	var up := d.normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	frame = frame * Transform3D(Basis(side, up, side.cross(up)), (a + b) * 0.5)
	add(sides, Vector3.ZERO, Vector3(radius, d.length(), radius), color, Vector3.ZERO, on)
	frame = keep

# Atap pelana; bubungan sejajar sumbu X.
func roof(at: Vector3, size: Vector3, color: Color) -> void:
	add("prism", at, Vector3(size.z, size.y, size.x), color, Vector3(0, 90, 0), "roof")

# Segi empat bebas (a-b-c-d searah jarum jam dilihat dari depan) dengan uv meter atau uv atlas.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, on := "", uv := Rect2()) -> void:
	var skin: Array = KINDS[surface if on.is_empty() else on]
	var p := [frame * a, frame * b, frame * c, frame * d]
	var batch := _batch(p[0])
	var base: int = batch.v.size()
	var normal: Vector3 = (p[3] - p[0]).cross(p[1] - p[0]).normalized()
	if normal == Vector3.ZERO:
		normal = (p[2] - p[0]).cross(p[1] - p[0]).normalized()
	var w := a.distance_to(b)
	var h := a.distance_to(d)
	var area := uv if uv.has_area() else Rect2(0, 0, w, h)
	var corners := [area.position, area.position + Vector2(area.size.x, 0), area.end, area.position + Vector2(0, area.size.y)]
	for i in 4:
		batch.v.append(p[i])
		batch.n.append(normal)
		batch.c.append(color)
		batch.u.append(corners[i])
		batch.w.append(Vector2(skin[0], skin[1]))
	for i in [0, 1, 2, 0, 2, 3]:
		batch.i.append(base + i)

# Papan dari papan.png, tegak menghadap +z. cell = kotak piksel di atlas.
func sign(at: Vector3, size: Vector2, cell: Rect2, color := Color.WHITE, on := "sign") -> void:
	var x := size.x * 0.5
	var y := size.y * 0.5
	quad(at + Vector3(-x, y, 0), at + Vector3(x, y, 0), at + Vector3(x, -y, 0), at + Vector3(-x, -y, 0), color, on, Rect2(cell.position / 2048.0, cell.size / 2048.0))

# Kartu daun (kind 0 rimbun, 1 pelepah, 2 pisang, 3 perdu). normal dibuat mengarah keluar tajuk agar teduhnya lembut.
func card(center: Vector3, right: Vector3, up: Vector3, kind: int, color: Color, normal: Vector3, sway := 1.0) -> void:
	var batch := _batch(frame * center, "leaf")
	var base: int = batch.v.size()
	var corner := Vector2((kind % 2) * 0.5, (kind / 2) * 0.5)
	var n := (frame.basis * normal).normalized()
	for i in 4:
		var s := Vector2(-1 if i in [0, 3] else 1, 1 if i < 2 else -1)
		batch.v.append(frame * (center + right * s.x + up * s.y))
		batch.n.append(n)
		batch.c.append(color)
		batch.u.append(corner + Vector2(0.004 if s.x < 0 else 0.496, 0.004 if s.y > 0 else 0.496))
		batch.w.append(Vector2(sway, 0))
	for i in [0, 1, 2, 0, 2, 3]:
		batch.i.append(base + i)

# Salin model kendaraan; bagian bercat diwarnai ulang.
func model(name: String, at: Vector3, yaw: float, paint: Color, size := 1.0) -> void:
	if _models.is_empty():
		var scene: Node = (load("res://assets/people/kendaraan.glb") as PackedScene).instantiate()
		for node in scene.find_children("*", "MeshInstance3D", true, false):
			_models[String(node.name)] = node.mesh.surface_get_arrays(0)
		scene.free()
	var arrays: Array = _models[name]
	var where := frame * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3.ONE * size), at)
	var batch := _batch(where.origin)
	var base: int = batch.v.size()
	batch.v.append_array(where * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array))
	batch.n.append_array(Transform3D(where.basis.orthonormalized(), Vector3.ZERO) * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array))
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR].duplicate()
	var extra: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	for i in colors.size():
		if roundi(extra[i].y) == 3:
			colors[i] = paint
	batch.c.append_array(colors)
	batch.u.append_array(arrays[Mesh.ARRAY_TEX_UV])
	batch.w.append_array(extra)
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX].duplicate()
	for i in indices.size():
		indices[i] += base
	batch.i.append_array(indices)

# fade > 0: sel yang lebih jauh dari itu tidak digambar (hilang di balik kabut).
func commit(parent: Node3D, fade := 0.0) -> void:
	while commit_some(parent, fade):
		pass

## Membuat satu mesh dari antrean; true berarti masih ada sisanya.
func commit_some(parent: Node3D, fade := 0.0) -> bool:
	if _batches.is_empty():
		return false
	var key: Variant = _batches.keys()[0]
	var batch: Dictionary = _batches[key]
	_batches.erase(key)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = batch.v
	arrays[Mesh.ARRAY_NORMAL] = batch.n
	arrays[Mesh.ARRAY_COLOR] = batch.c
	arrays[Mesh.ARRAY_TEX_UV] = batch.u
	arrays[Mesh.ARRAY_TEX_UV2] = batch.w
	arrays[Mesh.ARRAY_INDEX] = batch.i
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = world_material() if batch.group == "world" else leaf_material()
	if batch.group == "leaf":
		node.add_to_group("leaves")
	if fade > 0.0:
		node.visibility_range_end = fade
	parent.add_child(node)
	return not _batches.is_empty()
