extends Node

# Awal aplikasi: skala layar, latar desa 3D, menu utama, lalu permainan.
const LANDSCAPE := Vector2i(1024, 576)
const PORTRAIT := Vector2i(560, 996)

var state: KLGameState
var view: KLVillage3DView
var auth: KLAuthScreen
var game: KLGame

func _ready() -> void:
	KLSettings.load_all()
	state = KLGameState.new()
	state.name = "GameState"
	add_child(state)
	state.load_login()
	add_child(KLSfx.new())
	get_window().size_changed.connect(_fit_window)
	_fit_window()
	KLSettings.apply(get_viewport())
	show_menu()

# UI tetap terbaca di HP tegak maupun mendatar.
func _fit_window() -> void:
	var size := get_window().size
	get_window().content_scale_size = LANDSCAPE if size.x >= size.y else PORTRAIT

func show_menu() -> void:
	if is_instance_valid(game):
		game.queue_free()
		game = null
	KLSfx.ambience(0.0, 12, false, true)
	_new_view()
	auth = KLAuthScreen.new()
	auth.name = "AuthScreen"
	auth.setup(state)
	auth.start_requested.connect(start_game)
	add_child(auth)
	view.show_signs(false)

func _new_view() -> void:
	if is_instance_valid(view):
		view.queue_free()
	view = KLVillage3DView.new()
	view.name = "Village"
	add_child(view)

func start_game() -> void:
	if is_instance_valid(game):
		return
	if is_instance_valid(auth):
		auth.queue_free()
	view.show_signs(true)
	game = KLGame.new()
	game.name = "KampungLifeGame"
	game.setup(state, view)
	game.exit_requested.connect(show_menu, CONNECT_DEFERRED)
	add_child(game)
