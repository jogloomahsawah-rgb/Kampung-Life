extends SceneTree

# Menulis daftar kelas Godot yang tidak dipakai game ini, untuk membuat mesin web yang lebih kecil.
# Jalankan: godot --headless --path . -s res://tools/mesin/profil.gd -- <berkas.json>
# Kelas yang dipakai mesin sendiri di balik layar dan tidak terlihat di skrip.
const KEEP := ["Window", "Popup", "PopupPanel", "PopupMenu", "HScrollBar", "VScrollBar", "Timer", "CanvasLayer", "TextureRect", "MarginContainer",
	"AnimationPlayer", "MeshInstance3D", "Skeleton3D", "HTTPRequest", "AudioStreamPlayer", "Node", "Node2D", "SubViewport"]
const FAMILIES := ["Node", "VisualShaderNode", "AnimationNode", "TileSetSource", "SkeletonModification2D", "SkeletonModifier3D", "NavigationMesh", "VideoStream"]

func _initialize() -> void:
	var text := FileAccess.get_file_as_string("res://project.godot")
	for dir in ["scripts", "scenes"]:
		for file in DirAccess.get_files_at("res://" + dir):
			if file.get_extension() in ["gd", "tscn", "tres"]:
				text += FileAccess.get_file_as_string("res://%s/%s" % [dir, file])
	var words := {}
	for hit in RegEx.create_from_string("\\b[A-Z]\\w+").search_all(text):
		words[hit.get_string()] = true
	for name in KEEP:
		words[name] = true
	for path in ["res://assets/people/male.glb", "res://assets/people/female.glb", "res://assets/people/kendaraan.glb"]:
		var state: SceneState = (load(path) as PackedScene).get_state()
		for i in state.get_node_count():
			words[str(state.get_node_type(i))] = true
	var needed := {}
	for name in words:
		var at := StringName(name)
		while not at.is_empty() and ClassDB.class_exists(at):
			needed[at] = true
			at = ClassDB.get_parent_class(at)
	var unused := []
	for name in ClassDB.get_class_list():
		if not needed.has(name) and ClassDB.class_get_api_type(name) == ClassDB.API_CORE and FAMILIES.any(func(f): return ClassDB.is_parent_class(name, f)):
			unused.append(name)
	unused.sort()
	var file := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	file.store_string(JSON.stringify({"type": "build_profile", "disabled_build_options": {}, "disabled_classes": unused}, "\t"))
	print("PROFIL %d kelas dimatikan, %d dipakai" % [unused.size(), needed.size()])
	quit()
