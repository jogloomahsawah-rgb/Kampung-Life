extends Node
class_name KLNeedsSystem

signal needs_updated(hunger: float, thirst: float, energy: float)

var hunger := 100.0
var thirst := 100.0
var energy := 100.0

var drain_rate := 0.18
var ui_layer: CanvasLayer

func _ready() -> void:
	_build_ui()
	_update_ui()

func _process(delta: float) -> void:
	hunger = maxf(0.0, hunger - drain_rate * delta)
	thirst = maxf(0.0, thirst - drain_rate * 1.35 * delta)
	energy = maxf(0.0, energy - drain_rate * 0.7 * delta)
	_update_ui()

func eat() -> void:
	hunger = minf(100.0, hunger + 35.0)
	_update_ui()

func drink() -> void:
	thirst = minf(100.0, thirst + 40.0)
	_update_ui()

func sleep() -> void:
	energy = minf(100.0, energy + 55.0)
	hunger = maxf(0.0, hunger - 5.0)
	thirst = maxf(0.0, thirst - 8.0)
	_update_ui()

func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.name = "NeedsUI"
	add_child(ui_layer)

	var panel := PanelContainer.new()
	panel.position = Vector2(12, 130)
	panel.custom_minimum_size = Vector2(220, 145)
	ui_layer.add_child(panel)

	var layout := VBoxContainer.new()
	panel.add_child(layout)

	var heading := Label.new()
	heading.text = "KEBUTUHAN KARAKTER"
	layout.add_child(heading)

	for item in [
		["LAPAR", "hunger_bar"],
		["HAUS", "thirst_bar"],
		["ENERGI", "energy_bar"]
	]:
		var row := VBoxContainer.new()
		layout.add_child(row)

		var label := Label.new()
		label.text = item[0]
		row.add_child(label)

		var bar := ProgressBar.new()
		bar.name = item[1]
		bar.max_value = 100
		bar.value = 100
		bar.custom_minimum_size = Vector2(190, 13)
		row.add_child(bar)

	var actions := HBoxContainer.new()
	actions.position = Vector2(12, 285)
	ui_layer.add_child(actions)

	_add_button(actions, "MAKAN", eat)
	_add_button(actions, "MINUM", drink)
	_add_button(actions, "TIDUR", sleep)

func _add_button(parent: HBoxContainer, caption: String, action: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(90, 48)
	button.pressed.connect(action)
	parent.add_child(button)

func _update_ui() -> void:
	if not is_instance_valid(ui_layer):
		return

	var panel := ui_layer.get_child(0)
	var layout := panel.get_child(0)

	layout.get_node("VBoxContainer/hunger_bar").value = hunger
	layout.get_node("VBoxContainer/thirst_bar").value = thirst
	layout.get_node("VBoxContainer/energy_bar").value = energy

	needs_updated.emit(hunger, thirst, energy)
