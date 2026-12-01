extends Node

var _starting := false

func _ready() -> void:
	# Wait until the main scene has finished attaching its children.
	call_deferred("_bootstrap")

func _bootstrap() -> void:
	var state_script = load("res://scripts/game_state.gd")
	if state_script == null:
		_show_fatal_error("GameState gagal dimuat.")
		return
	var state = state_script.new()
	state.name = "GameState"
	get_tree().root.add_child(state)
	_show_auth()

func _show_auth() -> void:
	var auth_script = load("res://scripts/auth_screen.gd")
	if auth_script == null:
		_show_fatal_error("Menu utama gagal dimuat. Periksa scripts/auth_screen.gd.")
		return
	var auth = auth_script.new()
	auth.name = "AuthScreen"
	auth.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	auth.authenticated.connect(_on_authenticated.bind(auth))
	get_tree().root.add_child(auth)

func _on_authenticated(auth: Control) -> void:
	if _starting:
		return
	_starting = true
	auth.hide()
	auth.queue_free()
	call_deferred("_start_game")

func _start_game() -> void:
	var game_script = load("res://scripts/main.gd")
	if game_script == null:
		_starting = false
		_show_fatal_error("Gagal memuat permainan (scripts/main.gd). Buka Output untuk detail error.")
		return
	var game := Node2D.new()
	game.name = "KampungLifeGame"
	game.set_script(game_script)
	get_tree().root.add_child(game)

func _show_fatal_error(message: String) -> void:
	push_error(message)
	var screen := Control.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -250
	panel.offset_top = -90
	panel.offset_right = 250
	panel.offset_bottom = 90
	screen.add_child(panel)
	var label := Label.new()
	label.text = "KAMPUNG LIFE\n\n" + message
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(label)
	get_tree().root.add_child(screen)
