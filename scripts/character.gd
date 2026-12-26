extends Node3D
class_name KLCharacter

# Manusia berangka (badan dari MakeHuman, CC0) dengan gerak yang dihitung langsung: jalan, lari, duduk, naik motor, bekerja.
var moving := false
var riding := ""
var running := false
var pose := ""
var _body: Node3D
var _skeleton: Skeleton3D
var _phase := 0.0
var _speed := 0.0
var _last := Vector3.INF
var _vehicle: Node3D
var _label: Label3D
var _parcel: Node3D
var _idle := randf() * 10.0
var _hips := 0.9
var _angles := {}
var _notifier: VisibleOnScreenNotifier3D
var _skip := 0

# Pilihan penampilan. Yang disimpan hanya nomor urutnya.
const LOOK_NAMES := {"skin": "Kulit", "face": "Tubuh", "style": "Rambut", "hair": "Warna", "top": "Atasan", "shirt": "Baju", "pants": "Celana", "extra": "Aksesori"}
const LOOKS := {
	"skin": [["Sawo matang", "#c1865c"], ["Kuning langsat", "#dfb08a"], ["Cokelat", "#a26c48"], ["Gelap", "#7d5138"], ["Terang", "#efc9a8"]],
	"face": [["Sedang", 0], ["Tegap", 1], ["Ramping", 2]],
	"style": [["Bawaan", 0], ["Jambul", 1], ["Ikal", 2], ["Kuncir", 3], ["Panjang", 4], ["Botak", 5], ["Kerudung", 6]],
	"hair": [["Hitam", "#2a2422"], ["Cokelat", "#54382a"], ["Pirang", "#b98f4e"], ["Abu-abu", "#96948f"], ["Merah", "#7d3626"]],
	"top": [["Kaus", 0], ["Jaket garis", 1], ["Lengan panjang", 2]],
	"shirt": [["Merah", "#b93a32"], ["Biru", "#3a6f9e"], ["Hijau", "#477f4a"], ["Kuning", "#dba63a"], ["Ungu", "#74598f"], ["Putih", "#e9e6de"], ["Hitam", "#2c2e33"], ["Merah muda", "#d58299"]],
	"pants": [["Biru tua", "#334a6e"], ["Hitam", "#2c2d32"], ["Cokelat", "#66503c"], ["Abu-abu", "#767a80"], ["Hijau tua", "#40574a"]],
	"extra": [["Tanpa", 0], ["Caping", 1], ["Topi", 2], ["Kacamata", 3], ["Peci", 4], ["Tas ransel", 5]]
}

static var _models := {}
static var _material: ShaderMaterial

static func clean_look(look: Dictionary) -> Dictionary:
	var result := {}
	for field in LOOKS:
		result[field] = clampi(int(look.get(field, 0)), 0, LOOKS[field].size() - 1)
	return result

func build_look(look: Dictionary, female: bool) -> KLCharacter:
	var l := clean_look(look)
	var pick := func(field: String) -> Variant: return LOOKS[field][l[field]][1]
	return build(Color(pick.call("shirt")), Color(pick.call("pants")), female, l.extra == 1,
		{"skin": Color(pick.call("skin")), "hair": Color(pick.call("hair")), "style": l.style, "face": l.face, "extra": l.extra, "top": l.top, "trousers": true})

# Muat model sekali: potongan badan, rangka, dan pengikatnya.
static func _model(female: bool) -> Dictionary:
	var key := "female" if female else "male"
	if not _models.has(key):
		var scene: Node = (load("res://assets/people/%s.glb" % key) as PackedScene).instantiate()
		var source: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0]
		var bones := []
		for i in source.get_bone_count():
			bones.append([String(source.get_bone_name(i)).trim_suffix("_2"), # pengimpor menamai ulang tulang yang kembar dengan nama mesh
				 source.get_bone_parent(i), source.get_bone_rest(i)])
		var parts := {}
		var skin: Skin
		for node in scene.find_children("*", "MeshInstance3D", true, false):
			parts[String(node.name)] = node.mesh.surface_get_arrays(0)
			skin = node.skin.duplicate()
		for i in skin.get_bind_count():
			skin.set_bind_name(i, String(skin.get_bind_name(i)).trim_suffix("_2"))
		_models[key] = {"parts": parts, "bones": bones, "skin": skin}
		scene.free()
	return _models[key]

