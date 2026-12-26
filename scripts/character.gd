extends Node3D
class_name KLCharacter

# Warga low-poly dengan animasi jalan sederhana.
var moving := false
var riding := ""
var running := false
var pose := ""
var _body: Node3D
var _limbs: Array[Node3D] = []
var _phase := 0.0
var _vehicle: Node3D
var _label: Label3D
var _parcel: Node3D

# Pilihan penampilan. Yang disimpan hanya nomor urutnya.
const LOOK_NAMES := {"skin": "Kulit", "face": "Wajah", "style": "Rambut", "hair": "Warna", "shirt": "Baju", "pants": "Celana", "extra": "Aksesori"}
const LOOKS := {
	"skin": [["Sawo matang", "#c98d63"], ["Kuning langsat", "#e3b184"], ["Cokelat", "#a86f48"], ["Gelap", "#7d4f33"], ["Terang", "#f0c8a2"]],
	"face": [["Ramah", 0], ["Ceria", 1], ["Tegas", 2]],
	"style": [["Bawaan", 0], ["Jambul", 1], ["Ikal", 2], ["Kuncir", 3], ["Panjang", 4], ["Botak", 5], ["Kerudung", 6]],
	"hair": [["Hitam", "#2b2320"], ["Cokelat", "#5b3a24"], ["Pirang", "#c79a4a"], ["Abu-abu", "#9a9a98"], ["Merah", "#8c3b26"]],
	"shirt": [["Merah", "#d8433b"], ["Biru", "#3f7fb5"], ["Hijau", "#4f9a52"], ["Kuning", "#f0b53a"], ["Ungu", "#8464a8"], ["Putih", "#f3f1ea"], ["Hitam", "#33353a"], ["Merah muda", "#e58aa8"]],
	"pants": [["Biru tua", "#33507a"], ["Hitam", "#2f3035"], ["Cokelat", "#6b4c34"], ["Abu-abu", "#7b8087"], ["Hijau tua", "#40604a"]],
	"extra": [["Tanpa", 0], ["Caping", 1], ["Topi", 2], ["Kacamata", 3], ["Peci", 4], ["Tas ransel", 5]]
}

static func clean_look(look: Dictionary) -> Dictionary:
	var result := {}
	for field in LOOKS:
		result[field] = clampi(int(look.get(field, 0)), 0, LOOKS[field].size() - 1)
	return result

func build_look(look: Dictionary, female: bool) -> KLCharacter:
	var l := clean_look(look)
	var pick := func(field: String) -> Variant: return LOOKS[field][l[field]][1]
	return build(Color(pick.call("shirt")), Color(pick.call("pants")), female, l.extra == 1,
		{"skin": Color(pick.call("skin")), "hair": Color(pick.call("hair")), "style": l.style, "face": l.face, "extra": l.extra})

