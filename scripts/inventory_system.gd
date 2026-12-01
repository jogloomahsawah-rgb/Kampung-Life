extends Node
class_name KLInventorySystem

signal inventory_changed(items: Dictionary)

const ITEM_DATA := {
	"nasi_goreng": {"name":"Nasi Goreng", "icon":"🍛", "type":"food", "price":15},
	"air_mineral": {"name":"Air Mineral", "icon":"💧", "type":"drink", "price":5},
	"roti": {"name":"Roti", "icon":"🍞", "type":"food", "price":8},
	"kayu": {"name":"Kayu", "icon":"🪵", "type":"material", "price":12},
	"batu": {"name":"Batu", "icon":"🪨", "type":"material", "price":10},
	"benih_padi": {"name":"Benih Padi", "icon":"🌾", "type":"material", "price":20}
}

var items := {
	"nasi_goreng": 2,
	"air_mineral": 3,
	"roti": 1,
	"kayu": 0,
	"batu": 0,
	"benih_padi": 0
}

var panel: PanelContainer
var list: VBoxContainer
var is_open := false

func _ready() -> void:
	_build_ui()
	_refresh()

func add_item(id: String, amount: int = 1) -> bool:
	if not ITEM_DATA.has(id) or amount <= 0:
		return false
	items[id] = int(items.get(id, 0)) + amount
	_refresh()
	inventory_changed.emit(items.duplicate())
	return true

func remove_item(id: String, amount: int = 1) -> bool:
	if amount <= 0 or int(items.get(id, 0)) < amount:
		return false
	items[id] = int(items[id]) - amount
	_refresh()
	inventory_changed.emit(items.duplicate())
	return true

func use_item(id: String) -> bool:
	if not ITEM_DATA.has(id) or int(items.get(id, 0)) <= 0:
		return false

	var needs = get_node_or_null("/root/Main/NeedsSystem")
	if not needs:
		needs = get_tree().root.find_child("NeedsSystem", true, false)

	if not needs:
		return false

	match ITEM_DATA[id].type:
		"food":
			needs.eat()
		"drink":
			needs.drink()
		_:
			return false

	remove_item(id)
	return true

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "InventoryUI"
	add_child(layer)

	var toggle := Button.new()
	toggle.text = "🎒 TAS"
	toggle.position = Vector2(12, 350)
	toggle.custom_minimum_size = Vector2(105, 48)
	toggle.pressed.connect(_toggle)
	layer.add_child(toggle)

	panel = PanelContainer.new()
	panel.position = Vector2(12, 405)
	panel.custom_minimum_size = Vector2(260, 260)
	panel.visible = false
	layer.add_child(panel)

	var content := VBoxContainer.new()
	panel.add_child(content)

	var heading := Label.new()
	heading.text = "TAS INVENTARIS"
	content.add_child(heading)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(235, 185)
	content.add_child(scroll)

	list = VBoxContainer.new()
	scroll.add_child(list)

func _toggle() -> void:
	is_open = not is_open
	panel.visible = is_open
	_refresh()

func _refresh() -> void:
	if not is_instance_valid(list):
		return

	for child in list.get_children():
		child.queue_free()

	for id in ITEM_DATA:
		var data: Dictionary = ITEM_DATA[id]
		var count := int(items.get(id, 0))
		var row := HBoxContainer.new()

		var label := Label.new()
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.text = "%s %s  x%d" % [data.icon, data.name, count]
		row.add_child(label)

		if data.type == "food" or data.type == "drink":
			var button := Button.new()
			button.text = "PAKAI"
			button.disabled = count <= 0
			button.pressed.connect(use_item.bind(id))
			row.add_child(button)

		list.add_child(row)