func build(shirt: Color, pants: Color, female := false, hat := false, more := {}) -> KLCharacter:
	var model := _model(female)
	var skin: Color = more.get("skin", [Color("#c1865c"), Color("#b0774f"), Color("#cf9a70")][int(shirt.h * 30.0) % 3])
	var hair: Color = more.get("hair", Color("#2a2422"))
	var style: int = more.get("style", 0)
	var extra: int = more.get("extra", 0)
	var top: int = more.get("top", 2 if female else 0)
	if style == 0:
		style = 6 if female and not more.has("trousers") else (3 if female else 1)
	_body = Node3D.new()
	add_child(_body)
	_skeleton = Skeleton3D.new()
	for bone in model.bones:
		_skeleton.add_bone(bone[0])
	for i in model.bones.size():
		_skeleton.set_bone_parent(i, model.bones[i][1])
		_skeleton.set_bone_rest(i, model.bones[i][2])
		_skeleton.set_bone_pose_position(i, model.bones[i][2].origin)
	_body.add_child(_skeleton)
	_hips = _skeleton.get_bone_rest(0).origin.y
	var list := [["head", skin, 1.0], ["arms", skin, 1.0], ["eye_l", Color.WHITE, 0.0], ["eye_r", Color.WHITE, 0.0],
		["tee" if top == 0 else "long", shirt, 0.0], ["skirt" if female and not more.has("trousers") else "pants", pants, 0.0], ["shoes", Color("#5a5652") if female else Color("#3b3d42"), 0.0]]
	if style == 6:
		list.append(["hijab", more.get("scarf", shirt.lightened(0.3)), 0.0])
	elif style != 5:
		list.append([["", "hair_quiff", "hair_curly", "hair_short", "hair_long"][style], hair, 0.0])
		if style == 4:
			list.append(["hair_short", hair, 0.0])
	var mesh := MeshInstance3D.new()
	mesh.mesh = _merge(model.parts, list, top == 1)
	mesh.skin = model.skin
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = load("res://shaders/people.gdshader")
		_material.set_shader_parameter("skin_map", load("res://assets/people/kulit.png"))
	mesh.material_override = _material
	mesh.visibility_range_end = 95.0
	_skeleton.add_child(mesh)
	mesh.skeleton = NodePath("..")
	var width: float = [1.0, 1.07, 0.94][int(more.get("face", 0))]
	_body.scale = Vector3(width, 1.0, width)
	_accessories(1 if hat else extra, hair, style)
	_notifier = VisibleOnScreenNotifier3D.new()
	_notifier.aabb = AABB(Vector3(-1, 0, -1.3), Vector3(2, 2.2, 2.6))
	add_child(_notifier)
	_pose_now(1.0)
	return self

static func _merge(parts: Dictionary, list: Array, stripes: bool) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var w := PackedVector2Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var index := PackedInt32Array()
	for entry in list:
		var a: Array = parts[entry[0]]
		var base := v.size()
		var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var shade: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var eye: bool = entry[0].begins_with("eye")
		v.append_array(points)
		n.append_array(normals)
		u.append_array(a[Mesh.ARRAY_TEX_UV])
		bones.append_array(a[Mesh.ARRAY_BONES])
		weights.append_array(a[Mesh.ARRAY_WEIGHTS])
		for i in points.size():
			var k := shade[i].r * 3.03
			var tint: Color = entry[1]
			if stripes and entry[0] == "long":
				# Dua garis putih di sepanjang lengan jaket, kerah dan ritsleting.
				var p := points[i]
				if absf(p.x) > 0.19 and absf(normals[i].x) > 0.72 and absf(normals[i].z) < 0.62:
					tint = Color("#ece9e2")
			c.append(Color(tint.r * k, tint.g * k, tint.b * k) if k < 1.6 else Color("#d9d5cc"))
			w.append(Vector2(entry[2], 1.0 if eye else 0.0))
		for i in a[Mesh.ARRAY_INDEX]:
			index.append(base + i)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_TEX_UV] = u
	arrays[Mesh.ARRAY_TEX_UV2] = w
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

