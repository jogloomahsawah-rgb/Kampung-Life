extends HBoxContainer
class_name KLLookEditor

# Pembuat karakter: pratinjau 3D di kiri, pilihan di kanan. Dipakai di menu awal dan lemari pakaian.
signal changed

var look := {}
var female := false
var _stage: Node3D
var _actor: KLCharacter
var _labels := {}
var _fields: Array

func setup(start_look: Dictionary, is_female: bool, fields: Array) -> KLLookEditor:
	look = KLCharacter.clean_look(start_look)
	female = is_female
	_fields = fields
	return self

func _ready() -> void:
	add_theme_constant_override("separation", 10)
	var holder := SubViewportContainer.new()
	holder.custom_minimum_size = Vector2(120, 170)
	holder.stretch = true
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	holder.add_child(viewport)
	_stage = Node3D.new()
	viewport.add_child(_stage)
	var camera := Camera3D.new()
	camera.fov = 32
	camera.position = Vector3(0, 1.35, 4.3)
	camera.rotation_degrees.x = -5
	_stage.add_child(camera)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25, 0)
	_stage.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.6
	_stage.add_child(env)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 3)
	add_child(rows)
	for field in _fields:
		var row := HBoxContainer.new()
		rows.add_child(row)
		_arrow(row, "<", field, -1)
		var text := KLUi.label("", 15)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(text)
		_labels[field] = text
		_arrow(row, ">", field, 1)
	refresh()

func _arrow(row: Control, text: String, field: String, step: int) -> void:
	var b := KLUi.button(text, func(): change(field, step), KLUi.PAPER_DARK, KLUi.INK, Vector2(42, 34))
	row.add_child(b)

func change(field: String, step: int) -> void:
	look[field] = posmod(int(look[field]) + step, KLCharacter.LOOKS[field].size())
	refresh()
	changed.emit()

func refresh() -> void:
	if _stage == null:
		return
	for field in _labels:
		_labels[field].text = "%s: %s" % [KLCharacter.LOOK_NAMES[field], KLCharacter.LOOKS[field][int(look[field])][0]]
	if is_instance_valid(_actor):
		_actor.queue_free()
	_actor = KLCharacter.new().build_look(look, female)
	_actor.rotation.y = 0.35
	_stage.add_child(_actor)
