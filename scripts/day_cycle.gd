extends CanvasModulate
class_name KLDayCycle

signal time_changed(hour: int, minute: int)

var game_minutes := 8.0 * 60.0
var minutes_per_real_second := 2.0
var elapsed := 0.0
var last_minute := -1

func _process(delta: float) -> void:
	elapsed += delta
	game_minutes += delta * minutes_per_real_second

	if game_minutes >= 24.0 * 60.0:
		game_minutes -= 24.0 * 60.0

	var hour := int(game_minutes / 60.0)
	var minute := int(game_minutes) % 60

	if minute != last_minute:
		last_minute = minute
		time_changed.emit(hour, minute)

	var daylight := clampf(
		(sin((game_minutes / 1440.0) * TAU - PI * 0.5) + 0.2) / 0.9,
		0.0, 1.0
	)

	var night_color := Color("#65729a")
	var day_color := Color("#ffffff")
	var dawn_color := Color("#f3b18b")

	var target := night_color.lerp(day_color, daylight)

	if hour >= 5 and hour <= 7:
		target = target.lerp(dawn_color, 0.35)
	elif hour >= 16 and hour <= 18:
		target = target.lerp(Color("#edaa79"), 0.4)

	color = color.lerp(target, delta * 0.8)

func get_clock_text() -> String:
	var hour := int(game_minutes / 60.0)
	var minute := int(game_minutes) % 60
	return "%02d:%02d" % [hour, minute]

func set_time(hour: int, minute: int = 0) -> void:
	game_minutes = float((hour * 60 + minute) % 1440)