# Benda yang menempel pada tulang; koordinat dihitung dari telapak kaki.
func _attach(bone: String, draw: Callable) -> void:
	var holder := BoneAttachment3D.new()
	holder.bone_name = bone
	_skeleton.add_child(holder)
	var kit := KLMeshKit.new()
	kit.surface = "actor"
	var inner := Node3D.new()
	inner.position = -_skeleton.get_bone_global_rest(_skeleton.find_bone(bone)).origin
	holder.add_child(inner)
	draw.call(kit)
	kit.commit(inner, 60.0)

func _accessories(extra: int, hair: Color, style: int) -> void:
	var head := _skeleton.get_bone_global_rest(_skeleton.find_bone("head")).origin
	var top := head.y + 0.16
	if style == 3:
		_attach("head", func(k): k.add("sphere", Vector3(0, head.y + 0.02, head.z - 0.13), Vector3(0.035, 0.11, 0.035), hair, Vector3(22, 0, 0)))
	match extra:
		1: _attach("head", func(k): k.add("cone", Vector3(0, top + 0.02, head.z + 0.01), Vector3(0.27, 0.16, 0.27), Color("#d2b878"), Vector3(-6, 0, 0), "fabric"))
		2: _attach("head", func(k):
			k.add("sphere", Vector3(0, head.y + 0.128, head.z + 0.012), Vector3(0.094, 0.105, 0.112), Color("#2f5f8c"))
			k.box(Vector3(0, head.y + 0.132, head.z + 0.15), Vector3(0.14, 0.012, 0.11), Color("#24486a"), Vector3(10, 0, 0)))
		3: _attach("head", func(k):
			for x in [-0.032, 0.032]:
				k.pole(Vector3(x, head.y + 0.050, head.z + 0.103), 0.024, 0.006, Color("#17191c"), Vector3(90, 0, 0), "shiny")
			k.box(Vector3(0, head.y + 0.052, head.z + 0.104), Vector3(0.03, 0.005, 0.005), Color("#17191c")))
		4: _attach("head", func(k): k.add("cylinder", Vector3(0, head.y + 0.135, head.z + 0.005), Vector3(0.088, 0.095, 0.108), Color("#1a1b1e"), Vector3(-6, 0, 0)))
		5: _attach("chest", func(k):
			var y := head.y - 0.36
			k.add("capsule", Vector3(0, y, -0.17), Vector3(0.30, 0.22, 0.19), Color("#d9672a"))
			k.box(Vector3(0, y - 0.07, -0.26), Vector3(0.2, 0.16, 0.05), Color("#b9521e"))
			for x in [-0.11, 0.11]:
				k.box(Vector3(x, y + 0.05, 0.115), Vector3(0.035, 0.30, 0.02), Color("#8f3f18"), Vector3(-8, 0, 0)))

# "" berdiri, "sit" duduk, "sleep" berbaring, "kneel" bersimpuh, "work" tangan bekerja
func set_pose(next: String) -> void:
	if pose == next:
		return
	pose = next
	_body.rotation.x = -PI * 0.5 if pose == "sleep" else 0.0

func set_caption(text: String, color := Color.WHITE) -> void:
	if _label == null:
		_label = Label3D.new()
		_label.position.y = 1.98
		_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_label.no_depth_test = true
		_label.font = KLUi.font()
		_label.font_size = 40
		_label.pixel_size = 0.0042
		_label.outline_size = 12
		_label.outline_modulate = Color(0.05, 0.06, 0.08, 0.85)
		_label.render_priority = 5
		_label.outline_render_priority = 4
		_label.visibility_range_end = 30.0
		add_child(_label)
	if _label.text != text:
		_label.text = text
	_label.modulate = color

# Kurir memeluk paket sambil berjalan.
func set_carry(on: bool) -> void:
	if on == is_instance_valid(_parcel):
		return
	if not on:
		_parcel.queue_free()
		_parcel = null
		return
	_parcel = Node3D.new()
	_body.add_child(_parcel)
	var kit := KLMeshKit.new()
	kit.surface = "actor"
	kit.box(Vector3(0, 1.1, 0.33), Vector3(0.42, 0.30, 0.30), Color("#b98f5c"))
	kit.box(Vector3(0, 1.1, 0.33), Vector3(0.07, 0.31, 0.31), Color("#e3d6ba"))
	kit.commit(_parcel)

