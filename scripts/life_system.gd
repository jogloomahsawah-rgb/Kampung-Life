extends Node
class_name KLLifeSystem

# Satu jam permainan untuk seluruh sistem. 1 detik nyata = 1 menit di desa.
signal hour_passed(hour: int)
signal day_started
signal fainted

const FAINT_FEE_MAX := 100000

var state: KLGameState
var running := true
var _accumulator := 0.0

func setup(s: KLGameState) -> void:
	state = s

func _process(delta: float) -> void:
	if state == null or not running:
		return
	_accumulator += delta
	if _accumulator >= 1.0:
		var minutes := int(_accumulator)
		_accumulator -= minutes
		advance(minutes)

func advance(minutes: int, sleeping: bool = false) -> void:
	for i in minutes:
		state.minute += 1
		if state.minute < 60:
			continue
		state.minute = 0
		state.hour += 1
		if state.hour >= 24:
			state.hour = 0
			state.day += 1
			day_started.emit()
		_hourly_needs(sleeping)
		hour_passed.emit(state.hour)
		if state.health <= 0:
			_faint()
			break
	state.changed.emit()

func _hourly_needs(sleeping: bool) -> void:
	state.hunger = maxi(0, state.hunger - (1 if sleeping else 4))
	state.thirst = maxi(0, state.thirst - (1 if sleeping else 5))
	if not sleeping:
		state.energy = maxi(0, state.energy - 2)
	var gloomy := int(state.hunger < 25) + int(state.thirst < 25) + int(state.energy < 20)
	state.cheer(4 if sleeping else -2 - gloomy * 3)
	if state.hunger == 0 or state.thirst == 0:
		if not sleeping:
			state.health = maxi(0, state.health - 10)
	elif state.hunger > 40 and state.thirst > 40:
		state.health = mini(100, state.health + 2)

func _faint() -> void:
	var fee := mini(FAINT_FEE_MAX, state.cash / 5)
	state.cash -= fee
	state.health = 50
	state.hunger = 50
	state.thirst = 50
	state.energy = 60
	state.toast.emit("Kamu pingsan karena lapar atau haus! Biaya puskesmas %s." % KLGameState.money(fee))
	fainted.emit()

func can_sleep() -> bool:
	return state.hour >= 18 or state.hour < 5

func sleep(energy: int, health: int) -> String:
	var now := state.hour * 60 + state.minute
	var wake := 6 * 60
	advance(wake - now if now < wake else 1440 - now + wake, true)
	state.energy = maxi(state.energy, energy)
	state.health = mini(100, state.health + health)
	state.record("sleep")
	return "Selamat pagi! %s, hari ke-%d." % [state.day_name(), state.day]