func build(shirt: Color, pants: Color, female := false, hat := false, more := {}) -> KLCharacter:
	_body = Node3D.new()
	add_child(_body)
	var skin: Color = more.get("skin", Color("#c98d63"))
	var hair: Color = more.get("hair", Color("#2b2320"))
	var style: int = more.get("style", 0)
	var face: int = more.get("face", 0)
	var extra: int = more.get("extra", 0)
	if style == 0:
		style = 6 if female else 1
	var kit := KLMeshKit.new()
	kit.surface = "actor"
	kit.add("capsule", Vector3(0, 1.02, 0), Vector3(0.5, 0.36, 0.36), shirt)
	kit.pole(Vector3(0, 0.74, 0), 0.19, 0.1, Color("#4a3426"))
	kit.pole(Vector3(0, 1.36, 0), 0.08, 0.14, skin)
	kit.ball(Vector3(0, 1.64, 0), 0.27, skin)
	kit.ball(Vector3(0, 1.6, 0.27), 0.035, skin.darkened(0.12))
	var ink := Color("#2b2320")
	kit.box(Vector3(0, 1.53, 0.245), Vector3(0.1 if face == 0 else (0.14 if face == 1 else 0.08), 0.032 if face == 1 else 0.022, 0.03), Color("#f6ece2") if face == 1 else Color("#8c4636"))
	for x in [-0.27, 0.27]:
		kit.ball(Vector3(x, 1.62, 0), 0.055, skin)
	for x in [-0.09, 0.09]:
		kit.ball(Vector3(x, 1.67, 0.245), 0.037, ink)
		kit.box(Vector3(x, 1.745, 0.245), Vector3(0.09, 0.03 if face == 2 else 0.018, 0.03), hair.darkened(0.2), Vector3(0, 0, signf(x) * (18 if face == 2 else -6)))
	if female:
		kit.add("cone", Vector3(0, 0.66, 0), Vector3(0.34, 0.6, 0.28), pants)
	if style == 6:
		kit.add("sphere", Vector3(0, 1.66, -0.05), Vector3(0.315, 0.32, 0.29), shirt.lightened(0.25))
		kit.add("cone", Vector3(0, 1.36, 0), Vector3(0.3, 0.34, 0.24), shirt.lightened(0.25))
	elif style != 5:
		kit.add("sphere", Vector3(0, 1.76, -0.05), Vector3(0.285, 0.2, 0.275), hair)
		if style == 1:
			kit.add("sphere", Vector3(0.06, 1.86, 0.13), Vector3(0.18, 0.08, 0.12), hair)
		elif style == 2:
			for i in 9:
				kit.ball(Vector3(cos(i * 0.7) * 0.2, 1.84 + (i % 3) * 0.05, sin(i * 0.7) * 0.2 - 0.04), 0.11, hair)
		elif style == 3:
			kit.add("sphere", Vector3(0, 1.62, -0.36), Vector3(0.09, 0.24, 0.09), hair, Vector3(20, 0, 0))
		elif style == 4:
			kit.add("sphere", Vector3(0, 1.5, -0.14), Vector3(0.28, 0.36, 0.17), hair)
	if hat:
		kit.add("cone", Vector3(0, 1.92, 0), Vector3(0.48, 0.24, 0.48), Color("#dcc07a"))
	match extra:
		2:
			kit.add("sphere", Vector3(0, 1.8, -0.02), Vector3(0.3, 0.2, 0.3), Color("#2f6b9a"))
			kit.box(Vector3(0, 1.8, 0.33), Vector3(0.32, 0.03, 0.2), Color("#2f6b9a"))
		3:
			for x in [-0.09, 0.09]:
				kit.pole(Vector3(x, 1.67, 0.285), 0.07, 0.015, Color("#1f2226"), Vector3(90, 0, 0))
				kit.pole(Vector3(x, 1.67, 0.29), 0.052, 0.016, Color("#bfe3ee"), Vector3(90, 0, 0))
		4: kit.pole(Vector3(0, 1.88, -0.02), 0.25, 0.2, Color("#1f2226"))
		5: kit.box(Vector3(0, 1.08, -0.3), Vector3(0.36, 0.44, 0.2), Color("#b5673a"))
	kit.commit(_body)
	for x in [-0.12, 0.12]:
		_limb(Vector3(x, 0.72, 0), 0.62, 0.17, pants, Color("#2f2c28"))
	for x in [-0.31, 0.31]:
		_limb(Vector3(x, 1.3, 0), 0.56, 0.13, shirt, skin)
	return self

# "" berdiri, "sit" duduk, "sleep" berbaring, "kneel" bersimpuh, "work" tangan bekerja
func set_pose(next: String) -> void:
	if pose == next:
		return
	pose = next
	_body.rotation.x = -PI * 0.5 if pose == "sleep" else 0.0
	_body.position.y = {"sit": -0.18, "kneel": -0.5}.get(pose, 0.0)
	if pose == "":
		for limb in _limbs:
			limb.rotation.x = 0.0

func _limb(at: Vector3, length: float, width: float, top: Color, tip: Color) -> void:
	var pivot := Node3D.new()
	pivot.position = at
	_body.add_child(pivot)
	var kit := KLMeshKit.new()
	kit.surface = "actor"
	kit.add("capsule", Vector3(0, -length * 0.42, 0), Vector3(width * 1.1, length * 0.5, width * 1.1), top)
	kit.add("sphere", Vector3(0, -length * 0.93, 0.03), Vector3(width * 0.62, length * 0.12, width * 0.85), tip)
	kit.commit(pivot)
	_limbs.append(pivot)

