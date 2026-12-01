extends CanvasLayer
class_name KLConstructionUI

var system: KLConstructionSystem
var panel: PanelContainer
var list: VBoxContainer
var selected_recipe := "pondok"

func setup(s: KLConstructionSystem) -> void:
	system = s

func _ready() -> void:
	layer = 18

	var button := Button.new()
	button.text = "🔨 BANGUN"
	button.position = Vector2(520,350)
	button.custom_minimum_size = Vector2(125,48)
	add_child(button)
    button.visible = false
	button.pressed.connect(toggle)

	panel = PanelContainer.new()
	panel.position = Vector2(25,75)
	panel.custom_minimum_size = Vector2(390,560)
	panel.visible = false
	add_child(panel)

	list = VBoxContainer.new()
	panel.add_child(list)
	refresh()

func toggle() -> void:
	panel.visible = not panel.visible
	refresh()

func refresh() -> void:
	if not is_instance_valid(list):
		return

	for child in list.get_children():
		child.queue_free()

	var title := Label.new()
	title.text = "KONSTRUKSI & MATERIAL"
	list.add_child(title)

	var money := Label.new()
	money.text = "Uang: Rp%d" % system.state.cash
	list.add_child(money)

	var inventory := Label.new()
	inventory.text = "Material: Kayu %d | Batu %d | Semen %d | Cat %d" % [
		system.state.inventory.get("Kayu",0),
		system.state.inventory.get("Batu",0),
		system.state.inventory.get("Semen",0),
		system.state.inventory.get("Cat",0)
	]
	list.add_child(inventory)

	var material_title := Label.new()
	material_title.text = "BELI MATERIAL"
	list.add_child(material_title)

	for id in system.MATERIALS:
		var material: Dictionary = system.MATERIALS[id]
		var buy := Button.new()
		buy.text = "%s — Rp%d" % [material.name,material.price]
		buy.pressed.connect(func():
			system.state.toast.emit(system.buy_material(id,1))
			refresh()
		)
		list.add_child(buy)

	var build_title := Label.new()
	build_title.text = "PILIH BANGUNAN"
	list.add_child(build_title)

	for id in system.RECIPES:
		var recipe: Dictionary = system.RECIPES[id]
		var build := Button.new()
		build.text = "%s — Rp%d" % [recipe.name,recipe.price]
		build.pressed.connect(func():
			selected_recipe = id
			system.state.toast.emit("Terpilih: %s. Tekan PASANG." % recipe.name)
		)
		list.add_child(build)

	var place := Button.new()
	place.text = "PASANG DI AREA PEMAIN"
	place.pressed.connect(func():
		var player_position := system.world.get_parent().get_node_or_null("Player")
		var grid := Vector2(3,8)
		if player_position:
			var pos: Vector2 = player_position.position
			grid = Vector2(
				round((pos.x / 36.0 + pos.y / 18.0) / 2.0),
				round((pos.y / 18.0 - pos.x / 36.0) / 2.0)
			)
			grid += Vector2(2,2)

		system.state.toast.emit(system.build(selected_recipe,grid))
		refresh()
	)
	list.add_child(place)
