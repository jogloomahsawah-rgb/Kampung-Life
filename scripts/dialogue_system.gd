extends CanvasLayer
class_name KLDialogueSystem

signal dialogue_closed

var panel: PanelContainer
var speaker_label: Label
var message_label: Label
var choices: VBoxContainer
var active := false

func _ready() -> void:
	layer = 20
	_build()

func _build() -> void:
	panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.position = Vector2(-280, -230)
	panel.custom_minimum_size = Vector2(560, 190)
	panel.visible = false
	add_child(panel)

	var layout := VBoxContainer.new()
	panel.add_child(layout)

	speaker_label = Label.new()
	speaker_label.add_theme_font_size_override("font_size", 22)
	layout.add_child(speaker_label)

	message_label = Label.new()
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.custom_minimum_size.y = 65
	layout.add_child(message_label)

	choices = VBoxContainer.new()
	layout.add_child(choices)

func show_dialogue(speaker: String, message: String, options: Array = ["LANJUT"]) -> void:
	speaker_label.text = speaker
	message_label.text = message

	for child in choices.get_children():
		child.queue_free()

	for option in options:
		var button := Button.new()
		button.text = str(option)
		button.pressed.connect(close_dialogue)
		choices.add_child(button)

	panel.visible = true
	active = true

func close_dialogue() -> void:
	panel.visible = false
	active = false
	dialogue_closed.emit()
