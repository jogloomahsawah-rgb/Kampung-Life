extends CanvasLayer
class_name KLLivestockUI

var system: KLLivestockSystem
var panel: PanelContainer
var list: VBoxContainer
var selected_animal := 0

func setup(s: KLLivestockSystem) -> void:
	system = s

func _ready() -> void:
	layer = 20

	var open := Button.new()
	open.text = "🐄 PETERNAKAN"
	open.position = Vector2(800,350)
	open.custom_minimum_size = Vector2(145,48)
	add_child(open)
    open.visible = false
	open.pressed.connect(toggle)

	panel = PanelContainer.new()
	panel.position = Vector2(25,65)
	panel.custom_minimum_size = Vector2(400,570)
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

	var heading := Label.new()
	heading.text = "PETERNAKAN SUKAMAJU"
	list.add_child(heading)

	var summary := Label.new()
	summary.text = "Ayam/Sapi: %d | Telur: %d | Susu: %d" % [
		system.animals().size(),
		system.state.inventory.get("Telur",0),
		system.state.inventory.get("Susu",0)
	]
	list.add_child(summary)

	for kind in system.ANIMALS:
		var data: Dictionary = system.ANIMALS[kind]

		var buy := Button.new()
		buy.text = "BELI %s — Rp%d" % [data.name,data.price]
		buy.pressed.connect(func():
			system.state.toast.emit(system.buy_animal(kind))
			refresh()
		)
		list.add_child(buy)

		var feed := Button.new()
		feed.text = "BELI %s — Rp%d" % [data.feed,data.feed_price]
		feed.pressed.connect(func():
			system.state.toast.emit(system.buy_feed(kind))
			refresh()
		)
		list.add_child(feed)

	var animal_heading := Label.new()
	animal_heading.text = "HEWAN MILIKMU"
	list.add_child(animal_heading)

	for i in range(system.animals().size()):
		var animal: Dictionary = system.animals()[i]
		var data: Dictionary = system.ANIMALS[animal.kind]
		var button := Button.new()
		button.text = "%s #%d — %s" % [
			data.name,
			i + 1,
			"Sudah diberi pakan" if animal.fed else "Belum diberi pakan"
		]
		button.pressed.connect(func():
			selected_animal = i
			system.state.toast.emit(system.feed_animal(i))
			refresh()
		)
		list.add_child(button)
    button.visible = false

	var collect := Button.new()
	collect.text = "KUMPULKAN HASIL TERNAK"
	collect.pressed.connect(func():
		system.state.toast.emit(system.collect_products())
		refresh()
	)
	list.add_child(collect)

	var sell_egg := Button.new()
	sell_egg.text = "JUAL 1 TELUR — Rp3.500"
	sell_egg.pressed.connect(func():
		system.state.toast.emit(system.sell_product("Telur",1))
		refresh()
	)
	list.add_child(sell_egg)

	var sell_milk := Button.new()
	sell_milk.text = "JUAL 1 SUSU — Rp12.000"
	sell_milk.pressed.connect(func():
		system.state.toast.emit(system.sell_product("Susu",1))
		refresh()
	)
	list.add_child(sell_milk)
