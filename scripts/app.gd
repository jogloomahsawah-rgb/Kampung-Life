extends Node

# Awal aplikasi: skala layar, menu utama, lalu permainan. Kota 3D dibuat bertahap di belakang menu.
const LANDSCAPE := Vector2i(1024, 576)
const PORTRAIT := Vector2i(560, 996)

var state: KLGameState
var view: KLVillage3DView
var auth: KLAuthScreen
var game: KLGame
var loading: KLLoadingScreen
var _backdrop: CanvasLayer
var _starting := false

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
	_drop_game()
	KLSfx.ambience(0.0, 12, false, true)
	_show_city(state.saved_city())
	view.to_menu()
	view.show_signs(false)
	auth = KLAuthScreen.new()
	auth.name = "AuthScreen"
	auth.setup(state)
	auth.start_requested.connect(start_game)
	auth.city_looked.connect(func(id: String) -> void:
		_show_city(id)
		view.to_menu()
		view.show_signs(false))
	add_child(auth)

func _drop_game() -> void:
	if is_instance_valid(game):
		remove_child(game) # langsung berhenti, tidak menunggu akhir gambar
		game.queue_free()
	game = null

# Memakai kota yang sudah jadi, atau mulai membangun kota lain.
func _show_city(id: String) -> void:
	if not KLKota.DATA.has(id):
		id = KLKota.AWAL
	if is_instance_valid(view) and KLMap.city_id == id:
		return
	if is_instance_valid(view):
		view.process_mode = Node.PROCESS_MODE_DISABLED
		view.name = "Lama"
		view.queue_free()
	KLMap.use(id)
	view = KLVillage3DView.new()
	view.name = "Village"
	add_child(view)
	if not view.built:
		_show_backdrop()
		view.finished.connect(_hide_backdrop, CONNECT_ONE_SHOT)

# Langit dan padang rumput sederhana, sama dengan halaman pemuatan, selama kota belum jadi.
func _show_backdrop() -> void:
	if is_instance_valid(_backdrop):
		return
	_backdrop = CanvasLayer.new()
	_backdrop.layer = -1
	add_child(_backdrop)
	for band in [[Color("#a9d6e4"), 0.0, 0.48], [Color("#84b05a"), 0.48, 1.0]]:
		var rect := ColorRect.new()
		rect.color = band[0]
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_backdrop.add_child(rect)
		rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		rect.anchor_top = band[1]
		rect.anchor_bottom = band[2]

func _hide_backdrop() -> void:
	if not is_instance_valid(_backdrop):
		return
	var old := _backdrop
	_backdrop = null
	var fade := create_tween().set_parallel()
	for rect in old.get_children():
		fade.tween_property(rect, "color:a", 0.0, 0.7)
	fade.chain().tween_callback(old.queue_free)

func start_game(arrival := "") -> void:
	if is_instance_valid(game) or _starting:
		return
	_starting = true
	if is_instance_valid(auth):
		auth.queue_free()
	_show_city(KLRantauSystem.city(state))
	if not view.built:
		loading = KLLoadingScreen.new().setup(KLMap.city_id, view)
		add_child(loading)
		view.rush = true
		await view.finished
		loading.leave()
	_starting = false
	view.show_signs(true)
	game = KLGame.new()
	game.name = "KampungLifeGame"
	game.setup(state, view)
	game.arrival = arrival
	game.exit_requested.connect(show_menu, CONNECT_DEFERRED)
	game.travelled.connect(_move_city, CONNECT_DEFERRED)
	add_child(game)

# Merantau: permainan dibuka lagi di kota tujuan.
func _move_city(message: String) -> void:
	_drop_game()
	start_game(message)
