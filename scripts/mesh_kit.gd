extends RefCounted
class_name KLMeshKit

# Menggabungkan ratusan bentuk sederhana menjadi sedikit mesh dengan warna per-vertex.
# Tanpa ini desa butuh >1000 draw call dan tersendat di HP.
const CHUNK := 24.0

static var _shapes := {}
static var _materials := {}

var origin := Vector3.ZERO
var _batches := {}

static func shape(kind: String) -> Array:
	if not _shapes.has(kind):
		var mesh: PrimitiveMesh
		match kind:
			"sphere":
				mesh = SphereMesh.new()
				mesh.radius = 1.0
				mesh.height = 2.0
				mesh.radial_segments = 12
				mesh.rings = 6
			"cylinder", "cone":
				mesh = CylinderMesh.new()
				mesh.top_radius = 0.0 if kind == "cone" else 1.0
				mesh.bottom_radius = 1.0
				mesh.height = 1.0
				mesh.radial_segments = 10
				mesh.rings = 0
			"prism":
				mesh = PrismMesh.new()
				mesh.size = Vector3.ONE
			_:
				mesh = BoxMesh.new()
				mesh.size = Vector3.ONE
		_shapes[kind] = mesh.get_mesh_arrays()
	return _shapes[kind]

# "solid" biasa, "water" mengilap, "glow" lampu, "window" jendela yang menyala malam hari.
static func material(kind: String) -> StandardMaterial3D:
	if not _materials.has(kind):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.25 if kind == "water" else 0.95
		m.metallic_specular = 0.5 if kind == "water" else 0.15
		if kind == "glow" or kind == "window":
			m.emission_enabled = true
			m.emission = Color("#ffc766")
			m.emission_energy_multiplier = 0.0
		_materials[kind] = m
	return _materials[kind]

func add(kind: String, at: Vector3, size: Vector3, color: Color, rot := Vector3.ZERO, surface := "solid") -> void:
	var arrays := shape(kind)
	var basis := Basis.from_euler(rot * (PI / 180.0))
	var place := Transform3D(basis * Basis.from_scale(size), origin + at)
	var normal_basis := Transform3D(basis * Basis.from_scale(Vector3.ONE / size), Vector3.ZERO)
	var key := "%d|%s" % [floori(place.origin.x / CHUNK), surface]
	if not _batches.has(key):
		_batches[key] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "i": PackedInt32Array(), "s": surface}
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

func box(at: Vector3, size: Vector3, color: Color, rot := Vector3.ZERO, surface := "solid") -> void:
	add("box", at, size, color, rot, surface)

func ball(at: Vector3, radius: float, color: Color, surface := "solid") -> void:
	add("sphere", at, Vector3.ONE * radius, color, Vector3.ZERO, surface)

func pole(at: Vector3, radius: float, height: float, color: Color, rot := Vector3.ZERO) -> void:
	add("cylinder", at, Vector3(radius, height, radius), color, rot)

# Atap pelana; bubungan sejajar sumbu X.
func roof(at: Vector3, size: Vector3, color: Color) -> void:
	add("prism", at, Vector3(size.z, size.y, size.x), color, Vector3(0, 90, 0))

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
