extends CanvasLayer
class_name KLCareerUI

var career: KLCareerSystem
var panel: PanelContainer
var content: VBoxContainer

func setup(system: KLCareerSystem) -> void:
	career = system

func _ready() -> void:
	layer = 15
	var open_button := Button.new()
	open_button.text = "💼 KARIER"
	open_button.position = Vector2(125, 350)
	open_button.custom_minimum_size = Vector2(120, 48)
	add_child(open_button)
    open_button.visible = false
	open_button.pressed.connect(toggle)

	panel = PanelContainer.new()
	panel.position = Vector2(20, 90)
	panel.custom_minimum_size = Vector2(380, 460)
	panel.visible = false
	add_child(panel)

	content = VBoxContainer.new()
	panel.add_child(content)
	refresh()

func toggle() -> void:
	panel.visible = not panel.visible
	refresh()

func refresh() -> void:
	if not is_instance_valid(content):
		return

	for child in content.get_children():
		child.queue_free()

	var heading := Label.new()
	heading.text = "PUSAT KARIER SUKAMAJU"
	content.add_child(heading)

	var current := Label.new()
	current.text = "Pekerjaan: " + career.state.job_title
	content.add_child(current)

	for job in career.jobs:
		var card := VBoxContainer.new()
		content.add_child(card)

		var title := Label.new()
		title.text = job.title + " — Rp%d/shift" % job.salary
		card.add_child(title)

		var description := Label.new()
		description.text = job.description
		card.add_child(description)

		var button := Button.new()
		button.text = "LAMAR" if career.state.job_id != job.id else "PEKERJAAN AKTIF"
		button.disabled = career.state.job_id == job.id
		button.pressed.connect(func():
			career.apply(job.id)
			refresh()
		)
		card.add_child(button)
    button.visible = false

	var work := Button.new()
	work.text = "MULAI SHIFT"
	work.pressed.connect(func():
		career.state.toast.emit(career.work_shift())
		refresh()
	)
	content.add_child(work)
