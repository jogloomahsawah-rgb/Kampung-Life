extends Node

func _ready() -> void:
	var state_script = load("res://scripts/game_state.gd")
	var state = state_script.new()
	state.name = "GameState"
	get_tree().root.add_child.call_deferred(state)
	await get_tree().process_frame
	_show_auth()

func _show_auth() -> void:
	# Load the menu script directly so the exported build cannot resolve a stale global class.
	var auth_script = load("res://scripts/auth_screen.gd")
	var auth = auth_script.new()
	auth.name = "AuthScreen"
	auth.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_tree().root.add_child(auth)
	auth.authenticated.connect(func():
		auth.queue_free()
		_start_game()
	)

func _start_game() -> void:
	var game := Node2D.new()
	game.set_script(load("res://scripts/main.gd"))
	get_tree().root.add_child(game)
