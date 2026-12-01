extends CanvasLayer
class_name KLTransportUI

var transport: KLTransportSystem
var panel: PanelContainer
var list: VBoxContainer

func setup(system: KLTransportSystem) -> void:
	transport = system

func _ready() -> void:
	layer = 16

	var open := Button.new()
	open.text = "🛵 TRANSPORT"
	open.position = Vector2(255, 350)
	open.custom_minimum_size = Vector2(125, 48)
	add_child(open)
    open.visible = false
	open.pressed.connect(toggle)

	panel = PanelContainer.new()
	panel.position = Vector2(30, 100)
	panel.custom_minimum_size = Vector2(350, 500)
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
	heading.text = "TRANSPORTASI SUKAMAJU"
	list.add_child(heading)

	var money := Label.new()
	money.text = "Uang tunai: Rp%d" % transport.state.cash
	list.add_child(money)

	var destinations := transport.destinations.keys()
	destinations.sort()

	for destination in destinations:
		var button := Button.new()
		button.text = "%s — Ongkos Rp%d" % [
			destination,
			transport.FARES.get(destination, 0)
		]
		button.pressed.connect(func():
			transport.state.toast.emit(transport.travel_to(destination))
			refresh()
		)
		list.add_child(button)
    button.visible = false

	var separator := HSeparator.new()
	list.add_child(separator)

	var vehicle_title := Label.new()
	vehicle_title.text = "DEALER KENDARAAN"
	list.add_child(vehicle_title)

	for id in transport.VEHICLES:
		var vehicle: Dictionary = transport.VEHICLES[id]
		var button := Button.new()
		button.text = "%s — Rp%d" % [vehicle.name, vehicle.price]
		button.disabled = id in transport.state.vehicles
		button.pressed.connect(func():
			transport.state.toast.emit(transport.buy_vehicle(id))
			refresh()
		)
		list.add_child(button)
    button.visible = false
