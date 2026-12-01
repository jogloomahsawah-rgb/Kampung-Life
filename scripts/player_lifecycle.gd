extends Node
class_name KLPlayerLifecycle

var state: KLGameState
var autosave_timer := 0.0
var needs_timer := 0.0

func setup(player_state: KLGameState) -> void:
	state = player_state

func _process(delta: float) -> void:
	if state == null:
		return

	needs_timer += delta
	autosave_timer += delta

	if needs_timer >= 30.0:
		needs_timer = 0.0
		state.hunger = maxi(0, state.hunger - 1)
		state.thirst = maxi(0, state.thirst - 2)
		state.energy = maxi(0, state.energy - 1)
		if state.hunger == 0 or state.thirst == 0:
			state.health = maxi(1, state.health - 1)
		state.changed.emit()

	if autosave_timer >= 60.0:
		autosave_timer = 0.0
		state.save_local()

func eat() -> String:
	if state.hunger >= 100:
		return "Kamu belum lapar."
	state.hunger = mini(100, state.hunger + 15)
	state.changed.emit()
	return "Kamu merasa lebih kenyang."

func drink() -> String:
	if state.thirst >= 100:
		return "Kamu belum haus."
	state.thirst = mini(100, state.thirst + 20)
	state.changed.emit()
	return "Dahaga teratasi."

func sleep() -> String:
	state.hour = 7
	state.minute = 0
	state.day += 1
	state.energy = 100
	state.hunger = maxi(0, state.hunger - 8)
	state.thirst = maxi(0, state.thirst - 10)
	state.health = mini(100, state.health + 15)
	state.save_local()
	state.changed.emit()
	return "Kamu bangun pagi dengan energi penuh."