func ride(vehicle: String, paint := Color.TRANSPARENT) -> void:
	if riding == vehicle:
		return
	riding = vehicle
	if is_instance_valid(_vehicle):
		_vehicle.queue_free()
	_vehicle = null
	_body.visible = vehicle in ["", "bicycle", "motorcycle"]
	if vehicle.is_empty():
		return
	_vehicle = Node3D.new()
	add_child(_vehicle)
	var kit := KLMeshKit.new()
	kit.surface = "actor"
	if paint.a == 0.0:
		paint = {"bicycle": Color("#2f7fb8"), "motorcycle": Color("#c23b34")}.get(vehicle, Color("#c8302a"))
	kit.model(vehicle, Vector3.ZERO, 0.0, paint)
	if vehicle == "motorcycle" and _body != null:
		_attach_helmet()
	kit.commit(_vehicle)

func _attach_helmet() -> void:
	var head := _skeleton.get_bone_global_rest(_skeleton.find_bone("head")).origin
	var kit := KLMeshKit.new()
	var holder := BoneAttachment3D.new()
	holder.bone_name = "head"
	_skeleton.add_child(holder)
	var inner := Node3D.new()
	inner.position = -head
	holder.add_child(inner)
	kit.add("sphere", Vector3(0, head.y + 0.09, head.z), Vector3(0.125, 0.135, 0.145), Color("#2f9a55"), Vector3.ZERO, "paint")
	kit.box(Vector3(0, head.y + 0.105, head.z + 0.135), Vector3(0.17, 0.05, 0.03), Color("#22282c"), Vector3(12, 0, 0), "shiny")
	kit.commit(inner, 60.0)
	_vehicle.tree_exiting.connect(func():
		if is_instance_valid(holder):
			holder.queue_free())

func _process(delta: float) -> void:
	if not visible or _skeleton == null:
		_last = Vector3.INF
		return
	# Kecepatan nyata menentukan panjang langkah, supaya kaki tidak terlihat meluncur.
	var at := global_position
	var pace := 0.0
	if _last.is_finite() and delta > 0.0:
		pace = minf(9.0, Vector2(at.x - _last.x, at.z - _last.z).length() / delta)
	_last = at
	_speed = lerpf(_speed, pace if moving else 0.0, minf(1.0, delta * 10.0))
	_idle += delta
	_phase += delta * _speed * TAU / lerpf(1.35, 2.7, smoothstep(1.5, 6.0, _speed))
	if not _notifier.is_on_screen():
		return
	var camera := get_viewport().get_camera_3d()
	if camera != null and camera.global_position.distance_squared_to(at) > 900.0:
		_skip = (_skip + 1) % 3
		if _skip != 0:
			return
	_pose_now(minf(1.0, delta * 14.0))

