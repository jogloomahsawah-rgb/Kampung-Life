extends CanvasLayer
class_name KLHousingUI

var housing: KLHousingSystem
var panel: PanelContainer
var list: VBoxContainer

func setup(system: KLHousingSystem) -> void:
	housing = system

func _ready() -> void:
	layer = 17

	var open := Button.new()
	open.text = "🏠 RUMAH"
	open.position = Vector2(390, 350)
	open.custom_minimum_size = Vector2(115, 48)
	add_child(open)
    open.visible = false
	open.pressed.connect(toggle)

	panel = PanelContainer.new()
	panel.position = Vector2(25, 80)
	panel.custom_minimum_size = Vector2(380, 530)
	panel.visible = false
	add_child(panel)

	list = VBoxContainer.new()
	panel.add_child(list)
	refresh()

func toggle() -> void:
	panel.visible = not panel.visible
	refresh()

func add_section(title: String) -> void:
	var label := Label.new()
	label.text = title
	list.add_child(label)

func refresh() -> void:
	if not is_instance_valid(list):
		return

	for child in list.get_children():
		child.queue_free()

	add_section("PROPERTI SUKAMAJU")

	var current: Dictionary = housing.HOMES.get(
		housing.state.home_id,
		{"name":"Rumah tidak diketahui"}
	)

	var info := Label.new()
	info.text = "Rumah: %s\nLevel: %d\nUang: Rp%d" % [
		current.name,
		housing.get_home_level(housing.state.home_id),
		housing.state.cash
	]
	list.add_child(info)

	add_section("BELI / PINDAH RUMAH")

	for id in housing.HOMES:
		var home: Dictionary = housing.HOMES[id]
		var button := Button.new()
		button.text = "%s — Rp%d" % [home.name, home.price]
		if id == housing.state.home_id:
			button.text = home.name + " — TEMPAT TINGGAL"
			button.disabled = true

		button.pressed.connect(func():
			housing.state.toast.emit(housing.buy_home(id))
			refresh()
		)
		list.add_child(button)
    button.visible = false

	var upgrade := Button.new()
	upgrade.text = "UPGRADE RUMAH"
	upgrade.pressed.connect(func():
		housing.state.toast.emit(housing.upgrade_home())
		refresh()
	)
	list.add_child(upgrade)

	var rest := Button.new()
	rest.text = "ISTIRAHAT DI RUMAH"
	rest.pressed.connect(func():
		housing.state.toast.emit(housing.rest_at_home())
		refresh()
	)
	list.add_child(rest)

	add_section("BELI TANAH")

	for id in housing.LAND:
		var land: Dictionary = housing.LAND[id]
		var button := Button.new()
		button.text = "%s — Rp%d" % [land.name, land.price]
		button.disabled = id in housing.state.world_flags.get("owned_land", [])
		button.pressed.connect(func():
			housing.state.toast.emit(housing.buy_land(id))
			refresh()
		)
		list.add_child(button)
    button.visible = false
