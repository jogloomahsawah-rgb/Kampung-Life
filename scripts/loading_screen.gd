extends CanvasLayer
class_name KLLoadingScreen

# Layar tunggu saat kota belum selesai dibuat: nama kota, ciri khasnya, dan kemajuannya.
var _view: KLVillage3DView
var _bar: ProgressBar
var _root: Control

func setup(id: String, view: KLVillage3DView) -> KLLoadingScreen:
	_view = view
	layer = 20
	var data := KLKota.data(id)
	_root = ColorRect.new()
	_root.color = Color(data.warna).darkened(0.55)
	_root.theme = KLUi.theme()
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	_root.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 380
	box.add_theme_constant_override("separation", 10)
	center.add_child(box)
	for line in [[KLUi.heading(str(data.nama), 46), KLUi.INK], [KLUi.label(str(data.prov), 17), Color(KLUi.INK, 0.75)], [KLUi.label(str(data.ciri), 18, KLUi.INK, true), KLUi.INK]]:
		line[0].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line[0].add_theme_color_override("font_color", line[1])
		box.add_child(line[0])
	_bar = ProgressBar.new()
	_bar.custom_minimum_size.y = 14
	_bar.max_value = 1.0
	_bar.step = 0.001
	_bar.show_percentage = false
	box.add_child(_bar)
	return self

func _process(_delta: float) -> void:
	if is_instance_valid(_view):
		_bar.value = _view.progress()

func leave() -> void:
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.value = 1.0
	var fade := create_tween()
	fade.tween_property(_root, "modulate:a", 0.0, 0.35)
	fade.tween_callback(queue_free)