func _pose_now(weight: float) -> void:
	var t := {} # tulang -> sudut Euler
	var lift := 0.0
	var back := 0.0
	var breath := sin(_idle * 1.7) * 0.015
	if riding in ["motorcycle", "bicycle"]:
		var pedal := riding == "bicycle"
		lift = (0.98 if pedal else 0.88) - _hips
		back = -0.24 if pedal else -0.36
		t = {"spine": Vector3(0.12 if not pedal else 0.28, 0, 0), "neck": Vector3(-0.15, 0, 0)}
		for s in ["L", "R"]:
			var turn := _phase * 1.4 + (0.0 if s == "L" else PI)
			t["thigh_" + s] = Vector3(-0.95 + sin(turn) * 0.38, 0, 0) if pedal else Vector3(-1.28, 0, 0.12 if s == "L" else -0.12)
			t["shin_" + s] = Vector3(1.05 + cos(turn) * 0.42, 0, 0) if pedal else Vector3(1.18, 0, 0)
			t["arm_" + s] = Vector3(-0.98 if pedal else -0.85, 0, 0.16 if s == "L" else -0.16)
			t["fore_" + s] = Vector3(-0.35 if pedal else -0.5, 0, 0)
	elif pose == "sit":
		lift = 0.53 - _hips
		t = {"spine": Vector3(-0.05 + breath, 0, 0), "head": Vector3(0.04, sin(_idle * 0.4) * 0.25, 0)}
		for s in ["L", "R"]:
			t["thigh_" + s] = Vector3(-1.48, 0, 0.06 if s == "L" else -0.06)
			t["shin_" + s] = Vector3(1.45, 0, 0)
			t["arm_" + s] = Vector3(-0.48, 0, 0)
			t["fore_" + s] = Vector3(-0.85, 0, 0)
	elif pose == "kneel":
		lift = 0.24 - _hips
		t = {"spine": Vector3(0.08, 0, 0), "neck": Vector3(0.25, 0, 0)}
		for s in ["L", "R"]:
			t["thigh_" + s] = Vector3(-1.35, 0, 0.1 if s == "L" else -0.1)
			t["shin_" + s] = Vector3(2.65, 0, 0)
			t["foot_" + s] = Vector3(0.7, 0, 0)
			t["arm_" + s] = Vector3(-0.55, 0, 0)
			t["fore_" + s] = Vector3(-1.35, 0, -0.35 if s == "L" else 0.35)
	elif pose == "sleep":
		t = {"arm_L": Vector3(-0.1, 0, 0), "arm_R": Vector3(-0.35, 0, 0), "fore_R": Vector3(-0.9, 0, 0), "spine": Vector3(breath, 0, 0)}
	elif pose == "work" and not moving:
		var reach := sin(_idle * 6.0)
		t = {"spine": Vector3(0.22 + reach * 0.03, 0, 0), "neck": Vector3(0.2, 0, 0),
			"arm_L": Vector3(-0.75 + reach * 0.22, 0, 0), "fore_L": Vector3(-0.95 - reach * 0.2, 0, 0),
			"arm_R": Vector3(-0.75 - reach * 0.22, 0, 0), "fore_R": Vector3(-0.95 + reach * 0.2, 0, 0)}
	else:
		var walk := smoothstep(0.1, 1.2, _speed)
		var run := smoothstep(3.0, 5.6, _speed)
		var swing := lerpf(0.44, 0.66, run) * walk
		for s in ["L", "R"]:
			var p := _phase + (0.0 if s == "L" else PI)
			var flex := maxf(0.0, cos(p))
			t["thigh_" + s] = Vector3(-sin(p) * swing - run * 0.22 * walk, 0, 0)
			t["shin_" + s] = Vector3((0.10 + run * 0.35 + flex * lerpf(0.85, 1.65, run)) * walk + 0.03, 0, 0)
			t["foot_" + s] = Vector3((-0.12 + maxf(0.0, -sin(p - 0.5)) * 0.45) * walk, 0, 0)
			t["arm_" + s] = Vector3(sin(p) * lerpf(0.42, 0.75, run) * walk + breath, 0, 0)
			t["fore_" + s] = Vector3(-0.12 - lerpf(0.18, 1.35, run) * walk - maxf(0.0, -sin(p)) * 0.3 * walk, 0, 0)
		lift = (absf(cos(_phase)) * 0.045 - 0.035) * walk * lerpf(1.0, 1.7, run)
		t["hips"] = Vector3(0, -sin(_phase) * 0.10 * walk, cos(_phase) * 0.035 * walk)
		t["spine"] = Vector3((0.03 + run * 0.12) * walk + breath, sin(_phase) * 0.07 * walk, sin(_idle * 0.6) * 0.012)
		t["chest"] = Vector3(run * 0.06, sin(_phase) * 0.10 * walk, 0)
		t["head"] = Vector3(-run * 0.12 * walk, -sin(_phase) * 0.07 * walk + sin(_idle * 0.45) * 0.18 * (1.0 - walk), 0)
	if is_instance_valid(_parcel):
		for s in ["L", "R"]:
			t["arm_" + s] = Vector3(-0.62, 0, 0)
			t["fore_" + s] = Vector3(-0.95, 0, 0)
	for i in _skeleton.get_bone_count():
		var bone := _skeleton.get_bone_name(i)
		var goal: Vector3 = t.get(bone, Vector3.ZERO)
		if goal == Vector3.ZERO and not _angles.has(bone):
			continue
		var now: Vector3 = _angles.get(bone, Vector3.ZERO).lerp(goal, weight)
		_angles[bone] = now
		_skeleton.set_bone_pose_rotation(i, Quaternion.from_euler(now))
	var seat: Vector3 = _angles.get("@", Vector3.ZERO).lerp(Vector3(0, lift, back), weight)
	_angles["@"] = seat
	_skeleton.set_bone_pose_position(0, _skeleton.get_bone_rest(0).origin + seat)
