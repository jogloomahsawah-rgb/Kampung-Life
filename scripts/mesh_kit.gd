extends RefCounted
class_name KLMeshKit

# Menggabungkan ratusan bentuk sederhana menjadi sedikit mesh dengan warna per-vertex.
# Tanpa ini desa butuh >1000 draw call dan tersendat di HP.
const CHUNK := 24.0

static var _shapes := {}
static var _materials := {}
const KINDS := {"solid": 0, "roof": 1, "wall": 2, "wood": 3, "leaf": 4, "actor": 5, "glow": 6, "window": 7}

# Permukaan bawaan untuk bentuk yang tidak menyebutkannya sendiri.
var surface := "solid"
var origin := Vector3.ZERO
var _batches := {}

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
				mesh.radial_segments = 14
				mesh.rings = 8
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
				mesh.radial_segments = 14
				mesh.rings = 0
			"prism":
				mesh = PrismMesh.new()
				mesh.size = Vector3.ONE
			_:
				mesh = BoxMesh.new()
				mesh.size = Vector3.ONE
		var arrays := mesh.get_mesh_arrays()
		if kind == "blob":
			# Gumpalan daun: bola yang permukaannya dibuat tidak rata.
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for i in points.size():
				var p := points[i]
				points[i] = p * (1.0 + 0.09 * sin(p.x * 7.0 + p.y * 3.0) + 0.08 * sin(p.z * 8.0 - p.y * 5.0))
			arrays[Mesh.ARRAY_VERTEX] = points
		_shapes[kind] = arrays
	return _shapes[kind]

static func material(kind: String) -> ShaderMaterial:
	if not _materials.has(kind):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/props.gdshader")
		m.set_shader_parameter("kind", KINDS[kind])
		m.set_shader_parameter("noise_map", load("res://assets/ground/noise.png"))
		_materials[kind] = m
	return _materials[kind]

func add(kind: String, at: Vector3, size: Vector3, color: Color, rot := Vector3.ZERO, on := "") -> void:
	var skin := surface if on.is_empty() else on
	var arrays := shape(kind)
	var basis := Basis.from_euler(rot * (PI / 180.0))
	var place := Transform3D(basis * Basis.from_scale(size), origin + at)
	var normal_basis := Transform3D(basis * Basis.from_scale(Vector3.ONE / size), Vector3.ZERO)
	var key := "%d|%s" % [floori(place.origin.x / CHUNK), skin]
	if not _batches.has(key):
		_batches[key] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "i": PackedInt32Array(), "s": skin}
	var batch: Dictionary = _batches[key]
	var base: int = batch.v.size()
	var vertices: PackedVector3Array = place * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var colors := PackedColorArray()
	colors.resize(vertices.size())
	colors.fill(color)
	batch.v.append_array(vertices)
	batch.n.append_array(normal_basis * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array))
	batch.c.append_array(colors)
	var indices := (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).duplicate()
	for i in indices.size():
		indices[i] += base
	batch.i.append_array(indices)

func box(at: Vector3, size: Vector3, color: Color, rot := Vector3.ZERO, on := "") -> void:
	add("box", at, size, color, rot, on)

func ball(at: Vector3, radius: float, color: Color, on := "") -> void:
	add("sphere" if radius > 0.2 else "bead", at, Vector3.ONE * radius, color, Vector3.ZERO, on)

func pole(at: Vector3, radius: float, height: float, color: Color, rot := Vector3.ZERO, on := "") -> void:
	add("cylinder", at, Vector3(radius, height, radius), color, rot, on)

# Atap pelana; bubungan sejajar sumbu X.
func roof(at: Vector3, size: Vector3, color: Color) -> void:
	add("prism", at, Vector3(size.z, size.y, size.x), color, Vector3(0, 90, 0), "roof")

func commit(parent: Node3D) -> void:
	for key in _batches:
		var batch: Dictionary = _batches[key]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = batch.v
		arrays[Mesh.ARRAY_NORMAL] = batch.n
		arrays[Mesh.ARRAY_COLOR] = batch.c
		arrays[Mesh.ARRAY_INDEX] = batch.i
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = material(batch.s)
		parent.add_child(node)
	_batches.clear()
