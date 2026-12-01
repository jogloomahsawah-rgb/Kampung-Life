extends CanvasLayer
class_name KLBusinessCustomerUI

var system: KLBusinessCustomerSystem
var panel: PanelContainer
var report_label: Label

func setup(s: KLBusinessCustomerSystem) -> void:
	system = s
	var open_button := Button.new()
	open_button.text = "LAPORAN WARUNG"
	open_button.position = Vector2(12, 570)
	open_button.custom_minimum_size = Vector2(190, 48)
	open_button.pressed.connect(toggle)
	add_child(open_button)
    open_button.visible = false

	panel = PanelContainer.new()
	panel.position = Vector2(220, 100)
	panel.custom_minimum_size = Vector2(390, 440)
	panel.visible = false
	add_child(panel)

	var layout := VBoxContainer.new()
	panel.add_child(layout)

	var heading := Label.new()
	heading.text = "MANAJEMEN WARUNG"
	layout.add_child(heading)

	report_label = Label.new()
	report_label.custom_minimum_size = Vector2(350, 330)
	report_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(report_label)

	var close_button := Button.new()
	close_button.text = "TUTUP"
	close_button.pressed.connect(func(): panel.visible = false)
	layout.add_child(close_button)

func toggle() -> void:
	panel.visible = not panel.visible
	if panel.visible:
		refresh()

func refresh() -> void:
	if is_instance_valid(report_label):
		report_label.text = system.get_report_text()
