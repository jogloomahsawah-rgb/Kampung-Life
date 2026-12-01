extends CanvasLayer
class_name KLFarmUI

var farm: KLFarmSystem
var panel: PanelContainer
var list: VBoxContainer
var selected_plot := "sawah_01"

func setup(system: KLFarmSystem) -> void:
	farm = system

func _ready() -> void:
	layer = 19

	var open := Button.new()
	open.text = "🌾 PERTANIAN"
	open.position = Vector2(650,350)
	open.custom_minimum_size = Vector2(135,48)
	add_child(open)
    open.visible = false
	open.pressed.connect(toggle)

	panel = PanelContainer.new()
	panel.position = Vector2(20,65)
	panel.custom_minimum_size = Vector2(390,570)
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
	title.text = "PERTANIAN DESA SUKAMAJU"
	list.add_child(title)

	var summary := Label.new()
	summary.text = "Uang: Rp%d | Benih: %d | Padi: %d" % [
		farm.state.cash,
		farm.state.inventory.get("Benih Padi", 0),
		farm.state.inventory.get("Padi", 0)
	]
	list.add_child(summary)

	var seed_button := Button.new()
	seed_button.text = "BELI BENIH — Rp%d" % farm.SEED_PRICE
	seed_button.pressed.connect(func():
		farm.state.toast.emit(farm.buy_seeds(1))
		refresh()
	)
	list.add_child(seed_button)

	var heading := Label.new()
	heading.text = "PILIH PETAK SAWAH"
	list.add_child(heading)

	for plot in farm.PLOTS:
		var id: String = plot.id
		var button := Button.new()
		button.text = "%s — %s" % [id, farm.crop_status(id)]
		if id == selected_plot:
			button.text = "▶ " + button.text
		button.pressed.connect(func():
			selected_plot = id
			refresh()
		)
		list.add_child(button)
    button.visible = false

	var plant_button := Button.new()
	plant_button.text = "TANAM BENIH"
	plant_button.pressed.connect(func():
		farm.state.toast.emit(farm.plant(selected_plot))
		refresh()
	)
	list.add_child(plant_button)

	var water_button := Button.new()
	water_button.text = "SIRAM TANAMAN"
	water_button.pressed.connect(func():
		farm.state.toast.emit(farm.water(selected_plot))
		refresh()
	)
	list.add_child(water_button)

	var harvest_button := Button.new()
	harvest_button.text = "PANEN"
	harvest_button.pressed.connect(func():
		farm.state.toast.emit(farm.harvest(selected_plot))
		refresh()
	)
	list.add_child(harvest_button)

	var sell_button := Button.new()
	sell_button.text = "JUAL 1 PADI — Rp%d" % farm.SELL_PRICE
	sell_button.pressed.connect(func():
		farm.state.toast.emit(farm.sell_rice(1))
		refresh()
	)
	list.add_child(sell_button)