func set_caption(text: String, color := Color.WHITE) -> void:
	if _label == null:
		_label = Label3D.new()
		_label.position.y = 2.35
		_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_label.no_depth_test = true
		_label.font = KLUi.font()
		_label.font_size = 48
		_label.pixel_size = 0.0085
		_label.outline_size = 14
		_label.render_priority = 5
		_label.outline_render_priority = 4
		add_child(_label)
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
	kit.box(Vector3(0, 1.08, 0.42), Vector3(0.46, 0.34, 0.34), Color("#c49a62"))
	kit.box(Vector3(0, 1.08, 0.42), Vector3(0.08, 0.35, 0.35), Color("#efe3c8"))
	kit.commit(_parcel)

func ride(vehicle: String) -> void:
	if riding == vehicle:
		return
	riding = vehicle
	if is_instance_valid(_vehicle):
		_vehicle.queue_free()
	_vehicle = null
	_body.visible = vehicle != "car"
	_body.position.y = 0.0
	if vehicle.is_empty():
		return
	_vehicle = Node3D.new()
	add_child(_vehicle)
	var kit := KLMeshKit.new()
	kit.surface = "actor"
	var dark := Color("#26282a")
	if vehicle == "car":
		KLVillageBuilder.car(kit, Color("#c8473d"))
	else:
		var paint := Color("#2f7fb8") if vehicle == "bicycle" else Color("#c23b34")
		var thick := 0.05 if vehicle == "bicycle" else 0.13
		for z in [-0.62, 0.62]:
			kit.pole(Vector3(0, 0.34, z), 0.34, thick, dark, Vector3(0, 0, 90))
		kit.box(Vector3(0, 0.55, 0), Vector3(thick * 1.3, 0.12 + thick, 1.1), paint)
		kit.box(Vector3(0, 0.82, -0.3), Vector3(0.2, 0.09, 0.42), dark)
		kit.pole(Vector3(0, 0.8, 0.55), 0.035, 0.6, paint)
		kit.box(Vector3(0, 1.08, 0.52), Vector3(0.6, 0.05, 0.05), dark)
		_body.position.y = 0.22
	kit.commit(_vehicle)

func _process(delta: float) -> void:
	if not visible or _limbs.is_empty():
		return
	if pose != "" and not moving:
		_phase += delta
		var reach := -1.0 + sin(_phase * 9.0) * 0.28
		var angles: Array = {
			"sit": [-1.45, -1.45, -0.55, -0.55], "kneel": [-1.5, -1.5, -0.75, -0.75], "sleep": [0.0, 0.0, 0.0, 0.0],
			"work": [0.0, 0.0, reach, -2.0 - reach]}.get(pose, [0.0, 0.0, 0.0, 0.0])
		for i in 4:
			_limbs[i].rotation.x = lerpf(_limbs[i].rotation.x, angles[i], minf(1.0, delta * 12.0))
		return
	var swing := 0.0
	if riding == "bicycle" or riding == "motorcycle":
		_phase += delta * (9.0 if moving and riding == "bicycle" else 0.0)
		_limbs[0].rotation.x = -1.0 + sin(_phase) * 0.35
		_limbs[1].rotation.x = -1.0 - sin(_phase) * 0.35
		_limbs[2].rotation.x = -1.1
		_limbs[3].rotation.x = -1.1
		return
	if moving:
		_phase += delta * (15.0 if running else 10.0)
		swing = sin(_phase) * (1.0 if running else 0.7)
	for i in 4:
		var side := 1.0 if i == 0 or i == 3 else -1.0
		_limbs[i].rotation.x = lerpf(_limbs[i].rotation.x, swing * side, minf(1.0, delta * 14.0))
	if is_instance_valid(_parcel):
		_limbs[2].rotation.x = -1.15
		_limbs[3].rotation.x = -1.15
	_body.position.y = absf(sin(_phase)) * 0.05 if moving else 0.0
