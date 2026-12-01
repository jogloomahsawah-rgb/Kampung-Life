extends CanvasLayer
class_name KLBusinessExpansionUI

var system: KLBusinessExpansionSystem
var panel: PanelContainer
var info: Label

func setup(s: KLBusinessExpansionSystem) -> void:
	system = s
	var button := Button.new()
	button.text = "KELOLA USAHA"
	button.position = Vector2(12, 625)
	button.custom_minimum_size = Vector2(190, 48)
	button.pressed.connect(_toggle)
	add_child(button)
    button.visible = false

	panel = PanelContainer.new()
	panel.position = Vector2(220, 70)
	panel.custom_minimum_size = Vector2(420, 570)
	panel.visible = false
	add_child(panel)

	var v := VBoxContainer.new()
	panel.add_child(v)

	var title := Label.new()
	title.text = "EKSPANSI WARUNG"
	v.add_child(title)

	info = Label.new()
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(info)

	_add_button(v, "UPGRADE WARUNG", func(): _message(system.upgrade()))
	_add_button(v, "REKRUT 1 PEGAWAI", func(): _message(system.hire_staff(1)))
	_add_button(v, "HARGA NORMAL", func(): _message(system.set_price_level(0)))
	_add_button(v, "HARGA +5%", func(): _message(system.set_price_level(1)))
	_add_button(v, "HARGA +10%", func(): _message(system.set_price_level(2)))
	_add_button(v, "HARGA +15%", func(): _message(system.set_price_level(3)))
	_add_button(v, "RESTOK BERAS x5", func(): _message(system.add_stock("Beras", 5)))
	_add_button(v, "RESTOK AIR x5", func(): _message(system.add_stock("Air Mineral", 5)))
	_add_button(v, "RESTOK SAYUR x5", func(): _message(system.add_stock("Sayur", 5)))
	_add_button(v, "RESTOK TELUR x5", func(): _message(system.add_stock("Telur", 5)))
	_add_button(v, "RESTOK SUSU x5", func(): _message(system.add_stock("Susu", 5)))
	_add_button(v, "TUTUP", func(): panel.visible = false)

func _add_button(parent: VBoxContainer, label: String, callback: Callable) -> void:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(350, 38)
	b.pressed.connect(callback)
	parent.add_child(b)

func _toggle() -> void:
	panel.visible = not panel.visible
	if panel.visible:
		_refresh()

func _message(message: String) -> void:
	info.text = message + "\n\n" + system.summary()
	if is_instance_valid(system):
		system.state.save_local()

func _refresh() -> void:
	info.text = system.summary()
