extends Node3D
class_name KLCharacter

# Warga low-poly dengan animasi jalan sederhana.
var moving := false
var riding := ""
var _body: Node3D
var _limbs: Array[Node3D] = []
var _phase := 0.0
var _vehicle: Node3D
var _label: Label3D

func build(shirt: Color, pants: Color, female := false, hat := false) -> KLCharacter:
	_body = Node3D.new()
	add_child(_body)
	var skin := Color("#c98d63")
	var hair := Color("#2b2320")
	var kit := KLMeshKit.new()
	kit.surface = "actor"
	kit.add("capsule", Vector3(0, 1.02, 0), Vector3(0.5, 0.36, 0.36), shirt)
	kit.pole(Vector3(0, 0.74, 0), 0.19, 0.1, Color("#4a3426"))
	kit.pole(Vector3(0, 1.36, 0), 0.08, 0.14, skin)
	kit.ball(Vector3(0, 1.64, 0), 0.27, skin)
	kit.ball(Vector3(0, 1.6, 0.27), 0.035, skin.darkened(0.12))
	kit.box(Vector3(0, 1.53, 0.245), Vector3(0.1, 0.022, 0.03), Color("#8c4636"))
	for x in [-0.27, 0.27]:
		kit.ball(Vector3(x, 1.62, 0), 0.055, skin)
	for x in [-0.09, 0.09]:
		kit.ball(Vector3(x, 1.67, 0.245), 0.037, hair)
		kit.box(Vector3(x, 1.745, 0.245), Vector3(0.09, 0.018, 0.03), hair)
	if female:
		kit.add("sphere", Vector3(0, 1.66, -0.05), Vector3(0.315, 0.32, 0.29), shirt.lightened(0.25))
		kit.add("cone", Vector3(0, 1.36, 0), Vector3(0.3, 0.34, 0.24), shirt.lightened(0.25))
		kit.add("cone", Vector3(0, 0.66, 0), Vector3(0.34, 0.6, 0.28), pants)
	else:
		kit.add("sphere", Vector3(0, 1.76, -0.05), Vector3(0.285, 0.2, 0.275), hair)
		kit.add("sphere", Vector3(0.06, 1.86, 0.13), Vector3(0.18, 0.08, 0.12), hair)
	if hat:
		kit.add("cone", Vector3(0, 1.92, 0), Vector3(0.48, 0.24, 0.48), Color("#dcc07a"))
	kit.commit(_body)
	for x in [-0.12, 0.12]:
		_limb(Vector3(x, 0.72, 0), 0.62, 0.17, pants, Color("#2f2c28"))
	for x in [-0.31, 0.31]:
		_limb(Vector3(x, 1.3, 0), 0.56, 0.13, shirt, skin)
	return self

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
	var swing := 0.0
	if riding == "bicycle" or riding == "motorcycle":
		_phase += delta * (9.0 if moving and riding == "bicycle" else 0.0)
		_limbs[0].rotation.x = -1.0 + sin(_phase) * 0.35
		_limbs[1].rotation.x = -1.0 - sin(_phase) * 0.35
		_limbs[2].rotation.x = -1.1
		_limbs[3].rotation.x = -1.1
		return
	if moving:
		_phase += delta * 10.0
		swing = sin(_phase) * 0.7
	for i in 4:
		var side := 1.0 if i == 0 or i == 3 else -1.0
		_limbs[i].rotation.x = lerpf(_limbs[i].rotation.x, swing * side, minf(1.0, delta * 14.0))
	_body.position.y = absf(sin(_phase)) * 0.05 if moving else 0.0
