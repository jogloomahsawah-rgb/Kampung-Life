extends Node

func _ready() -> void:
	var state := KLGameState.new()
	state.name = "GameState"
	get_tree().root.add_child.call_deferred(state)
	await get_tree().process_frame
	_show_auth()

func _show_auth() -> void:
	var auth := KLAuthScreen.new()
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
